alias emacs="emacs -nw"
if [ "${TERM:-}" = "xterm-kitty" ]; then
  alias ssh="TERM=xterm ssh"
fi
export VISUAL="emacs -nw"
export EDITOR="$VISUAL"

prime-run() { "$@"; }

if command -v lspci >/dev/null 2>&1 && _dotfiles_gpu_devices=$(lspci 2>/dev/null); then
  if command grep -qi 'VGA.*NVIDIA' <<< "$_dotfiles_gpu_devices"; then
    prime-run() {
      __NV_PRIME_RENDER_OFFLOAD=1 \
      __GLX_VENDOR_LIBRARY_NAME=nvidia \
      __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/10_nvidia.json \
      "$@"
    }
  elif command grep -qi 'VGA.*AMD.*Radeon' <<< "$_dotfiles_gpu_devices"; then
    prime-run() { DRI_PRIME=1 "$@"; }
  elif command grep -qi 'VGA.*Intel' <<< "$_dotfiles_gpu_devices"; then
    export LIBGL_ALWAYS_SOFTWARE=0
  fi
fi
unset _dotfiles_gpu_devices
