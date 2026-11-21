#!/usr/bin/env bash

if [ -f "$HOME/.cache/high-contrast-mode" ]; then
    THEME="$HOME/.config/cwc/rofi/highcontrast.rasi"
else
    THEME="$HOME/.config/cwc/rofi/glitchcore.rasi"
fi
ROFI_OPTS=(-theme "$THEME" -normal-window -steal-focus -i)

declare -A commands=(
    ["󰤥 Network (nmtui)"]="kitty --class float-term -e $HOME/.config/cwc/scripts/nmtui-themed.sh"
    ["󰨞 VSCode Workspace"]="~/.config/cwc/rofi/vscode-workspace.sh"
    ["󰌁 High Contrast Toggle"]="~/.config/cwc/scripts/high-contrast.sh"
)

chosen=$(printf '%s\n' "${!commands[@]}" | rofi -dmenu -p "cmd" "${ROFI_OPTS[@]}")

[[ -z "$chosen" ]] && exit 0

cmd="${commands[$chosen]}"
exec $cmd
