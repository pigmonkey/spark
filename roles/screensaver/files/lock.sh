#!/bin/bash
#
# Lock the screen with i3lock (X) or swaylock (Wayland), turning the screen off
# after 30 seconds.
#
# Before sleep, xss-lock passes a file descriptor in XSS_SLEEP_LOCK_FD and
# delays sleep until it is closed, which happens once i3lock has locked the
# screen. Based on /usr/share/doc/xss-lock/transfer-sleep-lock-i3lock.sh.
#
# On Wayland, swaylock -f returns once the screen is locked, so swayidle's
# before-sleep hook lets sleep proceed then. A background watcher turns the
# screen off after 30 seconds and back on once unlocked.
#
###############################################################################

if [[ -n $WAYLAND_DISPLAY ]]; then
    pgrep -xu "$EUID" swaylock > /dev/null && exit
    swaylock -f -c 1d2021 -e || exit
    (
        swayidle timeout 30 'wlopm --off "*"' resume 'wlopm --on "*"' &
        while pgrep -xu "$EUID" swaylock > /dev/null; do
            sleep 0.5
        done
        kill %1
        wlopm --on '*'
    ) > /dev/null 2>&1 &
    exit
fi

pgrep -xu "$EUID" i3lock > /dev/null && exit

# Save DPMS settings, if the server has DPMS; restored after unlock.
read -r standby suspend off < <(xset q | awk '/Standby:/ {print $2, $4, $6}')
if [[ -n $off ]]; then
    if xset q | grep -q 'DPMS is Enabled'; then
        dpms=+dpms
    else
        dpms=-dpms
    fi
    xset dpms 0 0 30
fi

options=(--color=1d2021 --ignore-empty-password)

if [[ -e /dev/fd/${XSS_SLEEP_LOCK_FD:--1} ]]; then
    kill_i3lock() {
        pkill -xu "$EUID" "$@" i3lock
    }
    trap kill_i3lock TERM INT
    # i3lock must not inherit the sleep lock.
    i3lock "${options[@]}" {XSS_SLEEP_LOCK_FD}<&-
    # i3lock has forked, so the screen is locked: allow sleep.
    exec {XSS_SLEEP_LOCK_FD}<&-
    while kill_i3lock -0; do
        sleep 0.5
    done
else
    trap 'kill %%' TERM INT
    i3lock --nofork "${options[@]}" &
    wait
fi

# Setting timeouts enables DPMS, so set the previous state last.
if [[ -n $off ]]; then
    xset dpms "$standby" "$suspend" "$off" "$dpms"
fi
