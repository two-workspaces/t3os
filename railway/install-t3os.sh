#!/bin/bash
# install-t3os.sh DIR -- puts the parts of t3os (unpacked in DIR) that a container can use in
# place. Left out: the installer, kernel, firewall, SSH, Tailscale, VNC, the main screen, and the
# `t3os` command, whose updates and bug reports are about a real t3os PC.
set -euo pipefail
src=$1/stick/root
for f in usr/local/bin/{t3os-space,google-chrome} usr/local/lib/t3os/{agent-shell.sh,desktop_mcp.py,wait_button.py,panel} \
  usr/local/share/{t3os,fonts/t3os,themes/t3os} etc/xdg/t3os etc/gtk-3.0/settings.ini etc/gtk-4.0/settings.ini \
  usr/share/glib-2.0/schemas/90_t3os.gschema.override usr/local/share/applications/{t3os-chrome,com.google.Chrome}.desktop \
  etc/tmux.conf etc/apt/apt.conf.d/55t3os-lock; do
  mkdir -p "/$(dirname "$f")"
  cp -r "$src/$f" "/$(dirname "$f")/"
done
chmod 755 /usr/local/bin/{t3os-space,google-chrome} /usr/local/lib/t3os/panel
mkdir -p /etc/t3os /etc/claude-code /etc/codex /usr/share/doc/t3os
cp "$1/LICENSE" "$1/VERSION" /usr/share/doc/t3os/

# The window manager's settings, with the commands of t3os's own setup script.
setup=$src/usr/local/sbin/t3os-desktop-setup
sed -n '/^sed -e .s|<name>Clearlooks/,/openbox-rc\.xml$/p' "$setup" | bash
grep -q '<name>t3os</name>' /etc/xdg/t3os/openbox-rc.xml
glib-compile-schemas /usr/share/glib-2.0/schemas

# The notes every agent gets, and the shell hook that points its commands at its own screen.
cp /opt/railway/AGENTS.md /etc/t3os/AGENTS.md
sed -n "/^python3 - <<'PY'/,/^PY\$/p" "$setup" | bash
grep -q '^BASH_ENV = ' /etc/codex/managed_config.toml
ln -sfn /etc/t3os/AGENTS.md /etc/claude-code/CLAUDE.md
python3 /opt/railway/patch-t3os.py "$src/etc/claude-code/managed-settings.json"
fc-cache -f

# Every start of Chrome goes through this file, also t3os's own google-chrome.
ln -sfn /opt/railway/chrome /usr/bin/google-chrome-stable
