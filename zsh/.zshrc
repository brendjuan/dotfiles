export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="lambda"

plugins=(
  git bazel bun colored-man-pages colorize command-not-found cp dirhistory
  docker docker-compose emoji golang history kitty mise pip podman
  python rsync rust ssh ssh-agent sudo task tmux uv
)
if [[ "$OSTYPE" == darwin* ]]; then
  plugins+=(brew macos)
else
  plugins+=(debian systemd ubuntu yum)
fi

zstyle :omz:plugins:ssh-agent identities dotfiles-keys/personal dotfiles-keys/work
fpath=("$HOME/.local/share/zsh/site-functions" $fpath)

source $ZSH/oh-my-zsh.sh
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"
PROMPT="%{$fg[blue]%}%m%{$reset_color%} $PROMPT"

export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

export PATH="$HOME/.local/bin:$PATH"
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

if [ -d "$HOME/.depot/bin" ]; then
  export DEPOT_INSTALL_DIR="$HOME/.depot/bin"
  export PATH="$DEPOT_INSTALL_DIR:$PATH"
fi

if command -v mise >/dev/null 2>&1; then
  eval "$(mise activate zsh)"
fi

export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac

if [ -r "$HOME/.config/shell/common.sh" ]; then
  . "$HOME/.config/shell/common.sh"
fi

export PATH="$HOME/.pixi/bin:$PATH"
if command -v direnv >/dev/null 2>&1; then
  eval "$(direnv hook zsh)"
fi
