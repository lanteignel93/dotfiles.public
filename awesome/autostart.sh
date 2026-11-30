#!/bin/zsh
# Runs at every awesome (re)start, from the end of rc.lua.

run() {
    if ! pgrep -f "$1" >/dev/null; then
        "$@" &
    fi
}

if [[ $HOST == laurent-x1-carbon ]]; then
    # Flatpak apps open links and file pickers through xdg-desktop-portal,
    # which needs graphical-session.target. GNOME starts it, awesome doesn't:
    # awesome-session.target (dotfiles-private) pulls it up, rc.lua stops it
    # on exit. XDG_CURRENT_DESKTOP=awesome makes the portal read
    # ~/.config/xdg-desktop-portal/awesome-portals.conf (the GTK backend).
    dbus-update-activation-environment --systemd DISPLAY XAUTHORITY XDG_CURRENT_DESKTOP=awesome
    systemctl --user start awesome-session.target
    # Screens: autorandr applies the saved profile that matches what is
    # plugged in (mobile, docked). Its udev hook redoes this on hotplug.
    autorandr --change
    run picom
    # Lid close, suspend, idle and Mod+x all lock through xss-lock.
    run xss-lock --transfer-sleep-lock -- /home/laurent/.config/awesome/lock.sh
    # Tray: Wi-Fi, Bluetooth, the polkit password prompt, USB automount.
    run nm-applet
    run blueman-applet
    run lxpolkit
    run udiskie --tray
else
    # The desktop: the portrait 4K monitor on the right.
    xrandr --output DP-2 --rotate right
    xrandr --output DP-2 --right-of HDMI-1
    run compton
fi
# A one-shot, so no run() guard: pgrep -f "nitrogen" can match any command line
# that mentions it, and then the restore is skipped (11/29: wallpaper gone
# after an awesome restart).
nitrogen --restore >/dev/null 2>&1 &
