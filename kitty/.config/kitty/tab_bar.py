from pathlib import Path

from kitty.fast_data_types import Screen
from kitty.tab_bar import DrawData, ExtraData, TabBarData, as_rgb, draw_title

LEFT_CAP = ""
RIGHT_CAP = ""
DESKTOP_THEME = Path.home() / ".config/dotfiles/desktop-theme"
HIGH_CONTRAST = Path.home() / ".cache/high-contrast-mode"


def use_soft_tabs() -> bool:
    if HIGH_CONTRAST.is_file():
        return False
    try:
        return DESKTOP_THEME.read_text().split("\n", 1)[0] != "glitchcore"
    except FileNotFoundError:
        return True


def draw_tab(
    draw_data: DrawData, screen: Screen, tab: TabBarData,
    before: int, max_title_length: int, index: int, is_last: bool,
    extra_data: ExtraData,
) -> int:
    tab_bg = screen.cursor.bg
    bar_bg = as_rgb(int(draw_data.default_bg))
    soft = use_soft_tabs()

    if soft and index > 1 and max_title_length > 3:
        screen.cursor.fg = as_rgb(int(draw_data.inactive_fg))
        screen.cursor.bg = bar_bg
        screen.draw(" │ ")
        max_title_length -= 3

    if soft and not tab.is_active:
        screen.cursor.fg = as_rgb(draw_data.tab_fg(tab))
        screen.cursor.bg = bar_bg
        title_start = screen.cursor.x
        draw_title(draw_data, screen, tab, index, max_title_length)
        if screen.cursor.x > title_start + max_title_length:
            screen.cursor.x = title_start + max_title_length - 1
            screen.draw("…")
        return screen.cursor.x

    if not soft and screen.cursor.x:
        screen.cursor.bg = bar_bg
        screen.draw(" ")
    screen.cursor.fg = tab_bg
    screen.cursor.bg = bar_bg
    screen.draw(LEFT_CAP)

    screen.cursor.fg = as_rgb(draw_data.tab_fg(tab))
    screen.cursor.bg = tab_bg
    screen.draw(" ")
    draw_title(draw_data, screen, tab, index, max(max_title_length - 4, 1))
    screen.draw(" ")

    screen.cursor.fg = tab_bg
    screen.cursor.bg = bar_bg
    screen.draw(RIGHT_CAP)
    end = screen.cursor.x
    screen.cursor.bg = bar_bg
    return end
