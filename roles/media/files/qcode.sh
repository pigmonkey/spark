#!/bin/sh
#
# Generate a QR Code and display the resulting image.
#
# Data to encode comes from the argument, else standard input, else the
# clipboard.
#
###############################################################################

IMG_VIEWER="imv -w qcode -b ffffff -u nearest_neighbour"

if [ -n "$1" ]; then
    source="$1"
elif [ ! -t 0 ]; then
    source=$(cat)
fi
[ -n "$source" ] || source=$(clip -o)

printf '%s\n' "$source" | qrencode --size=10 -o - | $IMG_VIEWER -
