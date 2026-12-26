FROM ubuntu:26.04

# Bump here. `# upgrade:` lines tell dispatcher.zaur.app where to look for newer releases.
# t3os: version and the commit of its release tag. Its screen system, theme and agent shell
# hook are used as they are; railway/patch-t3os.py changes the few lines that need a PC.
# upgrade: github pingdotgg/t3os
ARG T3OS_VERSION=0.0.6
ARG T3OS_COMMIT=808d72338a3f6459b57f8f6be5b9ac6f38ce233f
# T3: version + sha256 of t3-<v>-linux-x64.tar.gz from the release's SHA256SUMS.
# upgrade: github pingdotgg/t3code
ARG T3_VERSION=0.1.18
ARG T3_SHA256=f0e117ca1fd9319a6161db432f99db7f51ef26d59e1efdb5dd3001eab97f75b2
# upgrade: npm @anthropic-ai/claude-code
ARG CLAUDE_CODE_VERSION=2.1.358
# upgrade: npm @openai/codex
ARG CODEX_VERSION=0.177.4
# OpenCode 2 (@opencode/cli); T3 gives OpenCode 1.x only limited support.
# upgrade: npm @opencode/cli
ARG OPENCODE_VERSION=2.5.1

# Global npm installs go to /opt/npm, owned by the t3 user, so T3's "Update" button for
# Claude/Codex works without root (until the next redeploy restores the pinned versions).
ENV DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8 PORT=8080 \
    NPM_CONFIG_PREFIX=/opt/npm PATH=/opt/npm/bin:$PATH \
    OPENCODE_DISABLE_AUTOUPDATE=1 DISABLE_AUTOUPDATER=1

# t3os's packages.sh, without what only a PC uses (kernel, Wi-Fi, avahi, VNC) and without Go
# and Rust, which an agent installs when a repo needs them. Xvfb is the agent screen here.
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl wget gnupg nginx-light sudo tini procps locales qrencode less nano vim tree \
      git git-lfs git-delta lazygit openssh-client ripgrep fd-find jq bc file tmux btop htop unzip zip time \
      build-essential pkg-config libatomic1 python3 python3-pip python3-venv python-is-python3 python3-pil \
      ffmpeg imagemagick sqlite3 hyperfine dnsutils bsdextrautils \
      xvfb xauth openbox tint2 feh xterm xdotool x11-utils x11-xserver-utils dbus-x11 xdg-utils libglib2.0-bin \
      fontconfig fonts-liberation fonts-liberation2 fonts-dejavu-core fonts-dejavu-mono fonts-noto-core \
      fonts-noto-mono fonts-noto-color-emoji fonts-wqy-zenhei \
  && curl -fsSL https://deb.nodesource.com/setup_22.x | bash - \
  && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
       -o /usr/share/keyrings/githubcli-archive-keyring.gpg \
  && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
       > /etc/apt/sources.list.d/github-cli.list \
  && curl -fsSL --retry 5 --retry-all-errors -o /tmp/chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb \
  && apt-get update && apt-get install -y --no-install-recommends nodejs gh /tmp/chrome.deb \
  && rm -f /tmp/chrome.deb && google-chrome-stable --version \
  && apt-get clean && rm -rf /var/lib/apt/lists/*

RUN curl -LsSf https://astral.sh/uv/install.sh | UV_INSTALL_DIR=/usr/local/bin sh \
  && npm install -g "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" "@openai/codex@${CODEX_VERSION}" \
       "@opencode/cli@${OPENCODE_VERSION}" pnpm bun \
  && npm cache clean --force && claude --version && codex --version && opencode --version \
  && curl -fsSL --retry 10 --retry-delay 10 --retry-all-errors -o /tmp/t3.tgz \
       "https://github.com/pingdotgg/t3code/releases/download/v${T3_VERSION}/t3-${T3_VERSION}-linux-x64.tar.gz" \
  && echo "${T3_SHA256}  /tmp/t3.tgz" | sha256sum -c - \
  && mkdir -p /opt/t3 && tar xzf /tmp/t3.tgz -C /opt/t3 --strip-components=1 && rm /tmp/t3.tgz \
  && ln -s /opt/t3/t3 /usr/local/bin/t3 && t3 --version \
  && ln -s /usr/bin/fdfind /usr/local/bin/fd \
  # nginx `auto` sizes from the host's cores on Railway, not the container's limit.
  && sed -i 's/^worker_processes .*/worker_processes 2;/' /etc/nginx/nginx.conf \
  # Agents run as a normal user (Claude Code refuses its skip-permissions mode as root),
  # with passwordless sudo, as on a t3os PC.
  && { userdel -r ubuntu 2>/dev/null || true; } \
  && useradd -m -u 1000 -s /bin/bash t3 && chown -R t3:t3 /opt/npm \
  && printf '%s\n' 'Defaults env_keep += "DEBIAN_FRONTEND"' 't3 ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/t3 && visudo -cf /etc/sudoers.d/t3 && chmod 440 /etc/sudoers.d/t3 \
  && echo 'export PATH="$HOME/.local/bin:/opt/npm/bin:$PATH"' > /etc/profile.d/local-bin.sh \
  # Running the agents as root leaves folders here that the t3 user can't write to. Must be in
  # this step: Railway brings back files that a later layer deletes.
  && rm -rf /tmp/* /tmp/.[!.]*

COPY railway /opt/railway
RUN chmod 755 /opt/railway/* /opt/railway/shims/* \
  && mkdir /tmp/t3os && curl -fsSL --retry 10 --retry-delay 10 --retry-all-errors \
       "https://github.com/pingdotgg/t3os/archive/${T3OS_COMMIT}.tar.gz" | tar xz -C /tmp/t3os --strip-components=1 \
  && grep -qx "version=${T3OS_VERSION}" /tmp/t3os/VERSION \
  && /opt/railway/install-t3os.sh /tmp/t3os \
  && ln -s /opt/railway/systemd-inhibit /usr/local/bin/systemd-inhibit \
  && rm -rf /tmp/t3os

EXPOSE 8080
ENTRYPOINT ["/usr/bin/tini", "-g", "--", "/opt/railway/entrypoint.sh"]
