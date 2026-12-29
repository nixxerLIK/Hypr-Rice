#!/bin/sh
cd "$(dirname "$0")" || exit 1
cp bar/* "$HOME/.config/quickshell/bar/"
conf="$HOME/.config/hypr/hyprland.lua"
if ! grep -q 'ipc call overview' "$conf"; then
    cp "$conf" "$conf.bak"
    cat >> "$conf" << 'LUA'

-- Alt+Tab: обзор рабочих столов
local overview = "qs -p ~/.config/quickshell/bar ipc call overview "
for _, key in ipairs({ "ALT + TAB", "ALT + SHIFT + TAB", "ALT + ALT_L", "ALT + ALT_R" }) do hl.unbind(key) end
hl.bind("ALT + TAB", hl.dsp.exec_cmd(overview .. "next"))
hl.bind("ALT + SHIFT + TAB", hl.dsp.exec_cmd(overview .. "prev"))
hl.bind("ALT + ALT_L", hl.dsp.exec_cmd(overview .. "commit"), { release = true, transparent = true })
hl.bind("ALT + SHIFT + ALT_L", hl.dsp.exec_cmd(overview .. "commit"), { release = true, transparent = true })
LUA
fi
hyprctl reload
hyprctl configerrors
