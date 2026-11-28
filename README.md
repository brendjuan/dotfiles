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

On Linux, install GNU Stow, Bash 4 or later, Git, and the OpenSSH client tools. For Zsh, install Oh My Zsh in `~/.oh-my-zsh`. If you use the Wayland desktop, see the [cwc requirements](#cwc).

```bash
git clone <repo-url> ~/Personal/dotfiles
cd ~/Personal/dotfiles
test -f config.env || cp config.env.example config.env
vi config.env
./install.sh
```

`install.sh` does this, in order:

1. Seeds the local files that git does not track: on Linux the lock screen and wallpaper images, on macOS `kitty/current-theme.conf` from `dark.conf`.
2. Asks for personal and work SSH private-key paths. Missing keys are generated only after confirmation.
3. Saves existing files in a timestamped directory under `backups/`. The backup also records SSH paths created during setup.
4. Links each package listed in `packages.sh` into `$HOME`. The list depends on the operating system. Stow creates real directories and links individual files. Changes made through a symlink, such as edits to the shared VS Code settings, reach the repo.
5. Fills the `{{PLACEHOLDER}}` values in the git config from `config.env`, links the selected SSH keys, and enables the SSH config snippets.
6. Linux only: asks whether to install the legacy Awesome WM package.

`./restore.sh` asks you to select a backup and restores saved files to their original paths in your home directory. With GNU Stow installed, it first unlinks the default packages for the current operating system. If you installed the optional Awesome WM overlay, remove it separately.

Backups made by the current installer also restore previous SSH key symlinks and remove aliases that still match the ones created during install. A new SSH config is removed if it still contains only the generated header.

To link or unlink a single package:

```bash
stow --no-folding -t "$HOME" kitty
stow --no-folding -D -t "$HOME" kitty
```

### Install on macOS

Run these commands from the dotfiles directory. `brew bundle` installs stow, git, git-lfs, gh, tmux, uv, emacs, kitty, and VS Code.
The Oh My Zsh step runs only if `~/.oh-my-zsh` is missing. `--keep-zshrc` preserves your existing `.zshrc` so `install.sh` can back it up.

```bash
brew bundle
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended --keep-zshrc
fi
test -f config.env || cp config.env.example config.env
emacs -nw config.env
./install.sh
```

`install.sh` detects macOS with `uname` and stows the packages in `MACOS_PACKAGES`.
The [macOS](#macos) section lists which packages are included and why.

## config.env

`config.env` is local to the checkout. The installer writes your Git names and email addresses into the tracked files `git/.gitconfig` and `git/.gitconfig-personal`. Keep those generated values out of commits, including after using `restore.sh` to restore your home files.

| Variable | Used by | Meaning |
|---|---|---|
| `WORK_GIT_NAME`, `WORK_GIT_EMAIL` | `~/.gitconfig` | Default git identity |
| `PERSONAL_GIT_NAME`, `PERSONAL_GIT_EMAIL` | `~/.gitconfig-personal` | Git identity for repositories under `~/Personal/` |
| `PERSONAL_SSH_KEY`, `WORK_SSH_KEY` | `install.sh` | Optional existing private-key paths; skip the key-path prompts. Accept absolute paths, `~/` paths, or paths relative to the directory where you run the installer. |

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
| `kitty` | Terminal. `current-theme.conf` is a local file. On Linux the high-contrast toggle writes it, on macOS `install.sh` seeds it from `dark.conf`. |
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

`scripts/` holds tools that are not stowed:

- `gen_lockscreen.py` and `glitch-wallpaper.sh` generate the lock screen and wallpaper images. They need Pillow and ImageMagick.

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

The `shell` package uses `lspci` for GPU detection when it is available.

## cwc

Install cwc with the `cwcle`, `flayout`, and `dwl-ipc` plugins, plus Waybar with the `dwl/tags` and `dwl/window` modules. The desktop config also uses Mako, swaybg, swayidle, swaylock, a Wayland-capable rofi, and kitty. Startup also launches CopyQ and `playerctld`.

Battery and device notifications use `notify-send`. For the battery overlays, install Python 3, PyGObject with the GTK 3 and GTK Layer Shell typelibs, and Pycairo. Waybar and rofi use Hack Nerd Font.

Key bindings live in `cwc/.config/cwc/keybind.lua`. `MOD+F2` lists them in rofi. `MOD+H` focuses the window to the left.
`MOD+CTRL+R` reloads the compositor config. `MOD+C` opens a menu of custom commands.

### High-contrast mode

`MOD+F6`, the waybar button, and the `MOD+C` menu all run `scripts/high-contrast.sh`.
The mode is on while `~/.cache/high-contrast-mode` exists.
The script switches kitty, Mako, Waybar, rofi, VS Code, btop, the wallpaper, and the system color scheme.
The toggle needs `flock`. Inverting the wallpaper uses ImageMagick's `convert`, and the system color scheme uses `gsettings` with the `org.gnome.desktop.interface` schema. The toggle uses `cwctl` to reload cwc and apply the border colors.
The VS Code integration requires `jq` and a settings file that parses as plain JSON. With the Stow link in place, it edits the tracked VS Code settings.

### Waybar setup

- `custom/mouse` reads battery status from Linux sysfs. For the click actions that show device details or set DPI, install the `mx` package and run `mx setup` once to grant access to the mouse.

## mx

`mx` talks HID++ to a Logitech mouse through its `/dev/hidraw` node.
It works over Bluetooth or a USB cable, but not through a Unifying or Bolt receiver. It needs only Python 3.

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
