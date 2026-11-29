#!/bin/bash
# Sets up the login screen of shiori-shell (optional): greetd asks for the password and starts the
# session, this folder is its face. Without it you log in on the console (tty1) as before.
#
#   setup.sh             install greetd, copy the login screen, switch it on (from the next boot)
#   setup.sh --update    only copy the login screen again (after changes to the shell)
#   setup.sh --remove    switch it off and remove it: back to the login on the console
#
# What it writes:
#   /usr/local/share/shiori-greeter/   the login screen (a copy of quickshell/ without the add-ons,
#                                      owned by root: it sees every password typed into it)
#   /var/lib/shiori-greeter/<you>/     your wallpaper, colors and picture for it (sync.sh keeps it current)
#   /var/lib/shiori-greeter/.state/    owned by "greeter": who logged in last
#   /etc/greetd/config.toml            the old one is kept as config.toml.before-shiori
set -u
here="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
src="$(dirname "$here")"
share=/usr/local/share/shiori-greeter
data=/var/lib/shiori-greeter
conf=/etc/greetd/config.toml
marker="# Written by shiori-shell (quickshell/greeter/setup.sh)"

say() { printf '%s\n' "$*"; }
die() { printf 'setup.sh: %s\n' "$*" >&2; exit 1; }
[ "$(id -u)" -ne 0 ] || die "run it as yourself, it asks for sudo where needed"

copy_screen() {
    # The whole shell folder: importing services/ loads every file listed there, and those reach into the
    # other folders. Left out: the private add-ons (a link into ~/.config/shiori-shell), editor files and
    # notes (the copy is readable by everybody on this computer).
    sudo rm -rf "$share.new" || return 1
    sudo mkdir -p "$share.new/quickshell" || return 1
    tar -C "$src" --exclude=./addons --exclude=./.qmlls.ini --exclude=./tools --exclude=./CLAUDE.md \
        --exclude=__pycache__ -chf - . |
        sudo tar -C "$share.new/quickshell" --no-same-owner --no-same-permissions -xf - || return 1
    sudo chown -R root:root "$share.new" && sudo chmod -R u=rwX,go=rX "$share.new" || return 1
    sudo rm -rf "$share.old"
    [ ! -e "$share" ] || sudo mv "$share" "$share.old" || return 1
    sudo mv "$share.new" "$share" && sudo rm -rf "$share.old"
}

case "${1:-}" in
--remove)
    sudo systemctl disable greetd.service 2>/dev/null
    if [ -e "$conf.before-shiori" ]; then
        sudo mv -f "$conf.before-shiori" "$conf"
    fi
    sudo rm -rf "$share" "$data"
    say "Login screen removed. From the next boot you log in on the console again."
    exit 0
    ;;
--update)
    [ -d "$share" ] || die "the login screen is not set up (run setup.sh without arguments)"
    copy_screen || die "could not copy the login screen"
    "$here/sync.sh"
    say "Login screen updated."
    exit 0
    ;;
"") ;;
*) die "unknown argument: $1" ;;
esac

# Another login screen (sddm, gdm ...) stays in charge: two would fight over the same console
current="$(systemctl show -p Id --value display-manager.service 2>/dev/null)"
if systemctl is-enabled --quiet display-manager.service 2>/dev/null && [ "$current" != greetd.service ]; then
    die "another login screen is switched on ($current). Switch it off first: sudo systemctl disable $current"
fi

if ! command -v greetd >/dev/null || ! command -v agreety >/dev/null; then
    command -v pacman >/dev/null || die "install greetd (and its text login agreety) with your package manager, then run this again"
    # agreety = greetd's text login, the fallback if the graphical screen cannot start
    sudo pacman -S --needed --noconfirm greetd greetd-agreety || die "could not install greetd"
fi
getent passwd greeter >/dev/null || die "the user 'greeter' is missing (the greetd package creates it)"

copy_screen || die "could not copy the login screen"

me="$(id -un)"
sudo install -d -m 755 -o root -g root "$data" || die "could not create $data"
sudo install -d -m 755 -o greeter -g greeter "$data/.state"
sudo install -d -m 755 -o "$me" -g "$(id -gn)" "$data/$me"
"$here/sync.sh"

if [ -e "$conf" ] && ! grep -qF "$marker" "$conf" && [ ! -e "$conf.before-shiori" ]; then
    sudo cp -p "$conf" "$conf.before-shiori"
fi
sudo install -d -m 755 /etc/greetd
printf '%s\n' "$marker" \
    "# Back to the login on the console: quickshell/greeter/setup.sh --remove" \
    "[terminal]" \
    "vt = 1" \
    "" \
    "[default_session]" \
    "command = \"$share/quickshell/greeter/session.sh\"" \
    "user = \"greeter\"" | sudo tee "$conf" >/dev/null || die "could not write $conf"

# Only enabled, not started: starting it now would take the console away from the running session
sudo systemctl enable greetd.service || die "could not enable greetd"
say "Login screen set up. It appears from the next boot."
say "If it ever fails to start twice in a row, the text login of greetd appears instead."
