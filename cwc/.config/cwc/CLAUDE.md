# CLAUDE.md

Guidance for Claude Code when working in `~/.config/cwc/`.

## What this is

Configuration for **cwc** (cwcwm), a Wayland compositor scripted in Lua. cwc loads `rc.lua` at startup.
The API is modeled on AwesomeWM: a global `cwc` object plus the `cuteful` and `gears` libraries.

## Files

- `rc.lua`: entry point. Applies `conf.lua`, runs `oneshot.lua` on first start, loads the key and mouse bindings and the battery monitor, configures screens, and defines client rules and signal handlers.
- `conf.lua`: the table passed to `config.init()` (cursor, keyboard, border, gaps).
- `keybind.lua` defines keyboard bindings through `cwc.kbd.bind()`. `MODKEY` is `mod.LOGO`, or `mod.ALT` in a nested session. `MOD+F2` opens the cheatsheet. `MOD+W` enters a submap for moving and resizing floating windows.
- `mousebind.lua`: pointer bindings, swipe gestures, and a keyboard-as-mouse submap (`MOD+Z`).
- `oneshot.lua`: startup-only work: plugins, autostart programs, environment variables.
- `battery.lua`: low-battery notifications and Glitchcore overlays.
- `rofi/`: rofi themes and the scripts behind the `MOD+C` command menu.
- `scripts/`: waybar module scripts and the high-contrast toggle.
- `waybar/`: waybar config and styles. `style-active.css` is a local copy that the toggle rewrites.

## Patterns

- `cwc.connect_signal` for signals, `cwc.spawn_with_shell` to start programs.
- Enums come from `cuteful.enum`.
- Client rules use `crules.add_client_rule` with `where`, `set`, and `run`.
- `kbd.create_bindmap()` creates a modal key layer.
- Theme selection lives in `~/.config/dotfiles/desktop-theme`. Use `desktop_theme.lua` from Lua and `scripts/theme.sh` from shell scripts.
- High contrast is active while `~/.cache/high-contrast-mode` exists. Its toggle restores the selected theme when it turns off.

## Style

- No code comments.
- Write short, plain-language notifications. Include the action when one is needed.
- Match the selected palette in `waybar/style.css` or `waybar/style-glitchcore.css`.
- Keep Hack Nerd Font and the katakana workspace labels.

## Applying changes

`MOD+CTRL+R` reloads the compositor config.
Waybar gets its active stylesheet at startup. For a running session, copy the current mode's stylesheet to `waybar/style-active.css` and send Waybar `SIGUSR2`.
