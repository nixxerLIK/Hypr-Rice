#!/bin/sh
cd "$(dirname "$0")" || exit 1
q="$HOME/.config/quickshell"
cp bar/* "$q/bar/"
if [ -d "$q/lock" ]; then
    cp bar/Lyrics.qml bar/genius.py "$q/lock/"
    sed -i 's/visible: lyrics\.synced$/visible: lyrics.found/' "$q/lock/LockView.qml"
fi
