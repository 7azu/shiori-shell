#!/bin/sh
# Started by Hyprland (hyprland.lua) in the login session: Quickshell shows the login screen. When it
# ends (a session was chosen, or it crashed) Hyprland has to go too: greetd only starts the session, or
# the login screen again, once everything of this one is gone.
here="$(cd "$(dirname "$0")" && pwd)"
command -v hypridle >/dev/null && hypridle -c "$here/hypridle.conf" >/dev/null 2>&1 &
qs -p "$here/../greeter.qml" >"${SHIORI_GREETER_RUN:-/tmp}/quickshell.log" 2>&1
hyprctl dispatch 'hl.dsp.exit()' >/dev/null 2>&1 || pkill -u "$(id -u)" -x Hyprland
