#!/usr/bin/env bash

if [[ $(hostname) == laurent-x1-carbon ]]; then
    # One run at a time. awesome's startup, autorandr's postswitch hook and a
    # manual run can overlap, and each overlapping run started its own set of
    # bars (three stacked bars on 11/29). The bars get fd 9 closed so they
    # don't hold the lock.
    exec 9>"${XDG_RUNTIME_DIR:-/tmp}/polybar-launch.lock"
    flock 9
    polybar-msg cmd quit >/dev/null 2>&1
    for _ in $(seq 1 30); do pgrep -u "$UID" -x polybar >/dev/null || break; sleep 0.2; done
    # Any bar that ignored the IPC quit; wait for it, or the new bar can't take the tray.
    if pkill -u "$UID" -x polybar; then
        for _ in $(seq 1 10); do pgrep -u "$UID" -x polybar >/dev/null || break; sleep 0.2; done
    fi
    # A bar on every connected screen, so docking and undocking just work.
    for m in $(polybar --list-monitors | cut -d: -f1); do
        MONITOR=$m polybar laptop 9>&- &
    done
    exit 0
fi

polybar-msg cmd quit
# killall polybar

while pgrep -u $UID -x polybar >/dev/null; do sleep 1; done

polybar main
polybar secondary
