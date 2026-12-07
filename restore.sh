#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
BACKUP_BASE="$DOTFILES_DIR/backups"
source "$DOTFILES_DIR/packages.sh"

if [ ! -d "$BACKUP_BASE" ] || [ -z "$(ls -A "$BACKUP_BASE" 2>/dev/null)" ]; then
    echo "No backups found in $BACKUP_BASE"
    exit 1
fi

echo "Available backups:"
echo ""
backups=()
i=1
for dir in "$BACKUP_BASE"/*/; do
    [ -d "$dir" ] || continue
    name=$(basename "$dir")
    backups+=("${dir%/}")
    echo "  $i) $name"
    i=$((i + 1))
done

if [ ${#backups[@]} -eq 0 ]; then
    echo "No backups found."
    exit 1
fi

echo ""
read -rp "Select a backup to restore [1-${#backups[@]}]: " choice

if ! [[ "$choice" =~ ^[0-9]+$ ]] || [ "$choice" -lt 1 ] || [ "$choice" -gt ${#backups[@]} ]; then
    echo "Invalid selection."
    exit 1
fi

BACKUP_DIR="${backups[$((choice - 1))]}"
RESTORE_METADATA="$BACKUP_DIR/.dotfiles-restore"
echo ""
echo "Restoring from: $(basename "$BACKUP_DIR")"
echo ""

if command -v stow &>/dev/null; then
    for pkg in "${PACKAGES[@]}"; do
        if [ -d "$DOTFILES_DIR/$pkg" ]; then
            stow -d "$DOTFILES_DIR" -t "$HOME" --no-folding --ignore='(^|/)current-theme[.]conf$' -D "$pkg" 2>/dev/null || true
        fi
    done
fi

restored=0
while IFS= read -r -d '' backed_file; do
    rel_path="${backed_file#"$BACKUP_DIR"/}"
    case "$rel_path" in .dotfiles-restore/*) continue ;; esac
    target="$HOME/$rel_path"
    mkdir -p "$(dirname "$target")"

    if [ -L "$target" ]; then
        rm "$target"
    elif [ -d "$target" ]; then
        echo "Cannot restore ~/$rel_path over a directory." >&2
        exit 1
    fi

    cp -pP "$backed_file" "$target"
    echo "  restored: ~/$rel_path"
    restored=1
done < <(find "$BACKUP_DIR" \( -type f -o -type l \) -print0)

for rel_path in .config/dotfiles/desktop-theme .config/kitty/current-theme.conf; do
    created_file="$RESTORE_METADATA/created-theme-files/$rel_path"
    target="$HOME/$rel_path"
    if [ -f "$created_file" ] && [ -f "$target" ] && [ ! -L "$target" ] &&
        cmp -s "$created_file" "$target"; then
        rm "$target"
        echo "  removed: ~/$rel_path"
        restored=1
    fi
done

SSH_CONFIG="$HOME/.ssh/config"
if [ -f "$RESTORE_METADATA/created-ssh-config" ] &&
    [ -f "$SSH_CONFIG" ] && [ ! -L "$SSH_CONFIG" ] &&
    cmp -s "$RESTORE_METADATA/created-ssh-config" "$SSH_CONFIG"; then
    rm "$SSH_CONFIG"
    echo "  removed: ~/.ssh/config"
    restored=1
fi

for name in personal personal.pub work work.pub; do
    created_link="$RESTORE_METADATA/created-key-links/$name"
    rel_path=".ssh/dotfiles-keys/$name"
    key_link="$HOME/$rel_path"
    if [ -L "$created_link" ] && [ -L "$key_link" ] &&
        [ "$(readlink "$created_link")" = "$(readlink "$key_link")" ]; then
        rm "$key_link"
        echo "  removed: ~/$rel_path"
        restored=1
    fi
done

if [ "$restored" -eq 1 ]; then
    echo ""
    echo "Done! Restored backup."
else
    echo "No files found in that backup."
fi
