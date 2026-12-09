#!/bin/sh
# Power key (bound in config.kdl with disable-power-key-handling; logind has
# HandlePowerKey=ignore). If the lid is open but niri has eDP-1 disabled, e.g.
# a lid-event race on resume (2026-10-22), turn the panel back on instead of
# suspending, so recovery never needs SSH from another machine.
if ! grep -q closed /proc/acpi/button/lid/*/state &&
    niri msg --json outputs | jq -e '."eDP-1".logical == null' >/dev/null; then
    niri msg output eDP-1 on
else
    systemctl suspend
fi
