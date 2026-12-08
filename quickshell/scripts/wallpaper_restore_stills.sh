#!/bin/bash
# Bring the current wallpaper onto every monitor that does not show it yet, faded in from black.
# Runs at session start (hypr/scripts/start.sh) and when a monitor is plugged in (hypr/modules/autostart.lua).
#
# Why: awww-daemon starts with --no-cache (start.sh, if this awww knows it; otherwise awww has already put back
# its last images and this script only corrects the wrong ones). On its own it would put back the image each monitor showed last,
# at once (a hard jump right after the login) and for an animated wallpaper maybe the wrong one: Quickshell
# puts the still image of a video or scene under it only after a change (WallpaperPickerState: paintStatic,
# underStill), and a restart seconds after choosing a new one came before that. So this script sets what
# belongs there, independent of anything saved:
#   plain image      -> the image itself
#   video, scene     -> its still image from the cache (Quickshell plays the animation above it)
# A monitor that shows nothing yet gets it with a fade; one that shows something else is corrected without
# a fade, once it has shown that at two looks in a row.
# It keeps looking for some seconds, because monitors arrive late (one drops out while it switches mode),
# and stops as soon as another wallpaper is chosen, so a new choice is never overwritten.
#
# Only stills that are already in the cache (wallpaper_still.sh), nothing is rendered here.
#   wallpaper_restore_stills.sh [seconds]     (default 12)
cache="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell"
state="$cache/current-wallpaper"
fade_secs=0.8

# awww not up yet (a monitor reported while the session starts): start.sh runs this once it is
awww query >/dev/null 2>&1 || exit 0
# One at a time: a monitor plugged in during the start waits for the run before (it then finds it)
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/quickshell-wallpaper-restore.lock"
flock 9

chosen=$(cat "$state" 2>/dev/null)
cur=$chosen
# Older setups only have wal's own note of the last image
[ -e "$cur" ] || cur=$(cat "${XDG_CACHE_HOME:-$HOME/.cache}/wal/wal" 2>/dev/null)
[ -e "$cur" ] || exit 0
case "${cur,,}" in
    */project.json) kind=scene-v2 ;;
    *.mp4 | *.webm | *.mkv | *.mov | *.m4v | *.gif) kind=still ;;
    *) kind=image ;;
esac
key=$(printf '%s' "$cur" | sha256sum | cut -d ' ' -f 1)
prefix="$cache/wallpaper-stills/$key.$kind-"

# The cached still with the aspect ratio of <WxH>, the biggest one (as lock_walls.sh picks them)
still_for() {
    local f s r best="" area=0
    for f in "$prefix"*.jpg; do
        [ -s "$f" ] || continue
        s=${f##*-}
        s=${s%.jpg}
        r=$((${s%x*} * ${1#*x} * 100 / (${s#*x} * ${1%x*})))
        [ "$r" -ge 99 ] && [ "$r" -le 101 ] || continue
        [ $((${s%x*} * ${s#*x})) -gt "$area" ] && { best=$f; area=$((${s%x*} * ${s#*x})); }
    done
    [ -n "$best" ] && echo "$best"
}

# Does what awww shows on a monitor already belong to this wallpaper?
shows_it() {
    if [ "$kind" = image ]; then
        [ "$1" = "$cur" ]
    else
        # any still of this wallpaper is fine (Quickshell may have chosen another size of the same ratio)
        case "$1" in "$prefix"*) return 0 ;; esac
        return 1
    fi
}

# Frames of the fade = refresh rate of that monitor (awww's default of 30 looks choppy on fast screens)
fps_of() {
    local hz
    hz=$(hyprctl monitors -j 2>/dev/null | jq -r --arg m "$1" '.[] | select(.name == $m) | .refreshRate | floor' 2>/dev/null)
    [ -n "$hz" ] && [ "$hz" -gt 0 ] 2>/dev/null && echo "$hz" || echo 60
}

# A plain image is scaled down by awww itself (Bilinear: a 7K PNG otherwise took noticeably longer),
# stills already have the monitor's size
filter=()
[ "$kind" = image ] && filter=(--filter Bilinear)
# What was last sent to each monitor and when: awww may report the old state until a fade is done,
# and sending the same image again would start the fade over
declare -A sent sent_at
# The foreign image each monitor showed at the last look. It is only replaced when it is still there at the
# next one: a wallpaper chosen right now is on the monitor a moment before its name is in $state
# (hypr/scripts/apply-wallpaper.sh sets the image first), and replacing it at once would bring back the old
# one. By the next look $state has changed and the check at the top of the loop ends this script.
declare -A foreign

end=$((SECONDS + ${1:-12}))
while [ "$SECONDS" -lt "$end" ]; do
    # Another wallpaper was chosen meanwhile: that one is set by the shell, not touched here
    [ "$(cat "$state" 2>/dev/null)" = "$chosen" ] || exit 0
    while IFS= read -r line; do
        mon=$(sed -n 's/^[: ]*\([^:]*\):.*/\1/p' <<<"$line")
        size=$(sed -n 's/^[: ]*[^:]*: \([0-9]*x[0-9]*\),.*/\1/p' <<<"$line")
        img=$(sed -n 's/.*currently displaying: image: //p' <<<"$line")
        [ -n "$mon" ] && [ -n "$size" ] || continue
        shows_it "$img" && continue
        if [ "$kind" = image ]; then want=$cur; else want=$(still_for "$size"); fi
        [ -n "$want" ] || continue
        [ "${sent[$mon]}" = "$want" ] && [ $((SECONDS - ${sent_at[$mon]:-0})) -lt 3 ] && continue
        if [ -n "$img" ] && [ "${foreign[$mon]}" != "$img" ]; then
            foreign[$mon]=$img
            continue
        fi
        sent[$mon]=$want
        sent_at[$mon]=$SECONDS
        if [ -z "$img" ]; then
            # nothing there yet (black): fade in
            awww img -o "$mon" "$want" "${filter[@]}" --transition-type fade \
                --transition-duration "$fade_secs" --transition-fps "$(fps_of "$mon")" >/dev/null 2>&1
        else
            awww img -o "$mon" "$want" "${filter[@]}" --transition-type none >/dev/null 2>&1
        fi
    done < <(awww query 2>/dev/null)
    sleep 0.15
done
exit 0
