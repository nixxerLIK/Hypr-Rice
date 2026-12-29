#!/bin/sh
cd "$(dirname "$0")" || exit 1
q="$HOME/.config/quickshell"
backup="$HOME/quickshell-backup-$(date +%Y%m%d-%H%M%S).tar.gz"
tar -czf "$backup" -C "$HOME/.config" quickshell && echo "Копия: $backup"
cp bar/* "$q/bar/"
[ -d "$q/island" ] && cp bar/Lyrics.qml "$q/island/"
if [ -d "$q/lock" ]; then
    cp bar/Lyrics.qml "$q/lock/"
    sed -i 's/visible: lyrics\.found$/visible: lyrics.synced/' "$q/lock/LockView.qml"
fi
for p in cava pactl pw-link curl; do command -v $p >/dev/null || echo "Не найдено: $p"; done
[ -s "$HOME/.config/genius_token" ] || echo "Нет токена Genius в ~/.config/genius_token"
