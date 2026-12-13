#!/usr/bin/env python3
"""Stop gammastep while a fullscreen mpv window is visible.

Follows window and workspace events from i3, or sway when SWAYSOCK is set.
"""

import itertools
import json
import os
import subprocess
import time

MSG = "swaymsg" if os.environ.get("SWAYSOCK") else "i3-msg"
UNIT = "gammastep.service"


def query(kind):
    out = subprocess.run([MSG, "-t", kind], capture_output=True, text=True, check=True)
    return json.loads(out.stdout)


def is_mpv(node):
    properties = node.get("window_properties") or {}
    return "mpv" in (node.get("app_id"), properties.get("class"))


def fullscreen_mpv(node, workspaces, visible=False):
    if node.get("type") == "workspace":
        visible = node.get("name") in workspaces
    if visible and node.get("fullscreen_mode") and is_mpv(node):
        return True
    children = node.get("nodes", []) + node.get("floating_nodes", [])
    return any(fullscreen_mpv(child, workspaces, visible) for child in children)


def watching():
    # The tree doesn't say which workspaces are visible; get_workspaces does.
    workspaces = {w["name"] for w in query("get_workspaces") if w["visible"]}
    return fullscreen_mpv(query("get_tree"), workspaces)


def active():
    return (
        subprocess.run(
            ["systemctl", "--user", "--quiet", "is-active", UNIT], check=False
        ).returncode
        == 0
    )


def step(fullscreen, running, held):
    """Return (systemctl action or None, held).

    held: gammastep is off because this watcher stopped it. Only then does
    leaving fullscreen start it again; one the user turned off stays off.
    """
    if fullscreen and running and not held:
        return "stop", True
    if not fullscreen and held:
        return "start", False
    return None, held


def main():
    state = None
    held = False
    while True:
        events = subprocess.Popen(
            [MSG, "-t", "subscribe", "-m", '["window", "workspace"]'],
            stdout=subprocess.PIPE,
            text=True,
        )
        # Check once at start, then after every event.
        for _ in itertools.chain([None], events.stdout):
            new = watching()
            if new != state:
                action, held = step(new, active(), held)
                if action:
                    subprocess.run(["systemctl", "--user", action, UNIT], check=False)
                    # Refresh the bar's gammastep block (signal 1).
                    subprocess.run(
                        ["pkill", "-RTMIN+1", "-x", "i3status-rs"], check=False
                    )
                state = new
        # The window manager restarted or exited; resubscribe.
        events.wait()
        time.sleep(1)


if __name__ == "__main__":
    main()
