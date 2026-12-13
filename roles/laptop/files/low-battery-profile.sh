#!/bin/sh
# Switch to power-saver at low battery; restore the previous profile on AC.
set -eu

threshold=20
marker=$RUNTIME_DIRECTORY/previous

set -- /sys/class/power_supply/BAT*
[ -e "$1" ] || exit 0
read -r status < "$1/status"
read -r capacity < "$1/capacity"

if [ "$status" = Discharging ]; then
    if [ "$capacity" -le "$threshold" ] && [ ! -e "$marker" ]; then
        previous=$(powerprofilesctl get)
        powerprofilesctl set power-saver
        echo "$previous" > "$marker"
    fi
elif [ -e "$marker" ]; then
    # Keep any profile chosen since the switch.
    if [ "$(powerprofilesctl get)" = power-saver ]; then
        powerprofilesctl set "$(cat "$marker")"
    fi
    rm "$marker"
fi
