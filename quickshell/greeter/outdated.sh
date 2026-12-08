#!/bin/bash
# Is the login screen's copy of the shell older than this shell? The login screen cannot read home
# folders, so it runs from its own copy (greeter/setup.sh). Any change to the shell, also one that
# came with a sync, leaves that copy behind until "setup.sh --update".
#
#   outdated.sh            exit 0 = copy is outdated, 1 = up to date, 2 = no login screen set up
#   outdated.sh --notify   the same, and says so in a notification (hypr/scripts/start.sh, once per
#                          session); waits for the notification server of the starting shell
#
# Compared like the copy is made (setup.sh): the whole folder without addons/, tools/, CLAUDE.md,
# .qmlls.ini and __pycache__.
here=$(dirname -- "$(realpath -- "$0")")
shell=$(dirname -- "$here")
copy="${SHIORI_GREETER_SHARE:-/usr/local/share/shiori-greeter}/quickshell"

[ -d "$copy" ] || exit 2
if nice -n 10 diff -rq -x addons -x tools -x CLAUDE.md -x .qmlls.ini -x __pycache__ \
    "$shell" "$copy" >/dev/null 2>&1; then
    exit 1
fi

if [ "${1:-}" = --notify ]; then
    # At login the shell (our notification server) is still starting: wait for it, a notification
    # sent before would land nowhere or in a stray daemon
    timeout 60 gdbus wait --session org.freedesktop.Notifications >/dev/null 2>&1 || exit 0
    notify-send -a "Login screen" -i system-software-update "Login screen is out of date" \
        "Its copy of the shell is older than yours. Update it with: ${here/#$HOME/\~}/setup.sh --update"
fi
exit 0
