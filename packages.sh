DOTFILES_OS="$(uname -s)"

LINUX_PACKAGES=(shell zsh bash git kitty mako swaylock cwc vscode k4 tmux claude mx claude-diff ghdeb ssh)
MACOS_PACKAGES=(shell zsh git kitty vscode-macos k4 tmux claude claude-diff ghdeb ssh)

if [ "$DOTFILES_OS" = "Darwin" ]; then
    PACKAGES=("${MACOS_PACKAGES[@]}")
else
    PACKAGES=("${LINUX_PACKAGES[@]}")
fi
