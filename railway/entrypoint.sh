#!/bin/bash
set -e
: "${T3_SETUP_PASSWORD:?T3_SETUP_PASSWORD is required - it gates the pairing page}"
case "${PORT:-}" in '' | *[!0-9]*) export PORT=8080 ;; esac

# Memory in MB. A Railway replica runs as a container, where the cgroup holds the limit, or as a
# small VM that boots with about half its limit and may have no cgroup file (measured 2026-11-29).
lim=$(cat /sys/fs/cgroup/memory.max 2>/dev/null || echo max)
total=$(awk '/^MemTotal:/ {print int($2 / 1024)}' /proc/meminfo)
if [[ $lim =~ ^[0-9]+$ ]] && ((lim / 1048576 <= total * 3)); then
  mb=$((lim / 1048576)) from=cgroup
else
  mb=$((total * 2)) from="2 x MemTotal"
fi
echo "memory: ${mb} MB (${from}; memory.max=${lim}, MemTotal=${total} MB)"
# From 0.1.11 the T3 server alone peaks at about 450 MB while starting, so on 0.5 GB the kernel
# kills it every few seconds and the logs never say why. Say it on a page, and stay healthy.
if ((mb < 900)); then
  echo "t3os needs 1 GB of memory and this service has about ${mb} MB: serving a notice page instead."
  unset T3_SETUP_PASSWORD
  exec setpriv --reuid=1000 --regid=1000 --init-groups env MB="$mb" node /opt/railway/notice.mjs
fi

# /home/t3 is the Railway volume: empty (bar lost+found) and root-owned on first boot.
H=/home/t3
[ -f "$H/.bashrc" ] || cp -an /etc/skel/. "$H/"
mkdir -p "$H/Code"
[ "$(stat -c %u "$H")" = 1000 ] && [ "$(stat -c %u "$H/Code")" = 1000 ] || chown -R t3:t3 "$H"

as_t3() { setpriv --reuid=1000 --regid=1000 --init-groups env HOME="$H" USER=t3 LOGNAME=t3 SHELL=/bin/bash "$@"; }

# Chrome's sandbox needs unprivileged user namespaces, which a container host can refuse.
if as_t3 unshare -Ur true 2>/dev/null; then
  rm -f /run/t3os-no-sandbox
  echo "chrome sandbox: on"
else
  touch /run/t3os-no-sandbox
  export T3CODE_SERVER_BROWSER_SANDBOX=0
  echo "chrome sandbox: off, this host refuses user namespaces"
fi

# Codex 0.168+ copies itself (~420 MB) into ~/.codex/packages on first start, which takes
# about 1 GB of memory. Off unless the config says otherwise.
as_t3 /opt/railway/codex-no-daemon "$H/.codex/config.toml" || echo "codex: could not write daemon_auto_start"
# t3os's desktop tools, one screen per agent session.
as_t3 python3 /opt/railway/register-desktop.py || echo "desktop tools: could not register them"

# Optional keys, applied once so a login done in the app is never overwritten.
if [ -n "${OPENAI_API_KEY:-}" ] && [ ! -f "$H/.codex/auth.json" ]; then
  printenv OPENAI_API_KEY | as_t3 codex login --with-api-key >/dev/null 2>&1 || echo "codex: API-key login failed"
fi
[ -n "${GH_TOKEN:-}" ] && { as_t3 gh auth setup-git >/dev/null 2>&1 || true; }

# nginx on $PORT. /railway-pair (password page) mints pairing links; everything else
# is the T3 server, which authenticates every API call, WebSocket and terminal itself.
cat > /etc/nginx/conf.d/t3.conf <<CFG
server {
  listen ${PORT} default_server;
  listen [::]:${PORT} default_server;
  client_max_body_size 200m;
  location = /healthcheck { proxy_pass http://127.0.0.1:3773/.well-known/t3/environment; }
  location = /railway-pair { proxy_pass http://127.0.0.1:3774; proxy_set_header Host \$http_host; }
  location / {
    proxy_pass http://127.0.0.1:3773;
    proxy_http_version 1.1;
    proxy_set_header Upgrade \$http_upgrade;
    proxy_set_header Connection \$http_connection;
    proxy_set_header Host \$http_host;
    proxy_buffering off;
    proxy_read_timeout 1d;
    proxy_send_timeout 1d;
  }
}
CFG
rm -f /etc/nginx/sites-enabled/default  # here, because Railway brings back files a later image layer deletes
nginx

as_t3 node /opt/railway/pair.mjs &
unset T3_SETUP_PASSWORD

# The daemon that gives each agent session its own screen. Its folder is new on each start.
# T3 Code ends an idle agent after a few minutes, and its screen, with Chrome and its logins, then
# waits 30 minutes for it. Two Chromes need over 2 GB: none waits below 4 GB, 1 at 4, 2 at 6, 3 from 8.
keep=$((mb / 1900 - 1)); keep=$((keep < 0 ? 0 : keep > 3 ? 3 : keep))
echo "agent screens: up to ${keep} wait for their session"
rm -rf /tmp/t3os-spaces
( while :; do
    as_t3 PATH="/opt/railway/shims:$PATH" T3OS_KEEP_SCREENS="$keep" python3 /usr/local/bin/t3os-space daemon || true
    echo "agent screens: the daemon stopped, starting it again"; sleep 5
  done ) &

# Railway counts the kernel cache of files this container touched as its memory and
# never frees it without pressure (one npm install = hundreds of MB). Drop it every 15 min.
( while sleep 900; do nice -n 19 /opt/railway/drop-file-cache "$H" /tmp || true; done ) &

echo "== t3os for Railway: T3 Code $(t3 --version 2>/dev/null) on :${PORT}. Pair a device at https://<your-domain>/railway-pair"
cd "$H/Code"
# 0.0.0.0 = T3's "remote-reachable" policy (it is, via the domain); nginx still fronts it.
# `t3 serve` prints a one-time admin pairing token + QR at boot; keep it out of the logs.
# In a loop: when memory runs out and the kernel takes the server, it comes back by itself.
stop=
trap 'stop=1; kill $! 2>/dev/null' TERM INT
while [ -z "$stop" ]; do
  as_t3 t3 serve --host 0.0.0.0 --port 3773 "$H/Code" \
    > >(sed -u -e '/^Token: /d' -e 's/token=[^ "&]*/token=<redacted>/g' -e 's/token%3[Dd][^ "&]*/token%3D<redacted>/g' -e '/^[ █▀▄]*$/d') 2>&1 &
  wait $! || true
  [ -n "$stop" ] || { echo "T3 server stopped, starting it again"; sleep 3; }
done
wait || true
