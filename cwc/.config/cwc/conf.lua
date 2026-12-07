local gears = require("gears")
local enum = require("cuteful.enum")
local theme = require("desktop_theme")

local conf = {
    tasklist_show_all                  = false,
    middle_click_paste                 = true,

    cursor_size                        = 20,
    cursor_inactive_timeout            = 5000,
    cursor_edge_threshold              = 32,
    cursor_edge_snapping_overlay_color = { 0.57, 0.73, 0.67, 0.08 },

    repeat_rate                        = 30,
    repeat_delay                       = 300,

    default_decoration_mode            = enum.decoration_mode.SERVER_SIDE,
    border_width                       = 1,
    border_color_rotation              = 0,
    border_color_focus                 = gears.color("#91b9aa"),
    border_color_normal                = gears.color("#414e54"),
    border_color_raised                = gears.color("#697e83"),

    useless_gaps                       = 3,
}

if theme.glitchcore then
    conf.cursor_edge_snapping_overlay_color = { 0.1, 0.2, 0.3, 0.05 }
    conf.border_color_rotation = 64
    conf.border_color_focus = gears.color(
        "linear:0,0:0,0:0,#f08e97:0.1,#a7e1a4:0.2,#ffffa7:0.3,#a5c0e1:0.4,#c8a6e1:0.5,#a1d0d4:0.6,#f9b486:0.7,#e1a5d7:0.8,#b4b8e6:0.9,#b4b8e6:1.0,#f8e0b4")
    conf.border_color_normal = gears.color("#423e44")
    conf.border_color_raised = gears.color("#d2d6f9")
end

return conf
