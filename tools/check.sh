#!/bin/bash
# Runs every offline check of docs/checking.md, each from the folder it needs, and says what passed:
# a syntax pass over each addon's Lua, the files each .toc lists (tools/package.sh --check), each addon's Spanish
# against the texts its code reads (tools/locale_check.lua), the tests and the smoke runs (some of them again in
# Spanish, or with every window in TiboKit's classic theme through TiboKit/tools/themed.lua), the golden runs (exit
# status and output both), the reports (by exit status only), the mock's widget methods against what /tibo check
# recorded in game, and wow-fight-review's check.js.
#
# Usage, from anywhere:
#   tools/check.sh                        every folder
#   tools/check.sh TiboKit TiboGearRoute  only those folders' checks (TiboHub's own are its syntax, package and
#                                         locale; its surfaces are run by TiboGearRoute's and TiboCraftProfit's,
#                                         and Rotation, Skins and Glow by TiboRoleBind's test.lua)
#   tools/check.sh '!TiboTips'            quoted: an interactive shell reads an unquoted ! as history
#
# One line per check: ok, FAIL (with the command, its folder and the end of its output) or skip (with the reason:
# what this machine lacks, or why the check does not apply to the folder; a check that exits 77 is a skip, its last
# line the reason). Exits 0 when nothing failed; skips do not fail a run. After the summary: the widget methods the
# game mock answers without evidence that this client has them (TiboRoleBind/tools/preview.lua), each with the checks
# that read them, to confirm in game; they do not change the exit status.
#
# Needs bash and luajit. The Hekili checks need the game's AddOns folder with Hekili in it: $WOW_ADDONS, else
# /Applications/World of Warcraft/_forever_/Interface/AddOns. check.js needs node and the combat logs it reads, in
# the Logs folder of the same game (two folders above the AddOns folder). TiboKit's methods_check needs what
# /tibo check recorded: the newest WTF/Account/*/SavedVariables/TiboKit.lua of the same game that holds it. Its own
# output goes to a folder under the repository's tmp/, removed at the end.

FOLDERS="TiboKit TiboHub TiboCraftProfit TiboGearRoute TiboRoleBind TiboHekiliPacks TiboQoL !TiboTips wow-fight-review"
ADDON_FOLDERS="TiboKit TiboHub TiboCraftProfit TiboGearRoute TiboRoleBind TiboHekiliPacks TiboQoL !TiboTips"
HEKILI_CLASSES="Warrior Paladin Hunter Rogue Priest Shaman Mage Warlock Druid"
HEKILI_LIBS="Hekili/Libs/LibStub/LibStub.lua Hekili/Libs/LibDeflate/LibDeflate.lua
Hekili/Libs/AceSerializer-3.0/AceSerializer-3.0.lua"
CHECK_LOGS="WoWCombatLog-120426_074247.txt WoWCombatLog-120426_104735.txt WoWCombatLog-120326_233105.txt"

ROOT=$(cd "$(dirname "$0")/.." && pwd) || exit 2
ADDONS=${WOW_ADDONS:-"/Applications/World of Warcraft/_forever_/Interface/AddOns"}
ADDONS=${ADDONS%/}
LOGS="$(dirname "$(dirname "$ADDONS")")/Logs"
WTF="$(dirname "$(dirname "$ADDONS")")/WTF"

# The folders asked for.
if [ $# -eq 0 ]; then
    selected=$FOLDERS
else
    selected=
    for arg in "$@"; do
        arg=${arg%/}
        case " $FOLDERS " in
        *" $arg "*) selected="$selected $arg" ;;
        *)
            echo "check.sh: unknown folder '$arg'; valid: $FOLDERS" >&2
            exit 2
            ;;
        esac
    done
fi
wanted() { case " $selected " in *" $1 "*) return 0 ;; esac; return 1; }

if ! command -v luajit > /dev/null 2>&1; then
    echo "check.sh: luajit not found" >&2
    exit 2
fi

mkdir -p "$ROOT/tmp" || exit 2
TMP=$(mktemp -d "$ROOT/tmp/check.XXXXXX") || exit 2
trap 'rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM

passed=0 failed=0 skipped=0 skips= n=0 checks=()

line() { printf '%-5s %-17s %s\n' "$1" "$2" "$3"; }

# skip <folder> <name> <reason>
skip() {
    line skip "$1" "$2  ($3)"
    skipped=$((skipped + 1))
    skips="$skips
      $1 $2: $3"
}

# check <folder> <name> <command as shown> <command...>: runs the command from the folder, all its output to a file;
# its exit status decides. The game mock writes the unverified widget methods the run read to $TMP/<n>.methods.
check() {
    local dir=$1 name=$2 shown=$3 log status
    shift 3
    n=$((n + 1))
    log="$TMP/$n.log"
    checks[n]="$dir $name"
    (cd "$ROOT/$dir" && TIBO_UNVERIFIED_METHODS="$TMP/$n.methods" "$@") > "$log" 2>&1
    status=$?
    if [ $status -eq 0 ]; then
        line ok "$dir" "$name"
        passed=$((passed + 1))
    elif [ $status -eq 77 ]; then
        skip "$dir" "$name" "$(tail -n 1 "$log")"
    else
        line FAIL "$dir" "$name"
        echo "      in $dir: $shown"
        tail -n 15 "$log" | sed 's/^/      | /'
        failed=$((failed + 1))
    fi
}

# missing <base> <path...>: prints the first path not found under base.
missing() {
    local base=$1 path
    shift
    for path in "$@"; do
        if [ ! -f "$base/$path" ]; then
            echo "$base/$path"
            return 0
        fi
    done
    return 1
}

# kit_dump: prints the newest TiboKit saved variables under $WTF/Account/ that hold a /tibo check; else prints why
# there is none and fails.
kit_dump() {
    local file newest= any=
    for file in "$WTF"/Account/*/SavedVariables/TiboKit.lua; do
        [ -f "$file" ] || continue
        any=1
        if grep -q '^\["check"\] = {' "$file" && { [ -z "$newest" ] || [ "$file" -nt "$newest" ]; }; then
            newest=$file
        fi
    done
    if [ -n "$newest" ]; then
        echo "$newest"
        return 0
    elif [ -n "$any" ]; then
        echo "no /tibo check in TiboKit's saved variables: run /tibo check in game, then /reload"
    else
        echo "no WTF/Account/*/SavedVariables/TiboKit.lua: run /tibo check in game, then /reload"
    fi
    return 1
}

# The commands that are more than one tool run.

# syntax <folder>: luajit -bl on every .lua of the folder but under tmp/ or dist/; names the files that fail.
syntax() {
    local file bad= count=0
    while IFS= read -r file; do
        count=$((count + 1))
        if ! luajit -bl "$file" > /dev/null; then
            bad="$bad ${file#./}"
        fi
    done <<EOF
$(find . \( -name tmp -o -name dist \) -prune -o -type f -name '*.lua' -print | sort)
EOF
    if [ -n "$bad" ]; then
        echo "files that fail:$bad"
        return 1
    fi
    [ "$count" -gt 0 ]
}

# golden: passes only when tools/golden.lua exits 0 and prints exactly tools/golden.expected.
golden() {
    local out="$TMP/golden.$n.out" status
    luajit tools/golden.lua > "$out"
    status=$?
    if [ $status -ne 0 ]; then
        echo "tools/golden.lua exited with status $status"
        return 1
    fi
    diff -u tools/golden.expected "$out"
}

# hekili_keys: once per class, since the tool run without one always exits 0.
hekili_keys() {
    local class status=0
    for class in WARRIOR PALADIN HUNTER ROGUE PRIEST SHAMAN MAGE WARLOCK DRUID; do
        if ! luajit tools/hekili_keys.lua "$ADDONS" "$class"; then
            echo "hekili_keys.lua failed for $class"
            status=1
        fi
    done
    return $status
}

# The Hekili files each tool opens: the libraries and some class modules.
hekili_missing() {
    local files=$HEKILI_LIBS class
    for class in "$@"; do files="$files Hekili_$class/$class.lua"; done
    # shellcheck disable=SC2086 # (word splitting wanted; no path has a space)
    missing "$ADDONS" $files
}

# locale_check <folder>: tools/locale_check.lua, which runs from the repository root.
locale_check() {
    cd "$ROOT" && luajit tools/locale_check.lua "$1"
}

SECONDS=0

if wanted TiboKit; then
    check TiboKit syntax "luajit -bl on every .lua" syntax
    check TiboKit commands_test "luajit tools/commands_test.lua" luajit tools/commands_test.lua
    check TiboKit shell_test "luajit tools/shell_test.lua" luajit tools/shell_test.lua
    check TiboKit check_test "luajit tools/check_test.lua" luajit tools/check_test.lua
    check TiboKit theme_test "luajit tools/theme_test.lua" luajit tools/theme_test.lua
    if dump=$(kit_dump); then
        account=${dump%/SavedVariables/TiboKit.lua}
        check TiboKit "methods_check (${account##*/})" "luajit tools/methods_check.lua \"$dump\"" \
            luajit tools/methods_check.lua "$dump"
    else
        skip TiboKit methods_check "$dump"
    fi
fi

if wanted TiboHub; then
    check TiboHub syntax "luajit -bl on every .lua" syntax
fi

if wanted TiboCraftProfit; then
    check TiboCraftProfit syntax "luajit -bl on every .lua" syntax
    check TiboCraftProfit golden "luajit tools/golden.lua, its output compared with tools/golden.expected" golden
    check TiboCraftProfit lab_test "luajit tools/lab/test.lua" luajit tools/lab/test.lua
    check TiboCraftProfit ui_smoke "luajit tools/ui_smoke.lua" luajit tools/ui_smoke.lua
    check TiboCraftProfit "ui_smoke esES" "luajit tools/ui_smoke.lua esES" luajit tools/ui_smoke.lua esES
    check TiboCraftProfit "ui_smoke classic" "luajit ../TiboKit/tools/themed.lua classic tools/ui_smoke.lua" \
        luajit ../TiboKit/tools/themed.lua classic tools/ui_smoke.lua
    # Run apart: the bare run the one above starts is a new process, which themed.lua does not reach.
    check TiboCraftProfit "ui_smoke bare classic" \
        "luajit ../TiboKit/tools/themed.lua classic tools/ui_smoke.lua bare" \
        luajit ../TiboKit/tools/themed.lua classic tools/ui_smoke.lua bare
fi

if wanted TiboGearRoute; then
    check TiboGearRoute syntax "luajit -bl on every .lua" syntax
    check TiboGearRoute golden "luajit tools/golden.lua, its output compared with tools/golden.expected" golden
    check TiboGearRoute adapters "luajit tools/adapters.lua" luajit tools/adapters.lua
    check TiboGearRoute ui_smoke "luajit tools/ui_smoke.lua" luajit tools/ui_smoke.lua
    check TiboGearRoute "ui_smoke few" "luajit tools/ui_smoke.lua few" luajit tools/ui_smoke.lua few
    check TiboGearRoute "ui_smoke esES" "luajit tools/ui_smoke.lua esES" luajit tools/ui_smoke.lua esES
    check TiboGearRoute "ui_smoke few esES" "luajit tools/ui_smoke.lua few esES" luajit tools/ui_smoke.lua few esES
    check TiboGearRoute "ui_smoke classic" "luajit ../TiboKit/tools/themed.lua classic tools/ui_smoke.lua" \
        luajit ../TiboKit/tools/themed.lua classic tools/ui_smoke.lua
fi

if wanted TiboRoleBind; then
    check TiboRoleBind syntax "luajit -bl on every .lua" syntax
    check TiboRoleBind test "luajit tools/test.lua" luajit tools/test.lua
    # One run: themed.lua does not reach the new processes test.lua starts for each class and language.
    check TiboRoleBind "test classic (ROGUE enUS)" \
        "luajit ../TiboKit/tools/themed.lua classic tools/test.lua ROGUE enUS" \
        luajit ../TiboKit/tools/themed.lua classic tools/test.lua ROGUE enUS
    if lack=$(hekili_missing $HEKILI_CLASSES); then
        skip TiboRoleBind "hekili_keys (report)" "no $lack"
    else
        check TiboRoleBind "hekili_keys (report)" "luajit tools/hekili_keys.lua \"$ADDONS\" <CLASS>, each class" \
            hekili_keys
    fi
    mkdir -p "$TMP/preview"
    check TiboRoleBind "preview (report)" "luajit tools/preview.lua \"$TMP/preview\"" \
        luajit tools/preview.lua "$TMP/preview"
fi

if wanted TiboHekiliPacks; then
    check TiboHekiliPacks syntax "luajit -bl on every .lua" syntax
    if lack=$(hekili_missing Rogue Paladin Warrior); then
        skip TiboHekiliPacks test "no $lack"
    else
        check TiboHekiliPacks test "luajit tools/test.lua \"$ADDONS\"" luajit tools/test.lua "$ADDONS"
    fi
    if lack=$(hekili_missing Rogue); then
        skip TiboHekiliPacks ui_smoke "no $lack"
        skip TiboHekiliPacks "ui_smoke classic" "no $lack"
        skip TiboHekiliPacks "ui_smoke esES" "no $lack"
    else
        check TiboHekiliPacks ui_smoke "luajit tools/ui_smoke.lua \"$ADDONS\"" luajit tools/ui_smoke.lua "$ADDONS"
        check TiboHekiliPacks "ui_smoke classic" \
            "luajit ../TiboKit/tools/themed.lua classic tools/ui_smoke.lua \"$ADDONS\"" \
            luajit ../TiboKit/tools/themed.lua classic tools/ui_smoke.lua "$ADDONS"
        check TiboHekiliPacks "ui_smoke esES" "luajit tools/ui_smoke.lua \"$ADDONS\" esES" \
            luajit tools/ui_smoke.lua "$ADDONS" esES
    fi
    check TiboHekiliPacks "pvp_sim 60 stealth (report)" "luajit tools/pvp_sim.lua 60 stealth" \
        luajit tools/pvp_sim.lua 60 stealth
fi

if wanted TiboQoL; then
    check TiboQoL syntax "luajit -bl on every .lua" syntax
    check TiboQoL test "luajit tools/test.lua" luajit tools/test.lua
    check TiboQoL "test esES" "luajit tools/test.lua esES" luajit tools/test.lua esES
    check TiboQoL "test classic" "luajit ../TiboKit/tools/themed.lua classic tools/test.lua" \
        luajit ../TiboKit/tools/themed.lua classic tools/test.lua
    check TiboQoL rested_test "luajit tools/rested_test.lua" luajit tools/rested_test.lua
fi

if wanted '!TiboTips'; then
    check '!TiboTips' syntax "luajit -bl on every .lua" syntax
    check '!TiboTips' test "luajit tools/test.lua" luajit tools/test.lua
fi

for folder in $ADDON_FOLDERS; do
    if wanted "$folder"; then
        check "$folder" package "tools/package.sh --check $folder (from the repository root)" \
            "$ROOT/tools/package.sh" --check "$folder"
        check "$folder" locale "luajit tools/locale_check.lua $folder (from the repository root)" \
            locale_check "$folder"
    fi
done

if wanted wow-fight-review; then
    if ! command -v node > /dev/null 2>&1; then
        skip wow-fight-review check.js "no node"
    elif lack=$(missing "$LOGS" $CHECK_LOGS); then
        skip wow-fight-review check.js "no $lack"
    else
        check wow-fight-review check.js "node check.js \"$LOGS\"" node check.js "$LOGS"
    fi
fi

echo
echo "$passed ok, $failed FAIL, $skipped skipped ($SECONDS s)"
if [ -n "$skips" ]; then
    echo "  skipped:$skips"
fi

# The widget methods the mock answers without evidence that this client has them (TiboRoleBind/tools/preview.lua,
# class c), by the checks that read them: to confirm in game. They do not fail a run.
unverified=$(for i in $(seq 1 "$n"); do
    if [ -f "$TMP/$i.methods" ]; then
        sort -u "$TMP/$i.methods" | awk -v check="${checks[i]}" '{ print $0 "\t" check }'
    fi
done | sort | awk -F'\t' '$1 != name { if (line) print line; name = $1; line = "  " $1 ": " $2; next }
    { line = line ", " $2 } END { if (line) print line }')
echo
if [ -n "$unverified" ]; then
    echo "Unverified widget methods in use (confirm in game):"
    echo "$unverified"
else
    echo "Unverified widget methods in use: none"
fi
[ "$failed" -eq 0 ]
