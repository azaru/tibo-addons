#!/bin/sh
# Copies the saved variables of the addons as they were named before the Tibo
# line (Profit, RoleBind, ForeverGearRoute) to the files and variable names
# their renamed versions read. The old files are left untouched, and a file
# that already exists under the new name is never overwritten, so running it
# twice does nothing the second time.
#
# Usage: tools/migrate-saved-variables.sh [game folder]
#   game folder: the one holding WTF/ (default: the Forever client's).
# Run it with the game closed: the game writes these files when it exits.
set -e
GAME=${1:-"/Applications/World of Warcraft/_forever_"}
[ -d "$GAME/WTF/Account" ] || { echo "No WTF/Account under: $GAME" >&2; exit 1; }
if pgrep -f "World of Warcraft" >/dev/null 2>&1; then
    echo "The game is running: close it first, it rewrites these files on exit." >&2
    exit 1
fi

# old file name, new file name, then pairs of old and new variable names
migrate() {
    old=$1; new=$2; shift 2
    find "$GAME/WTF/Account" -path "*/SavedVariables/$old.lua" | while IFS= read -r from; do
        to="$(dirname "$from")/$new.lua"
        if [ -e "$to" ]; then
            echo "kept    $to"
            continue
        fi
        script=""
        n=1
        while [ $n -lt $# ]; do
            eval "a=\${$n}"; eval "b=\${$((n + 1))}"
            # Only the assignment that opens the file's table, at a line start
            # (no spaces in the expression: it is split into words below).
            script="$script -e s/^$a[[:space:]]=/$b=/"
            n=$((n + 2))
        done
        sed $script "$from" > "$to.tmp"
        mv "$to.tmp" "$to"
        echo "copied  $to"
    done
}

migrate Profit TiboCraftProfit ProfitDB TiboCraftProfitDB ProfitCharDB TiboCraftProfitCharDB
migrate RoleBind TiboRoleBind RoleBindDB TiboRoleBindDB RoleBindCharDB TiboRoleBindCharDB
migrate ForeverGearRoute TiboGearRoute ForeverGearRouteDB TiboGearRouteDB
