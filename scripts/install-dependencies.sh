#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "$0")/.." && pwd)"
export PATH="$PATH:$HOME/.local/bin:${CARGO_HOME:-$HOME/.cargo}/bin"

install_cli() {
    local name="$1" url="$2" interpreter="$3"
    if ! command -v "$name" >/dev/null; then
        echo "Installing $name..."
        curl -fsSL "$url" | "$interpreter"
    fi
}

install_apt_packages() {
    local package candidate
    local available=() missing=()
    for package in "$@"; do
        candidate=$(LC_ALL=C apt-cache policy "$package" | awk '/Candidate:/ {print $2}')
        if [[ -n "$candidate" && "$candidate" != "(none)" ]]; then
            available+=("$package")
        else
            missing+=("$package")
        fi
    done
    if [ "${#missing[@]}" -gt 0 ]; then
        printf 'Unavailable from configured APT repositories: %s\n' "${missing[*]}" >&2
    fi
    if [ "${#available[@]}" -gt 0 ]; then
        sudo apt-get install "${available[@]}"
    fi
}

case "$1" in
    Darwin)
        if ! command -v brew >/dev/null; then
            echo "Install Homebrew and add brew to PATH, then rerun install.sh." >&2
            exit 1
        fi
        HOMEBREW_NO_INSTALL_CLEANUP=1 brew bundle install --no-upgrade --file="$DOTFILES_DIR/Brewfile"
        ;;
    Linux)
        if ! command -v apt-get >/dev/null; then
            echo "Automatic Linux dependency installation requires APT. See Dependencies in README.md." >&2
            exit 1
        fi
        sudo apt-get update
        if ! command -v firefox >/dev/null && ! command -v firefox-esr >/dev/null; then
            browser=firefox
            if LC_ALL=C apt-cache policy firefox-esr | awk '/Candidate:/ && $2 != "(none)" {found=1} END {exit !found}'; then
                browser=firefox-esr
            fi
        fi
        install_apt_packages stow bash zsh git git-lfs openssh-client emacs kitty tmux ncurses-term gh \
            curl ca-certificates unzip fontconfig bash-completion pciutils direnv jq \
            build-essential cmake make pkgconf ninja-build ripgrep libcurl4-openssl-dev glow \
            mako-notifier swaybg swayidle swaylock copyq playerctl dbus systemd udev \
            polkit-kde-agent-1 x11-xserver-utils waybar rofi papirus-icon-theme procps \
            python3 python-is-python3 python3-gi python3-cairo python3-gi-cairo python3-pil \
            gir1.2-gtk-3.0 gir1.2-gtklayershell-0.1 gir1.2-pango-1.0 fonts-noto-cjk \
            libnotify-bin grim slurp wf-recorder brightnessctl i2c-tools pulseaudio-utils wireplumber \
            pipewire-pulse quodlibet xdg-utils btop network-manager util-linux psmisc \
            imagemagick libglib2.0-bin gsettings-desktop-schemas ${browser:+"$browser"}

        downloads=$(mktemp -d)
        trap 'rm -rf -- "$downloads"' EXIT
        if ! command -v code >/dev/null; then
            case "$(dpkg --print-architecture)" in
                amd64) code_arch=x64 ;;
                arm64) code_arch=arm64 ;;
                armhf) code_arch=armhf ;;
                *) code_arch= ;;
            esac
            if [ -n "$code_arch" ]; then
                curl -fsSL "https://update.code.visualstudio.com/latest/linux-deb-$code_arch/stable" -o "$downloads/code.deb"
                sudo apt-get install "$downloads/code.deb"
            else
                echo "Install VS Code manually for this architecture." >&2
            fi
        fi
        if command -v code >/dev/null; then
            code --install-extension anthropic.claude-code
        fi
        if ! command -v acli >/dev/null; then
            acli_arch=$(dpkg --print-architecture)
            case "$acli_arch" in
                amd64|arm64)
                    curl -fsSL "https://acli.atlassian.com/linux/latest/acli_linux_${acli_arch}.deb" -o "$downloads/acli.deb"
                    sudo apt-get install "$downloads/acli.deb"
                    ;;
                *)
                    echo "Atlassian CLI is unavailable for Linux architecture $acli_arch." >&2
                    ;;
            esac
        fi

        font_dir="$HOME/.local/share/fonts/NerdFonts"
        for font in Hack JetBrainsMono; do
            if [ ! -f "$font_dir/${font}NerdFont-Regular.ttf" ]; then
                curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$font.zip" -o "$downloads/$font.zip"
                mkdir -p "$font_dir"
                unzip -oq "$downloads/$font.zip" '*.ttf' -d "$font_dir"
            fi
        done
        fc-cache "$font_dir"

        icon_dir="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
        if [ ! -d "$icon_dir/Bibata-Modern-Classic" ]; then
            curl -fsSL https://github.com/ful1e5/Bibata_Cursor/releases/latest/download/Bibata-Modern-Classic.tar.xz -o "$downloads/bibata.tar.xz"
            mkdir -p "$icon_dir"
            tar -xJf "$downloads/bibata.tar.xz" -C "$icon_dir"
        fi
        install_cli uv https://astral.sh/uv/install.sh sh
        ;;
    awesome)
        install_apt_packages awesome xfonts-terminus rxvt-unicode unclutter xsel xbacklight alsa-utils mpc ncmpcpp
        exit 0
        ;;
    *)
        echo "Automatic dependency installation is available on macOS and APT-based Linux." >&2
        exit 1
        ;;
esac

if ! command -v rustc >/dev/null; then
    echo "Installing Rust..."
    curl --proto '=https' --tlsv1.2 -fsSL https://sh.rustup.rs | sh -s -- -y --no-modify-path
fi
if [[ "$1" == Linux ]] && ! command -v mdcat >/dev/null; then
    cargo install --locked mdcat
fi
install_cli mise https://mise.run sh

if [ ! -d "$HOME/.oh-my-zsh" ]; then
    curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh |
        sh -s -- --unattended --keep-zshrc
fi

install_cli codex https://chatgpt.com/codex/install.sh sh
install_cli copilot https://gh.io/copilot-install bash
install_cli claude https://claude.ai/install.sh bash
