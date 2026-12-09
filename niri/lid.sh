#!/bin/sh
# Lid switch (both lid-close and lid-open in config.kdl run this; logind has
# HandleLidSwitch=ignore, so nothing sleeps). Syncs eDP-1 to the real lid state
# after a settle delay instead of trusting the event: resume fires a spurious
# closed->opened burst, and racing handlers left eDP-1 off with the lid open
# (2026-10-22). On close it locks first, like a Mac, then turns the panel off:
# the lock screen needs a live output to put its surface on.
#
# Clamshell (2026-12-05): if any other output is enabled, skip the lock and only
# turn the panel off, so an external monitor stays usable with the lid shut.
sleep 0.5
if grep -q closed /proc/acpi/button/lid/*/state; then
    others=$(niri msg -j outputs 2>/dev/null \
        | jq '[to_entries[] | select(.key != "eDP-1" and .value.logical != null)] | length' 2>/dev/null)
    if [ "${others:-0}" -gt 0 ]; then
        niri msg output eDP-1 off
        exit 0
    fi
    dms ipc call lock lock >/dev/null 2>&1
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        [ "$(dms ipc call lock isLocked 2>/dev/null)" = true ] && break
        sleep 0.2
    done
    niri msg output eDP-1 off
else
    niri msg output eDP-1 on
fi
