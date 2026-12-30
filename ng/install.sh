#!/bin/sh
cd "$(dirname "$0")" || exit 1
q="$HOME/.config/quickshell"
cp bar/* "$q/bar/"
[ -d "$q/lock" ] && cp bar/Lyrics.qml "$q/lock/"
rm -f "$q/bar/genius.py" "$q/lock/genius.py" "$q/bar/Wave.qml"
