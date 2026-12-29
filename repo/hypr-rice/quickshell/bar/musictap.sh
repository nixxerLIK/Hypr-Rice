#!/bin/sh
# Отдельный "тихий" выход: в него дублируется только звук плееров, и cava слушает его
apps='firefox|zen|chrom|brave|vivaldi|mpv|spotify'
pactl list short sinks | grep -q rice_music || pactl load-module module-null-sink sink_name=rice_music >/dev/null
(
    while kill -0 $$ 2>/dev/null; do
        pw-link -o -I | grep -iE "($apps)[^:]*:output_F[LR]" | while read -r id port; do
            pw-link "$id" "rice_music:playback_${port##*_}" 2>/dev/null
        done
        sleep 2
    done
) >/dev/null 2>&1 &
pkill -f 'cava -p .*rice-cava' 2>/dev/null
conf="${XDG_RUNTIME_DIR:-/tmp}/rice-cava.conf"
printf '[general]\nbars = 24\nframerate = 30\n[input]\nmethod = pulse\nsource = rice_music.monitor\n[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = 100\nbar_delimiter = 59\n' > "$conf"
exec cava -p "$conf"
