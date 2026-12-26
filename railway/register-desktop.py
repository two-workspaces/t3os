"""Registers t3os's desktop tools with Claude Code and Codex, as its stick/desktop.sh does, and with OpenCode.
Runs on every boot and changes nothing when they are there."""
import json
from pathlib import Path

command, script = "/usr/bin/python3", "/usr/local/lib/t3os/desktop_mcp.py"

p = Path.home() / ".claude.json"
config = json.loads(p.read_text()) if p.exists() and p.read_text().strip() else {}
servers = config.setdefault("mcpServers", {})
if "desktop" not in servers:
    servers["desktop"] = {"type": "stdio", "command": command, "args": [script], "env": {}}
    new = p.with_suffix(".railway")
    new.touch(mode=0o600)
    new.write_text(json.dumps(config, indent=2))
    new.replace(p)

p = Path.home() / ".codex/config.toml"
p.parent.mkdir(exist_ok=True)
text = p.read_text() if p.exists() else ""
if "[mcp_servers.desktop]" not in text:
    # Codex asks before each MCP call, and `codex exec` cannot answer. The tools only touch
    # the session's own screen, so approve them.
    p.write_text(text.rstrip("\n") + f'\n\n[mcp_servers.desktop]\ncommand = "{command}"\nargs = ["{script}"]\n'
                 'default_tools_approval_mode = "approve"\n')

# OpenCode 2 has one MCP connection per project folder, so its sessions in a folder share a
# screen. t3os sets up only Claude Code and Codex.
d = Path.home() / ".config/opencode"
d.mkdir(parents=True, exist_ok=True)
if not (d / "AGENTS.md").exists() and not (d / "AGENTS.md").is_symlink():
    (d / "AGENTS.md").symlink_to("/etc/t3os/AGENTS.md")
p = d / "opencode.json"
if not (d / "opencode.jsonc").exists():  # with comments, so leave a file of the user alone
    config = json.loads(p.read_text()) if p.exists() and p.read_text().strip() else {}
    servers = config.setdefault("mcp", {}).setdefault("servers", {})
    if "desktop" not in servers:
        servers["desktop"] = {"type": "local", "command": [command, script]}
        p.write_text(json.dumps(config, indent=2))
