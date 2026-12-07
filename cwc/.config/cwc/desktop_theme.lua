local home = os.getenv("HOME")
local file = io.open(home .. "/.config/dotfiles/desktop-theme", "r")
local name = file and file:read("*l")
if file then file:close() end

local glitchcore = name == "glitchcore"

return {
    glitchcore = glitchcore,
    lock_command = glitchcore and 'swaylock -C "$HOME/.config/swaylock/glitchcore.conf"' or "swaylock",
}
