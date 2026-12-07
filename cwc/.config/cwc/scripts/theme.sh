DESKTOP_THEME_FILE="$HOME/.config/dotfiles/desktop-theme"
HIGH_CONTRAST_FILE="$HOME/.cache/high-contrast-mode"

read_desktop_theme() {
    if [ -f "$DESKTOP_THEME_FILE" ] && [ "$(cat "$DESKTOP_THEME_FILE")" = glitchcore ]; then
        printf '%s\n' glitchcore
    else
        printf '%s\n' soft
    fi
}

load_theme_assets() {
    local cwc_dir="$HOME/.config/cwc"
    local kitty_dir="$HOME/.config/kitty"
    local mako_dir="$HOME/.config/mako"

    case "${1:-$(read_desktop_theme)}" in
        glitchcore)
            KITTY_DARK_THEME="$kitty_dir/glitchcore.conf"
            WAYBAR_DARK_STYLE="$cwc_dir/waybar/style-glitchcore.css"
            MAKO_CONFIG="$mako_dir/glitchcore.conf"
            ROFI_THEME="$cwc_dir/rofi/glitchcore.rasi"
            WALLPAPER_COLOR='#020008'
            ;;
        *)
            KITTY_DARK_THEME="$kitty_dir/dark.conf"
            WAYBAR_DARK_STYLE="$cwc_dir/waybar/style.css"
            MAKO_CONFIG="$mako_dir/config"
            ROFI_THEME="$cwc_dir/rofi/soft.rasi"
            WALLPAPER_COLOR='#171c20'
            ;;
    esac

    KITTY_THEME="$KITTY_DARK_THEME"
    WAYBAR_STYLE="$WAYBAR_DARK_STYLE"
    if [ -f "$HIGH_CONTRAST_FILE" ]; then
        KITTY_THEME="$kitty_dir/highcontrast.conf"
        WAYBAR_STYLE="$cwc_dir/waybar/style-highcontrast.css"
        ROFI_THEME="$cwc_dir/rofi/highcontrast.rasi"
    fi
}
