#!/bin/bash
# Bring a Finder window to the focused workspace, focus it and center it on screen.
# Opens a new Finder window when none exists.
export PATH="/opt/homebrew/bin:$PATH"

# One run at a time: repeated presses while a run is in flight are dropped.
# Parallel runs each opened a Finder window, then raced move-node-to-workspace
# and focus on the same window, which crashed AeroSpace 0.21.3
# ("MacWindow is already unbound").
if [ -z "$FINDER_HERE_LOCKED" ]; then
  FINDER_HERE_LOCKED=1 exec /usr/bin/lockf -s -t 0 "${TMPDIR:-/tmp}/aerospace-finder-here.lock" "$0" "$@"
fi

finder_windows() {
  aerospace list-windows --monitor all --app-bundle-id com.apple.finder --format '%{window-id}'
}

workspace=$(aerospace list-workspaces --focused)
window_id=$(finder_windows | head -n 1)

if [ -z "$window_id" ]; then
  osascript -e 'tell application "Finder"' -e 'make new Finder window' -e 'activate' -e 'end tell'
  # Hold the lock until AeroSpace has registered the new window (up to ~3s),
  # so a press right after this one finds it instead of opening another.
  for _ in $(seq 1 30); do
    [ -n "$(finder_windows)" ] && break
    sleep 0.1
  done
  exit 0
fi

aerospace move-node-to-workspace --window-id "$window_id" "$workspace"
aerospace focus --window-id "$window_id"

# AeroSpace can leave a floating window parked off-screen in its hiding corner,
# so put the now-frontmost Finder window back in the middle of the screen.
osascript -l JavaScript <<'JS'
ObjC.import("AppKit");
const screen = $.NSScreen.mainScreen;
const full = screen.frame, vis = screen.visibleFrame;
// AppleScript bounds use a top-left origin; Cocoa uses bottom-left.
const top = full.size.height - (vis.origin.y + vis.size.height);
const finder = Application("Finder");
const win = finder.finderWindows[0];
const cur = win.bounds();
const w = Math.min(cur.width, vis.size.width), h = Math.min(cur.height, vis.size.height);
const x = Math.round(vis.origin.x + (vis.size.width - w) / 2);
const y = Math.round(top + (vis.size.height - h) / 2);
win.bounds = {x: x, y: y, width: w, height: h};
JS
