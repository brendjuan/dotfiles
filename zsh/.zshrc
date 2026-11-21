export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="lambda"

zstyle :omz:plugins:ssh-agent identities dotfiles-keys/personal dotfiles-keys/work

plugins=(git bazel bun colored-man-pages colorize command-not-found cp dirhistory docker docker-compose emoji golang history kitty mise nomad pip podman python rsync rust ssh ssh-agent sudo task tmux uv)
if [[ "$OSTYPE" == darwin* ]]; then
  plugins+=(brew macos)
else
  plugins+=(debian systemd ubuntu yum)
fi

fpath=("$HOME/.local/share/zsh/site-functions" $fpath)

source $ZSH/oh-my-zsh.sh

[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

export PATH="$HOME/.local/bin:$PATH"
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

PROMPT="%{$fg[blue]%}%m%{$reset_color%} $PROMPT"

if [ -d "$HOME/.depot/bin" ]; then
  export DEPOT_INSTALL_DIR="$HOME/.depot/bin"
  export PATH="$DEPOT_INSTALL_DIR:$PATH"
fi

if command -v mise >/dev/null 2>&1; then
  eval "$(mise activate zsh)"
fi

if [ -d "$HOME/.local/share/pnpm" ]; then
  export PNPM_HOME="$HOME/.local/share/pnpm"
  case ":$PATH:" in
    *":$PNPM_HOME:"*) ;;
    *) export PATH="$PNPM_HOME:$PATH" ;;
  esac
fi

alias emacs="emacs -nw"
export VISUAL="emacs -nw"
export EDITOR="$VISUAL"

export OBSIDIAN_VAULT="$HOME/Documents/Base"
export CLAUDE_OBSIDIAN_VAULT="$OBSIDIAN_VAULT/Claude"

if lspci 2>/dev/null | grep -qi 'VGA.*Intel' && ! lspci 2>/dev/null | grep -qi 'VGA.*NVIDIA\|VGA.*AMD.*Radeon'; then
  export LIBGL_ALWAYS_SOFTWARE=0
fi

if lspci 2>/dev/null | grep -qi 'VGA.*NVIDIA'; then
  prime-run() {
    __NV_PRIME_RENDER_OFFLOAD=1 \
    __GLX_VENDOR_LIBRARY_NAME=nvidia \
    __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/10_nvidia.json \
    "$@"
  }
elif lspci 2>/dev/null | grep -qi 'VGA.*AMD.*Radeon'; then
  prime-run() { DRI_PRIME=1 "$@"; }
else
  prime-run() { "$@"; }
fi

export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac

export PATH="$HOME/.pixi/bin:$PATH"

nom() { sudo systemctl "$1" nomad.service; }

if command -v direnv >/dev/null 2>&1; then
  eval "$(direnv hook zsh)"

fi
