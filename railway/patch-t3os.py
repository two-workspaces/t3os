"""Changes the few lines of t3os that only make sense on a PC. Every replacement must match
exactly once, so a new t3os release that changed one of them stops the build here."""
import json
import sys


def edit(path, *pairs):
    text = open(path).read()
    for old, new in pairs:
        assert text.count(old) == 1, f"{path}: {text.count(old)} matches for {old!r}"
        text = text.replace(old, new)
    open(path, "w").write(text)


# No VNC server here, so there is nothing to keep connected to, and a screen runs when its X server
# answers. A closed session's screen waits for it with Chrome open, so the entrypoint says how many
# can wait with this service's memory.
edit("/usr/local/bin/t3os-space",
     ("        threading.Thread(target=keep_awake, args=(port(n),), daemon=True).start()\n", ""),
     ("    threading.Thread(target=keep_awake, args=(MAIN_PORT, True), daemon=True).start()\n", ""),
     ("    return listens(n) and os.path.exists(x_socket(n))\n",
      "    with socket.socket(socket.AF_UNIX) as probe:\n        return probe.connect_ex(x_socket(n)) == 0\n"),
     ("KEEP_MAX = 3 ", 'KEEP_MAX = int(os.environ.get("T3OS_KEEP_SCREENS", "3")) '),
     ("            if n in self.keys and x_runs(n) and", "            if KEEP_MAX and n in self.keys and x_runs(n) and"))

# What the desktop tools tell the agent.
edit("/usr/local/lib/t3os/desktop_mcp.py",
     ('''    if shared_on_tailnet(port):
        watch = f"To watch: vnc://{host}:{port} on the tailnet (without one, SSH tunnel to port {port})"
    else:
        watch = ("Could not confirm Tailscale sharing. To watch, use an SSH tunnel "
                 f"(`ssh -o ExitOnForwardFailure=yes -L {port}:localhost:{port} {host}`, then `vnc://localhost:{port}`)")
''', '''    watch = "Nobody can watch this screen live. Call screenshot and describe or attach what it shows"
'''),
     ('''{watch}, or t3os on the "
                f"main screen. The screen stops''', '''{watch}. "
                f"The screen stops'''),
     ("The screen and its apps stop 30\nminutes after the session ends.",
      "The screen and its apps stop at\nmost 30 minutes after the session ends."),
     ("The screen stops 30 minutes after this session ends.",
      "The screen stops at most 30 minutes after this session ends."),
     ("journalctl --user -u {unit}", "cat /tmp/t3os-logs/{unit}.log"),
     ("output goes to the\n    journal. The reply then names the unit.", "output goes to a\n    log file. The reply names it."),
     ("then run: systemctl --user restart t3os-spaced", "then try again in 5 seconds"),
     ("After a start of the PC it \"\n                               \"can need 40 seconds.",
      "After a start of the service it \"\n                               \"can need a few seconds."))

# Claude's settings without t3os's update notice: this image is updated by a redeploy.
settings = json.load(open(sys.argv[1]))
hooks = settings["hooks"]["SessionStart"][0]["hooks"]
kept = [h for h in hooks if "t3os update" not in h["command"]]
assert len(kept) == len(hooks) - 1
settings["hooks"]["SessionStart"][0]["hooks"] = kept
json.dump(settings, open("/etc/claude-code/managed-settings.json", "w"), indent=2)
