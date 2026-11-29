#!/bin/sh
# Started by greetd as the user "greeter" (/etc/greetd/config.toml, written by setup.sh): the login screen
# of shiori-shell. Hyprland draws it (hyprland.lua) and starts run.sh, which runs Quickshell (../greeter.qml).
#
# The login screen cannot read the home folders. What it shows (wallpaper, colors, picture, UI scale) is
# copied by sync.sh into <data>/<user>/, and from the copy of whoever logged in last this script builds a
# small home folder of links, so the shell finds everything where it always looks.
#
# If the screen did not come up twice within two minutes, greetd's text login takes over once, so a broken
# graphics setup never locks anybody out.
here="$(cd "$(dirname "$0")" && pwd)"
data="${SHIORI_GREETER_DATA:-/var/lib/shiori-greeter}"
state="$data/.state"
run="${XDG_RUNTIME_DIR:-/tmp}/shiori-greeter"
mkdir -p "$run" || exit 1

now=$(date +%s)
fails=0
[ -r "$state/fails" ] && fails=$(awk -v since=$((now - 120)) '$1 > since' "$state/fails" | wc -l)
if [ "$fails" -ge 2 ] && command -v agreety >/dev/null; then
    : >"$state/fails"
    [ -t 1 ] && printf '\033[?25h'
    # after the text login: a login shell, as on a console without greetd
    exec agreety --cmd "/bin/sh -c 'exec \"\${SHELL:-/bin/sh}\" -l'"
fi

# Look: the account that logged in last, otherwise the first one that has a copy
user=""
[ -r "$state/last" ] && user=$(sed -n 1p "$state/last")
case "$user" in "" | */* | .*) user="" ;; esac
if [ -z "$user" ] || [ ! -d "$data/$user" ]; then
    # shellcheck disable=SC2012  # account names, and .state stays out
    user=$(ls "$data" 2>/dev/null | head -n 1)
fi
look="$data/$user"

home="$run/home"
rm -rf "$home"
mkdir -p "$home/.cache" "$home/.config/shiori-shell" "$home/.config/quickshell-local"
if [ -n "$user" ] && [ -d "$look" ]; then
    ln -s "$look/wal" "$home/.cache/wal"
    ln -s "$look/settings.json" "$home/.config/shiori-shell/settings.json"
    ln -s "$look/screens.json" "$home/.config/quickshell-local/screens.json"
fi

export HOME="$home"
export SHIORI_GREETER_DIR="$here" SHIORI_GREETER_DATA="$data" SHIORI_GREETER_STATE="$state"
export SHIORI_GREETER_LOOK="$look" SHIORI_GREETER_RUN="$run"
unset XDG_CONFIG_HOME XDG_CACHE_HOME XDG_STATE_HOME XDG_DATA_HOME
cd "$home" || exit 1

# The console under the login screen shows for a moment whenever a Hyprland starts or ends: keep it
# empty and without the blinking cursor
[ -t 1 ] && printf '\033[2J\033[H\033[?25l'

rm -f "$run/ok"
start-hyprland -- --config "$here/hyprland.lua" >"$run/hyprland.log" 2>&1
# ../greeter.qml touches this once the screen is up
[ -e "$run/ok" ] || date +%s >>"$state/fails"
exit 0
