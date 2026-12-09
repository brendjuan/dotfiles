# dotfiles

Linux desktop configuration managed with [GNU Stow](https://www.gnu.org/software/stow/).
Stow links the configuration and command packages listed below into `$HOME`.
The terminal and editor packages also install on macOS. See [macOS](#macos).

![Tiling layout with VS Code, neofetch, and btop](screenshots/tiling.png)

<p align="center">
  <img src="screenshots/desktop.png" width="49%" alt="Desktop" />
  <img src="screenshots/lockscreen.png" width="49%" alt="Lock screen" />
</p>

## Install

Use Git and Bash to get and run the installer. On Debian and Ubuntu, accept the dependency prompt to install GNU Stow and the other tools. On macOS, have Homebrew on your PATH. If you skip the prompt, install the prerequisites yourself. See [Dependencies](#dependencies) for the programs the linked configs use.

```bash
git clone <repo-url> ~/Personal/dotfiles
cd ~/Personal/dotfiles
test -f config.env || cp config.env.example config.env
vi config.env
./install.sh
```

`install.sh` first offers to install dependencies, including Codex CLI, GitHub Copilot CLI, and Claude Code. The default is to skip this step. On Linux it uses APT and reports packages unavailable in your configured repositories. Install cwcwm, `cwctl`, and the compositor plugins separately. The installed Waybar and rofi builds still need the module and Wayland support described below. Optional shell integrations can be installed individually.

The rest of the installer runs in this order:

1. Asks which desktop theme to use and seeds the local lock screen and wallpaper images on Linux.
2. Asks for personal and work SSH private-key paths. Missing keys are generated only after confirmation.
3. Saves existing files in a timestamped directory under `backups/`. The backup also records SSH paths created during setup.
4. Links each package listed in `packages.sh` into `$HOME`, saves the desktop theme, and prepares Kitty's active colors. The package list depends on the operating system. Stow creates real directories and links individual files. Changes made through a symlink, such as edits to the shared VS Code settings, reach the repo.
5. On Linux, runs `mx setup` to grant Logitech mouse access. This step uses sudo. If it fails, the installer continues and you can retry with `~/.local/bin/mx setup`.
6. Fills the `{{PLACEHOLDER}}` values in the git config from `config.env`, links the selected SSH keys, and enables the SSH config snippets.
7. Runs the agent-skills setup for the available CLIs.
8. On Linux, asks whether to set up the legacy Awesome WM config. If you accepted the dependency prompt, this also installs its APT packages.

`./restore.sh` asks you to select a backup and restores saved files to their original paths in your home directory. With GNU Stow installed, it first unlinks the default packages for the current operating system. If you installed the optional Awesome WM overlay, remove it separately.

Backups made by the current installer also restore previous SSH key symlinks and remove aliases that still match the ones created during install. A new SSH config is removed if it still contains only the generated header.

To link or unlink a single package:

```bash
stow --no-folding -t "$HOME" kitty
stow --no-folding -D -t "$HOME" kitty
```

### Install on macOS

Follow the install steps above with Homebrew on your PATH. Accepting the dependency prompt runs `brew bundle install --no-upgrade` with the [Brewfile](Brewfile) and disables automatic cleanup for that command. Homebrew can still upgrade dependencies required by a new install. The Brewfile grants trust to the `atlassian/acli/acli` formula.

The installer reuses Claude Code if `claude` is on `PATH` and uses Anthropic's native installer if it is missing. It adds Oh My Zsh if `~/.oh-my-zsh` is missing and preserves your existing `.zshrc` for the backup step.

`install.sh` detects macOS with `uname` and stows the packages in `MACOS_PACKAGES`.
The [macOS](#macos) section lists which packages are included and why.

## Dependencies

`packages.sh` lists the configs and scripts linked by Stow. The table below lists the software they use on Linux and macOS. The Linux desktop has additional requirements under [cwc](#cwc) and [Awesome WM](#awesome).

| Config or command | Software it uses |
|---|---|
| `zsh`, `bash`, `shell` | Zsh with [Oh My Zsh](https://github.com/ohmyzsh/ohmyzsh) in `~/.oh-my-zsh`, or Bash for the Linux `.bashrc`. Both set Emacs as the editor and use OpenSSH for the agent and GitHub keys. |
| Optional shell integrations | `mise`, `direnv` (Zsh), Bun (Zsh), Cargo via rustup, Depot CLI, pnpm, and Pixi (Zsh) have startup hooks or PATH entries. On Linux, `lspci` (pciutils) enables GPU detection, `bash-completion` adds Bash completions, and `notify-send` (libnotify) powers Bash's `alert` alias. |
| `git`, `ssh` | Git, Git LFS (`git-lfs`), and OpenSSH (`ssh`, `ssh-keygen`, `ssh-agent`, `ssh-add`). |
| `kitty`, `k4` | Kitty for the terminal, custom tab bar, and four-pane layout. `k4` uses Bash. The `Ctrl+Shift+D` shortcut uses `claude-diff`. |
| `tmux` | tmux 3.3 or later for `allow-passthrough`, plus the `tmux-256color` terminfo entry. [tmux 3.3 manual](https://raw.githubusercontent.com/tmux/tmux/3.3/tmux.1) |
| `vscode`, `vscode-macos` | Visual Studio Code and the `anthropic.claude-code` extension for the configured Claude panel. [VS Code Marketplace](https://marketplace.visualstudio.com/items?itemName=anthropic.claude-code) |
| `claude` | Claude Code reads `~/.claude/CLAUDE.md` and the `nasa-review` skill. [Claude Code installation](https://code.claude.com/docs/en/setup) |
| `ghdeb`, `claude-diff` | `ghdeb` needs Bash and an authenticated GitHub CLI (`gh`). `claude-diff` needs Git, `uv`, and Python 3.12 or later, which `uv` can provision. PR mode also needs authenticated `gh`, and split mode needs Kitty. |

## config.env

`config.env` is local to the checkout. The installer writes your Git names and email addresses into the tracked files `git/.gitconfig` and `git/.gitconfig-personal`. Keep those generated values out of commits, including after using `restore.sh` to restore your home files.

| Variable | Used by | Meaning |
|---|---|---|
| `WORK_GIT_NAME`, `WORK_GIT_EMAIL` | `~/.gitconfig` | Default git identity |
| `PERSONAL_GIT_NAME`, `PERSONAL_GIT_EMAIL` | `~/.gitconfig-personal` | Git identity for repositories under `~/Personal/` |
| `PERSONAL_SSH_KEY`, `WORK_SSH_KEY` | `install.sh` | Optional existing private-key paths; skip the key-path prompts. Accept absolute paths, `~/` paths, or paths relative to the directory where you run the installer. |
| `DOTFILES_THEME` | `install.sh` | Set to `soft` or `glitchcore` to skip the theme prompt. |

### Desktop themes

Choose **Soft** for charcoal and muted teal or **Glitchcore** for the original neon palette, rainbow window borders, and low-battery screen effects. Press Enter to keep the saved choice. A first install defaults to Soft, including unattended installs.

Run `./install.sh` again to change your choice, then start a new cwc session and reopen Kitty. The installer saves the choice in `~/.config/dotfiles/desktop-theme`. On macOS the choice applies to Kitty.

### SSH keys

The installer lists keys with `.pub` files and asks for the personal and work private-key paths.
For example, an existing RSA key can be selected as `~/.ssh/id_rsa`.
Use the private-key path, without `.pub`. Pressing Enter accepts the displayed path;
if it is missing, generation requires a separate confirmation and prompts for a passphrase.
Set `PERSONAL_SSH_KEY` and `WORK_SSH_KEY` in `config.env` to use existing keys without prompts.

Keys stay where they are. The installer creates symlinks at `~/.ssh/dotfiles-keys/personal`
and `~/.ssh/dotfiles-keys/work`; SSH, Bash, and Zsh use those links.
On reruns, the prompts default to the previously selected paths.

`github.com` and `github-work` use the work key; `github-personal` uses the personal key.
For a personal repository, use a remote such as `git@github-personal:OWNER/REPO.git`.
The git identity selected by `~/Personal/` controls commit authorship; the remote's SSH host selects the authentication key.
New public keys must be added to the corresponding GitHub account.
Existing `~/.ssh/config` entries are preserved and backed up before the installer prepends its Include.
If `~/.ssh/config` is a symlink, the installer makes a local copy for the managed config and saves the original symlink in the backup.

## Packages

| Package | What it holds |
|---|---|
| `zsh`, `bash` | Shell-specific startup files and tool setup |
| `shell` | Shared interactive settings in `~/.config/shell/common.sh` |
| `git` | Git config with git-lfs and a second identity for `~/Personal/` |
| `ssh` | GitHub SSH hosts for the selected personal and work keys |
| `kitty` | Terminal. `current-theme.conf` holds the active colors. The installer writes it on both platforms, and cwc updates it on session startup and high-contrast toggles. |
| `tmux` | Terminal features for tmux inside kitty |
| `mako` | Notification daemon |
| `swaylock` | Screen locker. `scripts/gen_lockscreen.py` draws the background image. |
| `cwc` | The cwc Wayland compositor: Lua config, waybar, rofi menus, helper scripts. See [cwc](#cwc). |
| `vscode` | VS Code user settings |
| `vscode-macos` | The same VS Code settings, linked at `~/Library/Application Support/Code/User/`, where VS Code reads them on macOS. |
| `k4` | `k4 [dir]` opens kitty with four windows in a 2x2 grid |
| `mx` | `mx` reads the battery and sets the DPI of a Logitech mouse. See [mx](#mx). |
| `ghdeb` | Downloads `.deb` files from GitHub Actions artifacts. See [ghdeb](#ghdeb). |
| `claude-diff` | `claude-diff` shows a git diff with a file tree and expandable context, in a kitty split next to Claude Code. See [claude-diff](#claude-diff). |
| `claude` | Global Claude Code instructions and the `nasa-review` skill |
| `awesome` | Legacy X11 window manager config. See [awesome](#awesome). |

`install.sh` also runs `scripts/install-agent-skills.sh`. It installs the self-updating [mattpocock/skills](https://github.com/mattpocock/skills) plugin into each of Claude Code, Codex, and GitHub Copilot CLI that is on `PATH`. For Copilot it also merges `extraKnownMarketplaces` into `~/.copilot/settings.json` with `jq`. Run it directly to add the skills without re-running the installer.

The optional image generators live in `scripts/`.

- `gen_lockscreen.py` uses Python 3 and Pillow. It looks for `JetBrainsMonoNLNerdFont-Regular.ttf` and `JetBrainsMonoNLNerdFont-Bold.ttf` in `~/.local/share/fonts/NerdFonts/` and falls back to Pillow's default font. [Nerd Fonts releases](https://github.com/ryanoasis/nerd-fonts/releases)
- `glitch-wallpaper.sh` uses Bash, ImageMagick's `convert`, and Hack Nerd Font for annotations.

## macOS

`MACOS_PACKAGES` in `packages.sh` holds the packages that work on a Mac.
A package is included when macOS has a program that reads the same config file.
The other packages are Linux desktop parts with no such program.

| Package | On macOS |
|---|---|
| `zsh` | zsh is the default shell, and Oh My Zsh runs on it. The `debian`, `ubuntu`, `yum`, and `systemd` plugins are replaced by `brew` and `macos`. |
| `git` | Same program. `brew bundle` installs git-lfs and gh. |
| `ssh` | Same OpenSSH config and key selection as Linux. |
| `kitty` | kitty.app from Homebrew. It reads `~/.config/kitty/kitty.conf` on macOS too, and the cask links `kitty` and `kitten` into the PATH. |
| `tmux` | Same program |
| `vscode-macos` | VS Code reads `~/Library/Application Support/Code/User/settings.json`. This package links the shared settings file at that path. |
| `claude` | Same program, same `~/.claude` directory |
| `k4` | Launches kitty with four panes |
| `claude-diff` | Uses Git and `uv`. PR mode uses `gh`, and split mode uses kitty. |
| `ghdeb` | Works with the Bash included with macOS. `brew bundle` installs `gh`. |

## cwc

Install cwc and `cwctl` with the `cwcle`, `flayout`, and `dwl-ipc` plugins. Use a Waybar build with the `dwl/tags`, `dwl/window`, `wlr/taskbar`, and `pulseaudio` modules. [cwc installation](https://github.com/Cudiph/cwcwm#building-and-installation) · [cwc plugins](https://github.com/Cudiph/cwcwm/tree/main/plugins) · [Waybar module manuals](https://github.com/Alexays/Waybar/tree/master/man)

| Desktop feature | Software it uses |
|---|---|
| Session startup | Mako (`mako` and `makoctl`), swaybg, swayidle, swaylock, CopyQ, Playerctl (`playerctld`), and `dbus-update-activation-environment` in a D-Bus session with a systemd user environment. |
| Authentication and X11 compatibility | KDE's Polkit agent (`polkit-kde-agent-1` on Debian and Ubuntu). `oneshot.lua` points to `/usr/lib/x86_64-linux-gnu/libexec/polkit-kde-authentication-agent-1`, so edit that path if your distro installs it elsewhere. For the X11 startup hook, the config calls `xhost` on Xwayland display `:1`. |
| Launcher, menus, and appearance | Wayland-capable rofi, Kitty, Hack Nerd Font (Mako, Waybar, and rofi), the Papirus icon theme (`Papirus-dark`), and the `Bibata-Modern-Classic` cursor theme. The menus and Waybar actions use `pgrep` and `pkill` (procps). [Rofi Wayland support](https://github.com/davatorium/rofi#wayland-support) |
| Device and battery notifications | Python 3, `notify-send` (libnotify), and `udevadm` for device events. The optional battery overlay scripts use PyGObject with Cairo support, Pycairo, GTK 3, GTK Layer Shell, and Pango/PangoCairo. The edge flash uses Hack Nerd Font with Noto Sans CJK JP as a fallback. [Debian's Python Cairo bindings](https://packages.debian.org/stable/python/python3-gi-cairo) · [Debian's GTK Layer Shell bindings](https://packages.debian.org/stable/introspection/gir1.2-gtklayershell-0.1) |
| Screenshots and recording | `grim` captures screenshots, `slurp` selects a region, CopyQ receives screenshots, and `wf-recorder` records video. |
| Media and brightness controls | `brightnessctl`, `i2ctransfer` (`i2c-tools`) for DDC/CI external monitor brightness, Playerctl (`playerctl`), `pactl` (PulseAudio client tools), and `wpctl` (WirePlumber). On PipeWire, `pactl` and Waybar's `pulseaudio` module use the `pipewire-pulse` service. |
| App shortcuts and menus | Firefox, Thunderbird, Quod Libet (`quodlibet`), `xdg-open`, `python` on PATH for the calculator key, `btop` for the Waybar CPU and memory buttons, VS Code (`code`) for the workspace menu, and NetworkManager (`/usr/bin/nmtui`) for the network menu. |
| High-contrast toggle | `flock` (util-linux), `killall` (psmisc), and `notify-send`. Wallpaper inversion uses ImageMagick (`convert`), the system theme uses GLib's `gsettings` with GNOME Desktop Schemas, and the VS Code integration uses `jq`. |

Key bindings live in `cwc/.config/cwc/keybind.lua`. `MOD+F2` lists them in rofi. `MOD+H` focuses the window to the left.
`MOD+CTRL+R` reloads the compositor config. `MOD+C` opens a menu of custom commands.
`MOD` plus either brightness key or `Super+Alt+Up/Down` moves active external monitors to a shared brightness level in five-percentage-point steps. The session needs read and write access to the monitors' I²C devices.

With `MOD+Shift+Delete` or a lock before suspend, displays power off after 120 seconds of inactivity on the lock screen. A keypress or mouse movement wakes the displays. Set the delay with `lock_idle_seconds` in `cwc/.config/cwc/scripts/lock-screen.sh`.

### High-contrast mode

`MOD+F6`, the waybar button, and the `MOD+C` menu all run `scripts/high-contrast.sh`.
The mode is on while `~/.cache/high-contrast-mode` exists.
The script switches kitty, Mako, Waybar, rofi, VS Code, btop, the wallpaper, and the system color scheme.
Turning it off restores your selected desktop theme.
The toggle uses `cwctl` to reload cwc and `gsettings` to set `org.gnome.desktop.interface color-scheme`.
The VS Code integration requires a settings file that parses as plain JSON. With the Stow link in place, it edits the tracked VS Code settings.

### Waybar setup

- `custom/mouse` reads battery status from Linux sysfs. The click actions use `mx` to show device details or set DPI. The Linux installer sets up mouse access. If you stow the `mx` package separately, run `mx setup` once.
- External display brightness appears beside the laptop backlight reading while an external display is connected and reports DDC/CI brightness.
- `custom/ai-usage` shows remaining quota for each signed-in CLI and refreshes every five minutes. The widget is hidden when neither CLI is signed in. Hover for the reported windows and their reset times. Left-click opens Codex usage and right-click opens GitHub billing usage. Sign in with `codex login` (ChatGPT) and `copilot login`.
- For a personally billed Copilot AI-credit plan, set `COPILOT_AI_CREDIT_ALLOWANCE` in Waybar's environment to the monthly allowance shown in GitHub billing. The widget then reads the personal AI-credit usage report via `gh`, which needs a fine-grained token with **Plan** read access. See the [quota API and existing widget research](docs/waybar-ai-usage.md).

## mx

`mx` talks HID++ to a Logitech mouse through its `/dev/hidraw` node.
It works over Bluetooth or a USB cable, but not through a Unifying or Bolt receiver. It needs Python 3 and Linux hidraw support. `mx setup` also needs `sudo` and `udevadm`.

| Command | Effect |
|---|---|
| `mx setup` | Installs a udev rule so the other commands work without sudo. Run once. |
| `mx battery` | Charge level and charging state |
| `mx dpi` | Current DPI and the allowed values |
| `mx dpi 1600` | Set the DPI |
| `mx info` | Device, HID++ version, battery, and DPI |
| `mx devices` | List Logitech devices. `*` marks the one in use. |

When several Logitech devices are connected, `mx` picks the one that looks most like a mouse.
To choose by hand, pass `--device` with part of the device name or a `/dev/hidraw` node, or set `MX_DEVICE`.

## ghdeb

`ghdeb RUN_URL [ARTIFACT_NAME]` or `ghdeb OWNER/REPO RUN_ID [ARTIFACT_NAME]` downloads GitHub Actions artifacts and moves any `.deb` files into the current directory. The optional artifact name selects an exact match. Files with matching names in the current directory are replaced.

The installer links `ghdeb` on Linux and macOS. It requires Bash and an authenticated GitHub CLI (`gh`).

## claude-diff

`claude-diff` is a terminal diff viewer in the style of GitHub's "Files changed" tab.
A file tree with line counts sits above the diff of the selected file, and the unchanged lines between hunks are folded until you expand them.
It checks for local changes every two seconds. It needs Git and `uv`. The script requires Python 3.12 or later, and `uv` installs the Textual library on the first run.
PR mode needs an authenticated `gh` and fetches from the current checkout's GitHub `origin`. A PR URL supplies only the number, so use a URL from that repository. Split commands need a kitty window with remote control enabled.

| Command | Effect |
|---|---|
| `claude-diff` | Working tree against the point where the branch split from the default branch |
| `claude-diff main` | Working tree against `main` |
| `claude-diff feat/a feat/b` | What `feat/b` adds on top of `feat/a`, like a pull request |
| `claude-diff feat/a..feat/b` | Plain two-point diff |
| `claude-diff --pr 42` | PR 42 on `origin`, as pushed. `--pr` alone takes the pull request of the current branch. |
| `claude-diff --pr --local` | The local branch of the pull request against its base branch on origin. When the branch is checked out, uncommitted changes are included. |
| `claude-diff --worktree NAME ...` | Run against another worktree of the repository, by directory name, branch, or path. Working-tree comparisons include its uncommitted changes. |
| `claude-diff --pane ...` | Open the viewer in a kitty split to the right of the current window, 45 percent wide |
| `claude-diff --toggle ...` | Open the split, or close it when it is already open |
| `claude-diff --close` | Close the split for this repository |
| `claude-diff --layout side ...` | Put the file tree beside the diff instead of above it. `hidden` starts without it. |

Keys: `j` and `k` or the arrow keys move between files. `Enter` moves focus to the diff. `t` moves the file tree: top, hidden, side. `e` expands every fold of the file, `w` shows the whole file, `c` cycles the context size between 3, 10, and 25 lines, `r` reloads, `q` quits.
When the diff has focus, the arrow keys or `h` and `l` scroll it, also sideways for long lines.
Click a file in the tree or an arrow in a fold line. The mouse wheel scrolls.

The kitty package binds `ctrl+shift+d` to open the split for the directory of the current window, or close it when it is open.
Zsh completes the revisions with branches, tags, and `HEAD`, also after `..` and `...`, `--pr` with the open pull requests, and `--worktree` with the worktrees. The completion file lives in `~/.local/share/zsh/site-functions`, which `.zshrc` adds to `fpath`.
From a Claude Code session, ask Claude to run `claude-diff --pane feat/a feat/b`. The split opens next to that session.

## awesome

Legacy X11 setup, kept as a fallback. `install.sh` asks before installing it.
It clones [awesome-copycats](https://github.com/lcpz/awesome-copycats) into `~/.config/awesome` and links this repo's `rc.lua` and `theme.lua` on top.
Skip it on new machines.

Install Awesome WM 4.x in an X11 session and the Terminus font. The clone includes the `lain` and `freedesktop` Lua modules and the theme assets.
Startup calls `urxvtd` (rxvt-unicode), `unclutter`, and the local `~/.screenlayout/just-laptop.sh` display script. The shortcuts and widgets use Kitty, Firefox, `xsel`, `xbacklight`, `amixer` (ALSA utilities), `mpc` with an MPD server, `ncmpcpp`, and a `screenshot` command on PATH.
