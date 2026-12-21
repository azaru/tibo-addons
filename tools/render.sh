#!/bin/bash
# Draws every window of every Tibo addon offline, one SVG per window, tab or page, and an index.html that shows them
# all under headings (addon, window, tab), to review the designs away from the game (on a phone too) and to point at
# what may be wrong: text wider or taller than its box or running past its frame's edge, texts and controls on top of
# each other, a frame out of its window, a window off the screen. Each addon's tools/render.lua builds its windows
# with fixed data against the game mock, as its smoke test does, and TiboRoleBind/tools/draw.lua lays them out and
# draws them: layout and colours, not the game's look (text widths are estimates, the font is not the game's, a
# texture set by file path is a stand-in: for the classic theme's art an approximation of the game's file, for any
# other a grey box). Windows are drawn at scale 1 on a 1920 by 1080 screen; TiboCraftProfit's
# window with its settings also on a 1366 by 768 one, at the scale the kit fits them to.
#
# Usage, from anywhere:
#   tools/render.sh <outDir> [locale] [theme]
#     locale  enUS (default) or esES: what GetLocale answers
#     theme   dark (default) or classic: TiboKit.SetTheme(theme) before any window is made; without it, dark
#
# Writes <outDir>/index.html and <outDir>/<addon>/*.svg (those folders and index.html are replaced, nothing else in
# <outDir> is touched), and prints the problems found and a summary. Same input, same files. Exits non-zero when an
# addon's drawing failed (the others are still drawn). Needs bash and luajit. TiboHekiliPacks needs the game's AddOns
# folder with Hekili in it: $WOW_ADDONS, else /Applications/World of Warcraft/_forever_/Interface/AddOns (read only);
# without it its window is left out, and the index says so.

ADDON_FOLDERS="TiboKit TiboCraftProfit TiboGearRoute TiboHekiliPacks TiboQoL TiboRoleBind !TiboTips"
HEKILI_FILES="Hekili/Libs/LibStub/LibStub.lua Hekili/Libs/LibDeflate/LibDeflate.lua
Hekili/Libs/AceSerializer-3.0/AceSerializer-3.0.lua Hekili_Rogue/Rogue.lua"

usage() {
    echo "usage: tools/render.sh <outDir> [enUS|esES] [dark|classic]" >&2
    exit 2
}
[ $# -ge 1 ] && [ $# -le 3 ] || usage
LOCALE=${2:-enUS}
THEME=${3:-dark}
case $LOCALE in enUS | esES) ;; *) usage ;; esac
case $THEME in dark | classic) ;; *) usage ;; esac
if ! command -v luajit > /dev/null 2>&1; then
    echo "render.sh: luajit not found" >&2
    exit 2
fi

ROOT=$(cd "$(dirname "$0")/.." && pwd) || exit 2
mkdir -p "$1" || exit 2
OUT=$(cd "$1" && pwd) || exit 2
ADDONS=${WOW_ADDONS:-"/Applications/World of Warcraft/_forever_/Interface/AddOns"}
ADDONS=${ADDONS%/}

for folder in $ADDON_FOLDERS; do
    rm -rf "${OUT:?}/$folder"
done
rm -f "$OUT/index.html"

failed=0
# draw <folder> <args...>: runs the folder's tools/render.lua from it; on a failure, says so in its part of the index.
draw() {
    local folder=$1 log status
    shift
    log=$(cd "$ROOT/$folder" && luajit tools/render.lua "$@" 2>&1)
    status=$?
    [ -n "$log" ] && printf '%s\n' "$log"
    if [ $status -ne 0 ]; then
        failed=$((failed + 1))
        echo "render.sh: $folder's tools/render.lua failed (exit $status)" >&2
        mkdir -p "$OUT/$folder"
        {
            echo '<p class="note">Drawing failed; the last lines it printed:</p><pre>'
            printf '%s\n' "$log" | tail -n 15 | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'
            echo '</pre>'
        } >> "$OUT/$folder/index.failed.part.html"
    fi
}

draw TiboKit "$OUT" "$LOCALE" "$THEME"
draw TiboCraftProfit "$OUT" "$LOCALE" "$THEME"
draw TiboCraftProfit "$OUT" "$LOCALE" "$THEME" small
draw TiboGearRoute "$OUT" "$LOCALE" "$THEME"
lack=
for file in $HEKILI_FILES; do
    if [ -z "$lack" ] && [ ! -f "$ADDONS/$file" ]; then
        lack="$ADDONS/$file"
    fi
done
if [ -n "$lack" ]; then
    mkdir -p "$OUT/TiboHekiliPacks"
    echo "<p class=\"note\">Not drawn: it needs Hekili's files from the game, and there is no $lack.</p>" \
        | sed 's/&/\&amp;/g' > "$OUT/TiboHekiliPacks/index.part.html"
    echo "TiboHekiliPacks: not drawn, no $lack"
else
    draw TiboHekiliPacks "$OUT" "$ADDONS" "$LOCALE" "$THEME"
fi
draw TiboQoL "$OUT" "$LOCALE" "$THEME"
draw TiboRoleBind "$OUT" "$LOCALE" "$THEME"
draw '!TiboTips' "$OUT" "$LOCALE" "$THEME"

# The index: a heading per addon over the parts its runs wrote, which are then removed.
pictures=0 problems=0
{
    cat <<EOF
<!DOCTYPE html>
<html lang="${LOCALE%??}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Tibo windows: $LOCALE, $THEME</title>
<style>
body { margin: 0 auto; max-width: 1400px; padding: 12px; background: #15171c; color: #e6e7ed;
  font: 15px/1.45 -apple-system, "Segoe UI", Helvetica, Arial, sans-serif; }
h1 { font-size: 1.4em; margin: 0.3em 0; } h2 { color: #f6c657; margin-top: 1.6em; border-bottom: 1px solid #333; }
h3 { margin: 1.2em 0 0.3em; } h4 { margin: 0.8em 0 0.3em; font-weight: 600; } small { color: #8f93a3; font-weight: 400; }
a { color: #8fb8f0; } nav a { margin-right: 0.8em; white-space: nowrap; }
.shot { position: relative; display: inline-block; max-width: 100%; line-height: 0; }
.shot img { max-width: 100%; height: auto; border: 1px solid #2a2d36; }
.mark { display: none; position: absolute; box-sizing: border-box; border: 2px solid #ff3b3b; color: #fff;
  background: rgba(255, 59, 59, 0.15); font: 700 11px/1 sans-serif; padding: 1px; }
#marks:checked ~ section .mark { display: block; }
.problems { color: #f0b0a8; margin: 0.4em 0 1em; padding-left: 1.6em; } .clean { color: #6fc48f; }
.note { color: #f6c657; } pre { white-space: pre-wrap; color: #f0b0a8; }
label { display: inline-block; margin: 0.4em 0; }
</style>
</head>
<body>
<h1>Tibo windows <small>$LOCALE, $THEME theme</small></h1>
<p>Drawn offline from the addons' code with fixed data: layout and colours, not the game's look. Text widths are
estimates and the font is not the game's; a texture set by file path is a stand-in (its path shows when you point
at it in the SVG): for the classic theme's art an approximation of what the game's file looks like, for any other
a grey box; icons are coloured squares, and the game's lights under the mouse are not drawn. Tap a picture to open
it full size. The problems under each
picture are pointers for a human to look at, not certainties.</p>
EOF
    echo '<nav>'
    for folder in $ADDON_FOLDERS; do
        echo "<a href=\"#$folder\">$folder</a>"
    done
    echo '</nav>'
    echo '<input type="checkbox" id="marks"><label for="marks">Mark the problems on the pictures</label>'
    for folder in $ADDON_FOLDERS; do
        echo "<section id=\"$folder\">"
        echo "<h2>$folder</h2>"
        for part in "$OUT/$folder"/index.part.html "$OUT/$folder"/index.*.part.html; do
            [ -f "$part" ] && cat "$part"
        done
        echo '</section>'
    done
    echo '</body>'
    echo '</html>'
} > "$OUT/index.html"
for folder in $ADDON_FOLDERS; do
    for part in "$OUT/$folder"/index.part.html "$OUT/$folder"/index.*.part.html; do
        if [ -f "$part" ]; then
            pictures=$((pictures + $(grep -c '<div class="shot">' "$part")))
            problems=$((problems + $(grep -c '^<li>' "$part")))
            rm -f "$part"
        fi
    done
done

echo
echo "$pictures pictures, $problems problems, $failed failed: $OUT/index.html"
[ "$failed" -eq 0 ]
