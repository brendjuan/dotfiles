from kitty.fast_data_types import Screen
from kitty.tab_bar import DrawData, ExtraData, TabBarData, as_rgb, draw_title

LEFT_CAP = ""
RIGHT_CAP = ""


def draw_tab(
    draw_data: DrawData, screen: Screen, tab: TabBarData,
    before: int, max_title_length: int, index: int, is_last: bool,
    extra_data: ExtraData,
) -> int:
    tab_bg = screen.cursor.bg
    bar_bg = as_rgb(int(draw_data.default_bg))

    # Rounded caps on both sides; a leading space separates tabs
    if screen.cursor.x:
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
