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

install_dependencies=false
if [ -t 0 ] &&
    read -r -p "Install dependencies and the Codex, Copilot, and Claude CLIs (excluding cwcwm)? [y/N] " dependency_answer &&
    [[ "$dependency_answer" == [yY] || "$dependency_answer" == [yY][eE][sS] ]]; then
    bash "$DOTFILES_DIR/scripts/install-dependencies.sh" "$DOTFILES_OS"
    export PATH="$PATH:$HOME/.local/bin"
    install_dependencies=true
fi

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
source "$DOTFILES_DIR/cwc/.config/cwc/scripts/theme.sh"

saved_theme=$(read_desktop_theme)
desktop_theme="${DOTFILES_THEME:-}"
if [ -n "$desktop_theme" ]; then
    case "$desktop_theme" in
        soft|glitchcore) ;;
        *)
            echo "Set DOTFILES_THEME to soft or glitchcore." >&2
            exit 1
            ;;
    esac
elif [ -t 0 ]; then
    while read -r -p "Desktop theme [1) soft, 2) glitchcore] ($saved_theme): " theme_answer; do
        case "$theme_answer" in
            '') desktop_theme="$saved_theme"; break ;;
            1|soft) desktop_theme=soft; break ;;
            2|glitchcore) desktop_theme=glitchcore; break ;;
            *) echo "Choose 1 (soft) or 2 (glitchcore)." >&2 ;;
        esac
    done
fi
desktop_theme="${desktop_theme:-$saved_theme}"
load_theme_assets "$desktop_theme"
if [ "$DOTFILES_OS" = "Darwin" ]; then
    KITTY_THEME="$KITTY_DARK_THEME"
fi

if [ "$DOTFILES_OS" != "Darwin" ]; then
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

SSH_DIR="$HOME/.ssh"
mkdir -p "$SSH_DIR" && chmod 700 "$SSH_DIR"
SSH_KEY_DIR="$SSH_DIR/dotfiles-keys"

select_ssh_key() {
    local account="$1" default_key="$2" configured_key="$3" email="$4"
    local key_path answer

    if [ -L "$SSH_KEY_DIR/$account" ]; then
        default_key=$(readlink "$SSH_KEY_DIR/$account")
        case "$default_key" in
            /*) ;;
            *) default_key="$SSH_KEY_DIR/$default_key" ;;
        esac
    fi

    while true; do
        if [ -n "$configured_key" ]; then
            key_path="$configured_key"
        else
            if ! read -r -p "Path to $account SSH private key [$default_key]: " key_path; then
                echo "Set PERSONAL_SSH_KEY and WORK_SSH_KEY in config.env for unattended installs." >&2
                exit 1
            fi
            key_path="${key_path:-$default_key}"
        fi

        case "$key_path" in
            \~) key_path="$HOME" ;;
            \~/*) key_path="$HOME/${key_path:2}" ;;
            /*) ;;
            *) key_path="$PWD/$key_path" ;;
        esac

        if [[ "$key_path" == *.pub ]]; then
            echo "Select the private key, without the .pub suffix." >&2
        elif [ -f "$key_path" ] && [ -r "$key_path" ]; then
            SELECTED_SSH_KEY="$key_path"
            return
        elif [ -e "$key_path" ] || [ -L "$key_path" ] || [ -e "$key_path.pub" ] || [ -L "$key_path.pub" ]; then
            echo "Cannot use $key_path; refusing to overwrite an existing file or key pair." >&2
        elif [ ! -d "$(dirname "$key_path")" ]; then
            echo "The directory for $key_path does not exist." >&2
        else
            if read -r -p "No key at $key_path. Generate a new Ed25519 key there? [y/N] " answer \
                && [[ "$answer" == [yY] || "$answer" == [yY][eE][sS] ]]; then
                ssh-keygen -t ed25519 -f "$key_path" -C "$email"
                echo "Add $key_path.pub to your $account GitHub account."
                SELECTED_SSH_KEY="$key_path"
                return
            fi
            echo "Choose an existing $account private key, or confirm generation of a new one." >&2
        fi

        if [ -n "$configured_key" ]; then
            exit 1
        fi
    done
}

echo "Select SSH keys (existing keys stay in their original locations)."
echo "Existing keys with public-key files:"
for public_key in "$SSH_DIR"/*.pub; do
    [ -f "$public_key" ] || continue
    printf '  %s\n' "${public_key%.pub}"
done
select_ssh_key personal "$SSH_DIR/id_ed25519_personal" "${PERSONAL_SSH_KEY:-}" "$PERSONAL_GIT_EMAIL"
PERSONAL_KEY="$SELECTED_SSH_KEY"
select_ssh_key work "$SSH_DIR/id_ed25519" "${WORK_SSH_KEY:-}" "$WORK_GIT_EMAIL"
WORK_KEY="$SELECTED_SSH_KEY"

# Check alias conflicts before Stow changes any files.
for account in personal work; do
    if [ "$account" = personal ]; then key_path="$PERSONAL_KEY"; else key_path="$WORK_KEY"; fi
    for suffix in '' .pub; do
        key_link="$SSH_KEY_DIR/$account$suffix"
        if [ -e "$key_link" ] && [ ! -L "$key_link" ] && [ ! "$key_path$suffix" -ef "$key_link" ]; then
            echo "Refusing to replace $key_link; move it aside or select it as the $account key." >&2
            exit 1
        fi
    done
done

echo "Backing up existing files that would be overwritten..."

BACKUP_TIMESTAMP=$(date +%Y%m%d_%H%M%S)
mkdir -p "$DOTFILES_DIR/backups"
BACKUP_DIR=$(mktemp -d "$DOTFILES_DIR/backups/$BACKUP_TIMESTAMP.XXXXXX")
RESTORE_METADATA="$BACKUP_DIR/.dotfiles-restore"
mkdir "$RESTORE_METADATA"

SSH_CONFIG="$SSH_DIR/config"
ssh_include_header=$'Include config.d/*.conf\n\nHost *'
if [ -e "$SSH_CONFIG" ] && [ ! -f "$SSH_CONFIG" ]; then
    echo "Cannot use $SSH_CONFIG as an SSH config file." >&2
    exit 1
fi
if [ -f "$SSH_CONFIG" ] || [ -L "$SSH_CONFIG" ]; then
    mkdir -p "$BACKUP_DIR/.ssh"
    cp -pP "$SSH_CONFIG" "$BACKUP_DIR/.ssh/config"
    echo "  backed up: ~/.ssh/config"
else
    printf '%s\n' "$ssh_include_header" > "$RESTORE_METADATA/created-ssh-config"
fi

for name in personal personal.pub work work.pub; do
    key_link="$SSH_KEY_DIR/$name"
    if [ -L "$key_link" ]; then
        mkdir -p "$BACKUP_DIR/.ssh/dotfiles-keys"
        cp -P "$key_link" "$BACKUP_DIR/.ssh/dotfiles-keys/"
        echo "  backed up: ~/.ssh/dotfiles-keys/$name"
    fi
done

for pkg in "${PACKAGES[@]}"; do
    if [ -d "$DOTFILES_DIR/$pkg" ]; then
        while IFS= read -r rel_path; do
            [ "$rel_path" != ".config/kitty/current-theme.conf" ] || continue
            target="$HOME/$rel_path"
            if [ -L "$target" ] && [ ! -e "$target" ]; then
                echo "  removed broken symlink: ~/$rel_path -> $(readlink "$target")"
                rm "$target"
            elif [ -e "$target" ] || [ -L "$target" ]; then
                mkdir -p "$BACKUP_DIR/$(dirname "$rel_path")"
                cp -rL "$target" "$BACKUP_DIR/$rel_path"
                echo "  backed up: ~/$rel_path"
                # Clear conflicts after backing them up so Stow never adopts
                # home-directory contents over local changes in the repo.
                if [ -L "$target" ] && [ "$target" -ef "$DOTFILES_DIR/$pkg/$rel_path" ]; then
                    continue
                fi
                if [ -f "$target" ] || [ -L "$target" ]; then
                    rm "$target"
                fi
            fi
        done < <(cd "$DOTFILES_DIR/$pkg" && find . \( -type f -o -type l \) | sed 's|^\./||')
    fi
done

echo "Backups saved to: $BACKUP_DIR"

echo ""
echo "Stowing dotfiles from $DOTFILES_DIR"

for pkg in "${PACKAGES[@]}"; do
    if [ -d "$DOTFILES_DIR/$pkg" ]; then
        echo "  -> $pkg"
        stow -d "$DOTFILES_DIR" -t "$HOME" --no-folding --ignore='(^|/)current-theme[.]conf$' "$pkg"
    else
        echo "  !! $pkg not found, skipping"
    fi
done

install_theme_file() {
    local rel_path="$1" target="$HOME/$1" temp
    if [ -d "$target" ]; then
        echo "Cannot use $target as a theme file." >&2
        return 1
    fi

    mkdir -p "$(dirname "$target")"
    temp=$(mktemp "$target.XXXXXX")
    cat > "$temp"

    if [ -e "$target" ] || [ -L "$target" ]; then
        mkdir -p "$BACKUP_DIR/$(dirname "$rel_path")"
        cp -pP "$target" "$BACKUP_DIR/$rel_path"
    else
        mkdir -p "$RESTORE_METADATA/created-theme-files/$(dirname "$rel_path")"
        cp -p "$temp" "$RESTORE_METADATA/created-theme-files/$rel_path"
    fi
    mv -f "$temp" "$target"
}

install_theme_file ".config/kitty/current-theme.conf" < "$KITTY_THEME"
install_theme_file "${DESKTOP_THEME_FILE#"$HOME"/}" <<< "$desktop_theme"
echo "Selected desktop theme: $desktop_theme"

if [ "$DOTFILES_OS" = "Linux" ] && [ -x "$HOME/.local/bin/mx" ]; then
    echo ""
    echo "Setting up Logitech mouse access..."
    if ! "$HOME/.local/bin/mx" setup; then
        echo 'Mouse access setup failed. Run ~/.local/bin/mx setup to retry.' >&2
    fi
fi

echo ""
echo "Restoring Git identity templates..."
# Generated configs may have skip-worktree set to hide their local values.
git -C "$DOTFILES_DIR" checkout --ignore-skip-worktree-bits -- git/.gitconfig git/.gitconfig-personal

echo "Applying config..."
sedi "s|{{WORK_GIT_NAME}}|$WORK_GIT_NAME|g; s|{{WORK_GIT_EMAIL}}|$WORK_GIT_EMAIL|g" "$DOTFILES_DIR/git/.gitconfig"
sedi "s|{{PERSONAL_GIT_NAME}}|$PERSONAL_GIT_NAME|g; s|{{PERSONAL_GIT_EMAIL}}|$PERSONAL_GIT_EMAIL|g" "$DOTFILES_DIR/git/.gitconfig-personal"

mkdir -p "$SSH_KEY_DIR" && chmod 700 "$SSH_KEY_DIR"
for account in personal work; do
    if [ "$account" = personal ]; then key_path="$PERSONAL_KEY"; else key_path="$WORK_KEY"; fi
    for suffix in '' .pub; do
        key_link="$SSH_KEY_DIR/$account$suffix"
        if [ "$key_path$suffix" -ef "$key_link" ]; then
            continue
        fi
        if [ -f "$key_path$suffix" ]; then
            if [ ! -e "$key_link" ] && [ ! -L "$key_link" ]; then
                mkdir -p "$RESTORE_METADATA/created-key-links"
                ln -s "$key_path$suffix" "$RESTORE_METADATA/created-key-links/$account$suffix"
            fi
            ln -sfn "$key_path$suffix" "$key_link"
        elif [ -L "$key_link" ]; then
            rm "$key_link"
        fi
    done
done

if [ ! -f "$SSH_CONFIG" ] || [ -L "$SSH_CONFIG" ] || [ "$(head -n 3 "$SSH_CONFIG")" != "$ssh_include_header" ]; then
    echo "Adding Include to ~/.ssh/config..."
    ssh_config_tmp=$(mktemp "$SSH_DIR/config.XXXXXX")
    {
        # Reset the Host context left by included files before existing settings.
        printf '%s\n' "$ssh_include_header"
        if [ -f "$SSH_CONFIG" ]; then
            sed '/^Include config\.d\/\*\.conf$/d' "$SSH_CONFIG"
        fi
    } > "$ssh_config_tmp"
    mv -f "$ssh_config_tmp" "$SSH_CONFIG"
fi
chmod 600 "$SSH_CONFIG"

echo ""
echo "Installing agent skills (mattpocock/skills)..."
"$DOTFILES_DIR/scripts/install-agent-skills.sh"

if [ "$DOTFILES_OS" = "Darwin" ]; then
    echo ""
    echo "Done! All packages stowed."
    exit 0
fi

if read -rp "Set up Awesome WM config? [y/N] " awesome_answer && [[ "${awesome_answer,,}" == "y" ]]; then
    if $install_dependencies; then
        bash "$DOTFILES_DIR/scripts/install-dependencies.sh" awesome
    fi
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
