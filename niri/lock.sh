#!/bin/sh
# Mod+L: lock, then turn the displays off after a minute idle at the lock screen.
# Not DMS's "Turn off displays after lock": that timer honours idle inhibitors,
# and an app's leaked screensaver inhibit kept the screen on for good
# (2026-10-30). The watcher in lock-idle/ ignores them and exits on unlock.
dms ipc call lock lock >/dev/null 2>&1
pkill -f 'qs -p .*/niri/lock-idle'
exec qs -p ~/.config/niri/lock-idle
