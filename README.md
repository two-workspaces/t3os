# Deploy and Host t3os on Railway

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/new/template/t3os?referralCode=sLjDXb&utm_medium=integration&utm_source=button&utm_campaign=t3os)

[t3os](https://github.com/pingdotgg/t3os) is an operating system for coding agents: Ubuntu set up so that an agent can install tools, open a browser and use apps without stopping to ask you. The real t3os installs from a USB stick, erases a spare PC and doesn't support a VPS. **This is an unofficial container version for people without a spare PC.** It isn't made or supported by T3 Tools.

![An agent opens the page it just built in a browser that you can watch and take over](https://raw.githubusercontent.com/two-workspaces/t3os/main/images/live-browser.jpg)

## About Hosting t3os

One service, one volume. You use it through [T3 Code](https://github.com/pingdotgg/t3code) in your browser, on your phone or in the desktop app. Claude Code, Codex and OpenCode run on the box and keep working with your laptop closed.

**What it takes from t3os 0.0.9:**

- **A screen for each agent.** t3os's desktop tools give every Claude Code or Codex session its own private screen, with its own mouse, keyboard and Chrome, so two agents don't click in each other's windows. It opens on first use. When T3 Code ends an idle agent, its screen waits up to 30 minutes with Chrome and its logins, and the agent gets it back with your next message. On a service with less than 4 GB of memory, the screen closes with the session instead. OpenCode gets the tools too, with one screen per project folder. Chrome on an agent's screen saves its downloads in `~/Downloads/screen-<number>`.
- **No sudo password.** Agents run as a normal user with passwordless `sudo`, so they install what a repo needs.
- **Notes for the agent.** Every session starts knowing what the box is, what it may install, how to open a browser and what survives a redeploy. They are t3os's notes, rewritten for a container.
- **The tools:** Google Chrome, `git`, `gh`, `lazygit`, `delta`, Node 22, `pnpm`, `bun`, Python 3 and `uv`, build tools, `ripgrep`, `ffmpeg`, ImageMagick, `sqlite3` and `tmux`.

**What it leaves out:** the installer, t3os's kernel, firewall and disk layout, SSH, Tailscale, the remote-desktop viewer and the `t3os` command. You can't watch an agent's private screen live; it sends you screenshots. T3 Code's own preview browser can be watched live, and you can take control of it.

**What this template adds:**

- **Locked by default.** Every API call, WebSocket and terminal needs a T3 session, and a device only gets one with a one-time link from a page behind a generated password.
- **Pinned versions** in image 0.1.3: t3os 0.0.9, T3 Code 0.1.18, Claude Code 2.1.358, Codex 0.180.0 and OpenCode 2.6.7.
- **Your home folder persists:** agent logins, T3 threads and your repos.

## Common Use Cases

- Try the t3os way of working before you give it a PC
- Let an agent build a web app, open it in a browser and check its own work
- Run several agents in parallel, each with its own browser
- Start a long task, close the laptop, and review the result from your phone

## Dependencies for t3os Hosting

- None. Single service, no database. You bring an agent login: a Claude or ChatGPT subscription, an API key, or OpenCode's free models.

### Deployment Dependencies

- [t3os](https://github.com/pingdotgg/t3os) (MIT) and [T3 Code](https://github.com/pingdotgg/t3code) (MIT)
- [Claude Code](https://claude.com/product/claude-code), [Codex CLI](https://developers.openai.com/codex/cli), [OpenCode](https://opencode.ai)
- [Google Chrome](https://www.google.com/chrome/)

### Implementation Details

**1. Pair your first device.** Copy `T3_SETUP_PASSWORD` from the service's Variables tab, open `https://<your-domain>/railway-pair` (any username, that password), and click **Pair this browser**. Each reload gives a fresh link, and each link works for one device. For the phone app, scan the QR code under Settings → Environments → Add.

**2. Log an agent in.** Open a terminal in T3.

- **Claude:** run `claude auth login`, open the URL it prints, then paste the code back. Or set `ANTHROPIC_API_KEY` or `CLAUDE_CODE_OAUTH_TOKEN`.
- **Codex:** choose **Continue with ChatGPT** in Settings → Providers, or run `codex login --device-auth`. Or set `OPENAI_API_KEY`.
- **OpenCode:** in Settings → Providers, choose **Add provider** → OpenCode, then pick a model marked Free. Its sessions in one project folder share a screen.

**3. Add a project.** Use **Add project** → New project, Git URL, or a folder in `~/Code`. Set `GH_TOKEN` for private repos. For commits, run `git config --global user.name "You"` and `git config --global user.email you@example.com` once in the terminal.

**4. Ask for something with a browser,** such as "Start the dev server, open it in Chrome and fix what looks wrong."

Notes and limits:

- **Memory:** about 0.6 GB idle. One agent with a simple page in Chrome runs in 1 GB, but heavy sites need 2 GB or more, and two agents with Chrome open used 2.3 GB. When memory runs out, an agent's Chrome is closed first and T3 Code keeps running. Under 1 GB (Railway's Free plan) you get a notice page instead of a server that crashes over and over.
- **This server runs arbitrary commands.** Agents have a shell with passwordless `sudo`. The pairing lock and `T3_SETUP_PASSWORD` are all that protect it, so keep the password secret, treat pairing links like passwords, and log in only to accounts you trust an agent with.
- **Chrome runs without its own sandbox here,** because Railway's containers don't allow it. The container is the only wall between a bad web page and this box, so don't send agents to sites you don't trust.
- Packages installed with `apt-get` are gone after a redeploy. Tools in `~/.local/bin` stay.
- There is no Docker daemon and no systemd in the box.
- **Updates:** t3os is an early alpha with new releases almost every day, and this image follows it. Each version is tested on Railway before it gets a number. To take new versions, open the service's Settings → Source → **Configure Auto Updates** and pick a time window when no agent works, because an update restarts the box. Or change the image tag there by hand. Your home folder stays.
- Problems with this template belong in [its own repo](https://github.com/two-workspaces/t3os/issues), not in t3os's.

## Why Deploy t3os on Railway?

Railway is a singular platform to deploy your infrastructure stack. Railway will host your infrastructure so you don't have to deal with configuration, while allowing you to vertically and horizontally scale it.

By deploying t3os on Railway, you are one step closer to supporting a complete full-stack application with minimal burden. Host your servers, databases, AI agents, and more on Railway.
