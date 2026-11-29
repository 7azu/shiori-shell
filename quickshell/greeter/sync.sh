#!/bin/bash
# Copies what the login screen shows of you into /var/lib/shiori-greeter/<you>/: the still image of the
# wallpaper, its colors, your picture, the UI scale, keyboard layout and monitor layout. The login screen
# runs as its own user and cannot read your home folder (session.sh, hyprland.lua and greeter.qml read
# the copy). Everybody on this computer can read the copy, like the login screen itself shows it.
#
# Does nothing without that folder (setup.sh creates it), so it is safe to call from anywhere:
# hypr/scripts/apply-wallpaper.sh calls it after every wallpaper change.
dest="${SHIORI_GREETER_DATA:-/var/lib/shiori-greeter}/$(id -un)"
[ -d "$dest" ] && [ -w "$dest" ] || exit 0
config="${XDG_CONFIG_HOME:-$HOME/.config}"
umask 022

# Atomic, so the login screen never reads half a file
put() { # put <source> <name in dest>
    if [ -r "$1" ]; then
        cp -f -- "$1" "$dest/$2.tmp" && chmod 644 "$dest/$2.tmp" && mv -f -- "$dest/$2.tmp" "$dest/$2"
    else
        rm -f -- "$dest/$2"
    fi
}

mkdir -p "$dest/wal"
put "$HOME/.cache/wal/colors.json" wal/colors.json
put "$HOME/.face" face
put "$config/shiori-shell/settings.json" settings.json
put "$config/quickshell-local/screens.json" screens.json

# ~/.cache/wal/wal names the still image the colors were taken from; the copy names the copied image.
# Right after install.sh there is none yet (the first start of the session makes the colors): then the
# default wallpaper, so the very first login screen is not an empty one.
wall="$(cat "$HOME/.cache/wal/wal" 2>/dev/null)"
if [ -z "$wall" ] || [ ! -r "$wall" ]; then
    wall="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Wallpaper/shiori-default.jpg"
fi
if [ -n "$wall" ] && [ -r "$wall" ]; then
    put "$wall" wallpaper
    printf '%s' "$dest/wallpaper" >"$dest/wal/wal.tmp" && mv -f "$dest/wal/wal.tmp" "$dest/wal/wal"
fi

# Keyboard and monitors as Hyprland has them right now (only inside a session)
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null && command -v jq >/dev/null; then
    # hyprctl prints an empty option as "[[EMPTY]]"
    opt() { hyprctl getoption "input:$1" -j 2>/dev/null | jq -r '.str // "" | if . == "[[EMPTY]]" then "" else . end'; }
    layout="$(opt kb_layout)"
    if [ -n "$layout" ]; then
        printf 'layout=%s\nvariant=%s\noptions=%s\n' "$layout" "$(opt kb_variant)" "$(opt kb_options)" \
            >"$dest/keyboard.tmp" && mv -f "$dest/keyboard.tmp" "$dest/keyboard"
    fi
    # Monitors that are missing right now keep their line: one that is switched off, or that dropped out
    # for a moment while the session started, would otherwise lose its place on the login screen
    hyprctl monitors -j 2>/dev/null | jq -r '.[] | select(.disabled | not)
        | "\(.name)|\(.width)x\(.height)@\(.refreshRate)|\(.x)x\(.y)|\(.scale)|\(.transform)"' \
        >"$dest/monitors.tmp"
    if [ -s "$dest/monitors.tmp" ]; then
        [ -r "$dest/monitors" ] && awk -F'|' 'NR == FNR { seen[$1] = 1; next } !($1 in seen)' \
            "$dest/monitors.tmp" "$dest/monitors" >"$dest/monitors.old.tmp"
        cat "$dest/monitors.old.tmp" >>"$dest/monitors.tmp" 2>/dev/null
        mv -f "$dest/monitors.tmp" "$dest/monitors"
    fi
    rm -f "$dest/monitors.tmp" "$dest/monitors.old.tmp"
fi
exit 0
