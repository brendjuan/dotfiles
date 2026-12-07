#!/usr/bin/env bash

CHEAT_FILE="/tmp/cwc-cheatsheet.txt"
[[ ! -s "$CHEAT_FILE" ]] && exit 0

source "$HOME/.config/cwc/scripts/theme.sh"
load_theme_assets

pkill rofi 2>/dev/null
sleep 0.05
rofi -dmenu -markup-rows -i -p "keybind" -no-custom \
    -theme "$ROFI_THEME" -normal-window -steal-focus \
    -theme-str 'window { width: 1140px; } listview { columns: 3; lines: 24; }' \
    < "$CHEAT_FILE" > /dev/null
