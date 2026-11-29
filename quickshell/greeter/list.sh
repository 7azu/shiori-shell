#!/bin/sh
# Accounts and sessions for the login screen (services/GreeterState.qml), tab-separated:
#   user     <name>  <login shell>
#   session  <id>    <name>  <command>  <desktop names, ";"-separated>
#   last     <user>  <session id>      (who logged in last, from <state dir>/last)
#   list.sh [state dir]
state="$1"

# Accounts of people: the UID range of login.defs and a real login shell
min=$(awk '$1 == "UID_MIN" { print $2 }' /etc/login.defs 2>/dev/null)
max=$(awk '$1 == "UID_MAX" { print $2 }' /etc/login.defs 2>/dev/null)
getent passwd | awk -F: -v min="${min:-1000}" -v max="${max:-60000}" '
    $3 >= min && $3 <= max && $7 !~ /(nologin|false)$/ { printf "user\t%s\t%s\n", $1, $7 }'

for f in /usr/local/share/wayland-sessions/*.desktop /usr/share/wayland-sessions/*.desktop; do
    [ -r "$f" ] || continue
    awk -F= -v id="$(basename "$f" .desktop)" '
        /^\[/ { main = ($0 == "[Desktop Entry]") }
        !main { next }
        {
            key = $1
            val = substr($0, length(key) + 2)
        }
        key == "Name" { name = val }
        key == "Exec" { cmd = val }
        key == "TryExec" { try = val }
        key == "DesktopNames" { desktops = val }
        (key == "Hidden" || key == "NoDisplay") && val == "true" { hidden = 1 }
        END {
            if (hidden || cmd == "")
                exit
            # TryExec names a program the session needs (e.g. uwsm): leave the entry out without it
            if (try != "" && system("command -v \"" try "\" >/dev/null 2>&1") != 0)
                exit
            printf "session\t%s\t%s\t%s\t%s\n", id, (name != "" ? name : id), cmd, desktops
        }' "$f"
done

if [ -n "$state" ] && [ -r "$state/last" ]; then
    printf 'last\t%s\t%s\n' "$(sed -n 1p "$state/last")" "$(sed -n 2p "$state/last")"
fi
