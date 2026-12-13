#!/bin/sh
#
# Take advantage of mpv's youtube-dl integration to easily watch videos outside
# of the browser. Bind this script to a key. When you're on a YouTube page,
# copy the URL to your clipboard and hit your key binding; the video will
# automatically begin streaming via mpv.
###############################################################################

if [ -n "$1" ]; then
    source="$1"
elif [ ! -t 0 ]; then
    source=$(cat)
fi
[ -n "$source" ] || source=$(clip -o)

notify-send "Loading..." "$source"

if ! mpv -- "$source"; then
    notify-send --urgency=critical "Failed to play" "$source"
fi
