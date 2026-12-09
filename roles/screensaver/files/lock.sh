#!/bin/bash
#
# Lock the screen with i3lock (X) or swaylock (Wayland), turning the screen off
# after 30 seconds without input, until unlocked.
#
# Before sleep, xss-lock passes a file descriptor in XSS_SLEEP_LOCK_FD and
# delays sleep until it is closed, which happens once i3lock has locked the
# screen. Based on /usr/share/doc/xss-lock/transfer-sleep-lock-i3lock.sh.
#
# On Wayland, swaylock -f returns once the screen is locked, so swayidle's
# before-sleep hook lets sleep proceed then. A helper (--screen-off) turns the
# screen off after 30 seconds and back on once unlocked.
#
# The locker runs in its own systemd scope, outside the idle daemon's unit, so
# restarting that unit can't kill the lock screen. pidwait waits for unlock
# without polling.
#
###############################################################################

if [[ $1 == --screen-off ]]; then
    swayidle timeout 30 'wlopm --off "*"' resume 'wlopm --on "*"' &
    pidwait -xu "$EUID" swaylock
    kill $!
    wlopm --on '*'
    exit
fi

# Without a systemd user manager, run the locker directly: locking matters
# more than the scope.
scope=()
if systemd-run --user --scope --collect --quiet -- true 2> /dev/null; then
    scope=(systemd-run --user --scope --collect --quiet --)
fi

if [[ -n $WAYLAND_DISPLAY ]]; then
    pgrep -xu "$EUID" swaylock > /dev/null && exit
    "${scope[@]}" swaylock -f -c 1d2021 -e || exit
    "${scope[@]}" "$0" --screen-off > /dev/null 2>&1 &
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

# Unlike xss-lock's example script, killing this script doesn't kill i3lock:
# on X that would unlock the screen whenever xss-lock's unit stops. So
# loginctl unlock-session doesn't unlock X.
if [[ -e /dev/fd/${XSS_SLEEP_LOCK_FD:--1} ]]; then
    # i3lock must not inherit the sleep lock.
    "${scope[@]}" i3lock "${options[@]}" {XSS_SLEEP_LOCK_FD}<&-
    # i3lock has forked, so the screen is locked: allow sleep.
    exec {XSS_SLEEP_LOCK_FD}<&-
    pidwait -xu "$EUID" i3lock
else
    "${scope[@]}" i3lock --nofork "${options[@]}"
fi

# Setting timeouts enables DPMS, so set the previous state last.
if [[ -n $off ]]; then
    xset dpms "$standby" "$suspend" "$off" "$dpms"
fi
