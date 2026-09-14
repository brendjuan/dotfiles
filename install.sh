#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG_FILE="$DOTFILES_DIR/config.env"
source "$DOTFILES_DIR/packages.sh"

sedi() {
    if [ "$DOTFILES_OS" = "Darwin" ]; then
        sed -i '' "$@"
    else
        sed -i "$@"
    fi
}

if ! command -v stow &>/dev/null; then
    echo "GNU Stow is required but not installed."
    if [ "$DOTFILES_OS" = "Darwin" ]; then
        echo "Install it with: brew install stow"
    else
        echo "Install it with: sudo apt install stow"
    fi
    exit 1
fi

if [ ! -f "$CONFIG_FILE" ]; then
    echo "Missing config.env — copy the example and fill it in:"
    echo "  cp config.env.example config.env"
    exit 1
fi
source "$CONFIG_FILE"

if [ "$DOTFILES_OS" = "Darwin" ]; then
    KITTY_THEME="$DOTFILES_DIR/kitty/.config/kitty/current-theme.conf"
    if [ ! -f "$KITTY_THEME" ]; then
        echo "No current-theme.conf found, seeding from dark.conf..."
        cp "$DOTFILES_DIR/kitty/.config/kitty/dark.conf" "$KITTY_THEME"
    fi
else
    LOCKSCREEN="$DOTFILES_DIR/swaylock/.config/swaylock/img/lockscreen.png"
    if [ ! -f "$LOCKSCREEN" ]; then
        echo "No lockscreen.png found, linking example..."
        ln -s lockscreen.png.example "$LOCKSCREEN"
    fi

    WALLPAPER="$DOTFILES_DIR/cwc/.config/cwc/wallpaper.png"
    WALLPAPER_DEFAULT="$DOTFILES_DIR/cwc/.config/cwc/wallpaper.png.default"
    if [ ! -f "$WALLPAPER" ] && [ -f "$WALLPAPER_DEFAULT" ]; then
        echo "No wallpaper.png found, seeding from default..."
        cp "$WALLPAPER_DEFAULT" "$WALLPAPER"
    fi
fi

echo "Backing up existing files that would be overwritten..."

BACKUP_TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_DIR="$DOTFILES_DIR/backups/$BACKUP_TIMESTAMP"
backed_up=0

for pkg in "${PACKAGES[@]}"; do
    if [ -d "$DOTFILES_DIR/$pkg" ]; then
        while IFS= read -r rel_path; do
            target="$HOME/$rel_path"
            if [ -e "$target" ] || [ -L "$target" ]; then
                mkdir -p "$BACKUP_DIR/$(dirname "$rel_path")"
                cp -rL "$target" "$BACKUP_DIR/$rel_path"
                echo "  backed up: ~/$rel_path"
                backed_up=1
            fi
        done < <(cd "$DOTFILES_DIR/$pkg" && find . \( -type f -o -type l \) | sed 's|^\./||')
    fi
done

if [ "$backed_up" -eq 1 ]; then
    echo "Backups saved to: $BACKUP_DIR"
else
    echo "  (no existing files to back up)"
    rmdir "$BACKUP_DIR" 2>/dev/null || true
fi

echo ""
echo "Stowing dotfiles from $DOTFILES_DIR"

for pkg in "${PACKAGES[@]}"; do
    if [ -d "$DOTFILES_DIR/$pkg" ]; then
        echo "  -> $pkg"
        stow -d "$DOTFILES_DIR" -t "$HOME" --adopt --no-folding "$pkg"
    else
        echo "  !! $pkg not found, skipping"
    fi
done

echo ""
echo "Restoring repo state (undoing any adopted diffs)..."
git -C "$DOTFILES_DIR" checkout -- .

echo "Applying config..."
sedi "s|{{WORK_GIT_NAME}}|$WORK_GIT_NAME|g; s|{{WORK_GIT_EMAIL}}|$WORK_GIT_EMAIL|g" "$DOTFILES_DIR/git/.gitconfig"
sedi "s|{{PERSONAL_GIT_NAME}}|$PERSONAL_GIT_NAME|g; s|{{PERSONAL_GIT_EMAIL}}|$PERSONAL_GIT_EMAIL|g" "$DOTFILES_DIR/git/.gitconfig-personal"

if [ "$DOTFILES_OS" = "Darwin" ]; then
    echo ""
    echo "Done! All packages stowed."
    exit 0
fi

read -rp "Set up Awesome WM config? [y/N] " awesome_answer
if [[ "${awesome_answer,,}" == "y" ]]; then
    AWESOME_DIR="$HOME/.config/awesome"

    if [ ! -d "$AWESOME_DIR/.git" ]; then
        echo "Cloning awesome-copycats..."
        git clone --recurse-submodules https://github.com/lcpz/awesome-copycats "$AWESOME_DIR"
    else
        echo "awesome-copycats already cloned, skipping."
    fi

    while IFS= read -r rel_path; do
        target="$HOME/$rel_path"
        if [ -e "$target" ] || [ -L "$target" ]; then
            mkdir -p "$BACKUP_DIR/$(dirname "$rel_path")"
            cp -rL "$target" "$BACKUP_DIR/$rel_path"
            echo "  backed up: ~/$rel_path"
        fi
    done < <(cd "$DOTFILES_DIR/awesome" && find . -type f | sed 's|^\./||')

    echo "  -> awesome (overlay)"
    stow -d "$DOTFILES_DIR" -t "$HOME" --adopt awesome
    git -C "$DOTFILES_DIR" checkout -- awesome

    AWESOME_WALL="$AWESOME_DIR/themes/powerarrow-dark/wall.jpg"
    if [ ! -f "$AWESOME_WALL" ] || [ -L "$AWESOME_WALL" ]; then
        echo "No wall.jpg found, linking backup..."
        ln -sf wall.jpg.bak "$AWESOME_WALL"
    fi

    git -C "$AWESOME_DIR" update-index --assume-unchanged rc.lua 2>/dev/null || true
    git -C "$AWESOME_DIR" update-index --assume-unchanged themes/powerarrow-dark/theme.lua 2>/dev/null || true
fi

echo ""
echo "Done! All packages stowed."
