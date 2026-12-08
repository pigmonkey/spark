#!/bin/sh
#
# Copy standard input to the clipboard, or print the clipboard.
#
#   -o          print the clipboard instead of copying to it
#   -p          use the primary selection
#   -t <type>   MIME type, e.g. image/png
#
# Uses wl-clipboard under Wayland and xclip under X.
#
###############################################################################

usage() {
    echo "usage: clip [-o] [-p] [-t type]" >&2
    exit 2
}

out=false
primary=false
type=
while getopts opt: opt; do
    case $opt in
        o) out=true ;;
        p) primary=true ;;
        t) type=$OPTARG ;;
        *) usage ;;
    esac
done
shift $((OPTIND - 1))
[ $# -eq 0 ] || usage

if [ -n "$WAYLAND_DISPLAY" ]; then
    $primary && set -- "$@" --primary
    [ -n "$type" ] && set -- "$@" --type "$type"
    if $out; then
        exec wl-paste --no-newline "$@"
    fi
    exec wl-copy "$@"
fi

if $primary; then
    set -- -selection primary
else
    set -- -selection clipboard
fi
[ -n "$type" ] && set -- "$@" -target "$type"
if $out; then
    exec xclip -out "$@"
fi
exec xclip -in "$@"
