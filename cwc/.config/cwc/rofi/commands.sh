#!/usr/bin/env bash

source "$HOME/.config/cwc/scripts/theme.sh"
load_theme_assets
ROFI_OPTS=(-theme "$ROFI_THEME" -normal-window -steal-focus -i)

declare -A commands=(
    ["󰤥 Network (nmtui)"]="kitty -o tab_bar_style=hidden --class float-term -e $HOME/.config/cwc/scripts/nmtui-themed.sh"
    ["󰨞 VSCode Workspace"]="~/.config/cwc/rofi/vscode-workspace.sh"
    ["󰌁 High Contrast Toggle"]="~/.config/cwc/scripts/high-contrast.sh"
)

chosen=$(printf '%s\n' "${!commands[@]}" | rofi -dmenu -p "cmd" "${ROFI_OPTS[@]}")

[[ -z "$chosen" ]] && exit 0

cmd="${commands[$chosen]}"
exec $cmd
