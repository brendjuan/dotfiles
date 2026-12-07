local cwc = cwc
local theme = require("desktop_theme")

local M = {}

local BAT = "/sys/class/power_supply/BAT0"
local POLL_SECONDS = 30
local WARN_PCT = 10
local CRIT_PCT = 5

local last_state = "ok"

local function read_first_line(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local line = f:read("*l")
    f:close()
    return line
end

local function read_battery()
    local cap = tonumber(read_first_line(BAT .. "/capacity"))
    local status = read_first_line(BAT .. "/status") or ""
    return cap, status
end

local function shq(s)
    return "'" .. s:gsub("'", "'\\''") .. "'"
end

local function notify(summary, body, urgency, timeout_ms)
    local cmd = string.format(
        "notify-send -u %s -t %d -a battery-monitor -i battery-caution %s %s",
        urgency, timeout_ms, shq(summary), shq(body))
    cwc.spawn_with_shell(cmd)
end

local function update_overlays(state)
    local command = [[pkill -f '^([^ ]*/)?python3 .*/[.]config/cwc/scripts/(scanlines|battery-edge-flash)[.]py( |$)' || true; ]]
    if state == "warn" then
        command = command .. [[exec "$HOME/.config/cwc/scripts/scanlines.py" --alpha 0.22 --step 3]]
    elseif state == "crit" then
        command = command
            .. [["$HOME/.config/cwc/scripts/scanlines.py" --alpha 0.55 --step 2 --scroll 42 --hum-bar --glitch-roll & ]]
            .. [[exec "$HOME/.config/cwc/scripts/battery-edge-flash.py"]]
    end
    cwc.spawn_with_shell(command)
end

local function poll()
    local pct, status = read_battery()
    if not pct then return end

    local state = "ok"
    if status == "Discharging" then
        if pct <= CRIT_PCT then
            state = "crit"
        elseif pct <= WARN_PCT then
            state = "warn"
        end
    end

    if state == last_state then return end
    last_state = state
    if theme.glitchcore then
        update_overlays(state)
    end

    if state == "crit" then
        notify("Critical battery · " .. pct .. "%", "Plug in now to avoid shutdown.", "critical", 0)
    elseif state == "warn" then
        notify("Low battery · " .. pct .. "%", "Connect to power soon.", "critical", 15000)
    end
end

poll()

cwc.timer.new(POLL_SECONDS, poll)

return M
