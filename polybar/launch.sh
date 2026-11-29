#!/usr/bin/env bash

polybar-msg cmd quit
# killall polybar

while pgrep -u $UID -x polybar >/dev/null; do sleep 1; done

if [[ $(hostname) == laurent-x1-carbon ]]; then
    # A bar on every connected screen, so docking and undocking just work.
    for m in $(polybar --list-monitors | cut -d: -f1); do
        MONITOR=$m polybar laptop &
    done
else
    polybar main
    polybar secondary
fi
