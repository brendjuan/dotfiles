#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "$0")/theme.sh"

lock_idle_seconds=120
locker=(swaylock)
if [[ $(read_desktop_theme) == glitchcore ]]; then
    locker+=(-C "$HOME/.config/swaylock/glitchcore.conf")
fi

lock_session() (
    idle_pid=
    stop_idle_timer() {
        if [[ -n $idle_pid ]]; then
            kill "$idle_pid" 2>/dev/null || true
            wait "$idle_pid" 2>/dev/null || true
        fi
    }
    trap stop_idle_timer EXIT
    trap 'exit 1' HUP INT TERM

    coproc LOCKER { exec "${locker[@]}" --ready-fd 3 3>&1 >&2; }
    locker_pid=$!
    if [[ -z ${LOCKER[0]:-} ]] || ! IFS= read -r -u "${LOCKER[0]}"; then
        wait "$locker_pid"
        return 1
    fi

    swayidle -C /dev/null -w \
        timeout "$lock_idle_seconds" 'cwctl screen --filter "*" set dpms false >/dev/null' \
        resume 'cwctl screen --filter "*" set dpms true >/dev/null' >&2 &
    idle_pid=$!

    if [[ ${1:-} == --before-sleep ]]; then
        printf '\n'
    fi
    wait "$locker_pid"
)

if [[ ${1:-} == --before-sleep ]]; then
    IFS= read -r < <(lock_session --before-sleep)
else
    lock_session
fi
