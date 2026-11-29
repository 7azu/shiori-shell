#!/bin/bash
# Session start (hypr/scripts/start.sh): make every monitor show the still image of the current
# ANIMATED wallpaper (video, scene) under it.
#
# Why: awww brings back the image each monitor showed last. For an animated wallpaper that is its still
# image, which Quickshell puts there after a change (WallpaperPickerState: paintStatic for the monitors
# without animation, underStill for the bar monitor). But a restart within seconds of choosing a new one
# came before that, and the login showed the wallpaper from before for a moment. This does not depend on
# what was saved: for some seconds after the start (a monitor can arrive late) it compares what awww
# shows with what belongs there and corrects it.
#
# Only stills that are already in the cache (wallpaper_still.sh), nothing is rendered here. A plain image
# as wallpaper needs none of this: awww saved exactly that image.
#   wallpaper_restore_stills.sh [seconds]     (default 12)
cache="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell"
cur=$(cat "$cache/current-wallpaper" 2>/dev/null)
case "${cur,,}" in
    */project.json) kind=scene-v2 ;;
    *.mp4 | *.webm | *.mkv | *.mov | *.m4v | *.gif) kind=still ;;
    *) exit 0 ;;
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

end=$((SECONDS + ${1:-12}))
while [ "$SECONDS" -lt "$end" ]; do
    while IFS= read -r line; do
        mon=$(sed -n 's/^[: ]*\([^:]*\):.*/\1/p' <<<"$line")
        size=$(sed -n 's/^[: ]*[^:]*: \([0-9]*x[0-9]*\),.*/\1/p' <<<"$line")
        img=$(sed -n 's/.*currently displaying: image: //p' <<<"$line")
        [ -n "$mon" ] && [ -n "$size" ] || continue
        # any still of this wallpaper is fine (Quickshell may have chosen another size of the same ratio)
        case "$img" in "$prefix"*) continue ;; esac
        want=$(still_for "$size")
        [ -n "$want" ] && awww img -o "$mon" "$want" --transition-type none >/dev/null 2>&1
    done < <(awww query 2>/dev/null)
    sleep 0.15
done
exit 0
