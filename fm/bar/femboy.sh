#!/bin/sh
# У режима и у обычной темы свои обои. Что выбрал при включённом режиме, то и запоминается
normal="$HOME/.cache/rice-femboy-prev"
cute="$HOME/.cache/rice-femboy-wall"
old="$HOME/Pictures/femboy-paws.png"   # нарисованная картинка прошлой версии, убираем

cur=$({ awww query || swww query; } 2>/dev/null | sed -n 's/.*image: //p' | head -n1)
[ -f "$cur" ] || cur=$(readlink -f "$HOME/.cache/hyde/wall.set")

if [ "$1" = on ]; then
    [ "$cur" != "$old" ] && echo "$cur" > "$normal"
    new=$(cat "$cute" 2>/dev/null)
else
    [ "$cur" != "$old" ] && echo "$cur" > "$cute"
    new=$(cat "$normal" 2>/dev/null)
fi
rm -f "$old"
[ -f "$new" ] || exit 0
hyde-shell wallpaper --global -s "$new"
awww img "$new" 2>/dev/null || swww img "$new" 2>/dev/null
sleep 3
pkill -x waybar
