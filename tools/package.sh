#!/bin/bash
# Packages the addons for players. An addon's package is a folder named after it, holding its .toc, every file the
# .toc lists, Bindings.xml when it has one (the game loads it by name; no .toc lists it), and LICENSE, NOTICE,
# README.md and CHANGELOG.md when present: nothing else. An addon's zip also holds the packages of the addons of
# this repository its .toc lists in "## Dependencies:" (TiboKit, TiboHub), each in its own folder beside it, so
# unzipping it into AddOns installs everything it needs. The version is the .toc's "## Version:". A .toc that says
# @project-version@ instead (TiboCraftProfit's, from its old releases built from a git tag) gets the newest version
# of the addon's Changelog.lua, the first entry of ns.Changelog, read at each run and written into the packaged .toc
# only.
#
# Usage, from anywhere:
#   tools/package.sh [addon...]           dist/<Addon>-<version>.zip at the repository root, for each addon asked
#                                         (default: all eight), replacing a zip of the same name; it holds the
#                                         addon's folder and its dependencies' folders
#   tools/package.sh --alone [addon...]   the same into dist/alone/, each zip with its addon's folder only: for a site
#                                         that installs the dependencies itself (docs/publishing.md)
#   tools/package.sh --check [addon...]   builds nothing; one line per file a .toc lists that is missing, and per
#                                         .lua or .xml in the addon's folder that its .toc does not list (but under
#                                         tools/, tmp/, dist/ or docs/, and Bindings.xml)
#   tools/package.sh install <AddOns folder> [addon...]
#                                         copies the packages into that folder, replacing the addons' folders there;
#                                         the addons of this repository they list in ## Dependencies: go along
#                                         (TiboKit, TiboHub). It refuses when an addon's
#                                         folder there is a symlink, or when the AddOns folder or an addon's folder
#                                         there resolves inside this repository (but under its tmp/, where it is
#                                         tested): the game's AddOns folder on the machine this repository is on
#                                         links to its folders (docs/game.md), and copying there would overwrite them
#
# Exits 0 when all went well, 1 on a problem or a refusal, one line each (--check's on standard output, the others
# on standard error), 2 on a wrong command.
# Zips are written in a fixed file order with the files' own times and fixed modes, so the same files give the same
# zip.
#
# Needs bash; zip to build the zips (not for --check or install). Its staging goes to a folder under the
# repository's tmp/, removed at the end.

ADDONS="TiboKit TiboHub TiboCraftProfit TiboGearRoute TiboRoleBind TiboHekiliPacks TiboQoL !TiboTips"
PLACEHOLDER="@project-version@"
# Packaged beside the .toc and its files, when the addon has them.
EXTRAS="Bindings.xml LICENSE NOTICE README.md CHANGELOG.md"

ROOT=$(cd -P "$(dirname "$0")/.." && pwd) || exit 2

usage() {
    echo "usage: tools/package.sh [addon...]" >&2
    echo "       tools/package.sh --alone [addon...]" >&2
    echo "       tools/package.sh --check [addon...]" >&2
    echo "       tools/package.sh install <AddOns folder> [addon...]" >&2
    echo "addons: $ADDONS" >&2
    exit 2
}

mode=build
dist=dist
case $1 in
--alone)
    dist=dist/alone
    shift
    ;;
--check)
    mode=check
    shift
    ;;
install)
    mode=install
    shift
    [ $# -ge 1 ] || usage
    target=${1%/}
    shift
    ;;
-*) usage ;;
esac

# The addons asked for, in the order of $ADDONS.
selected=
for arg in "$@"; do
    arg=${arg%/}
    case " $ADDONS " in
    *" $arg "*) selected="$selected $arg" ;;
    *)
        echo "package.sh: unknown addon '$arg'; valid: $ADDONS" >&2
        exit 2
        ;;
    esac
done
[ -n "$selected" ] || selected=$ADDONS

# deps_of <addon>: the addons of $ADDONS its .toc lists in ## Dependencies:, one per line (none without a .toc).
deps_of() {
    local dep
    [ -f "$ROOT/$1/$1.toc" ] || return 0
    for dep in $(tr -d '\r' < "$ROOT/$1/$1.toc" | sed -n 's/^##[[:space:]]*Dependencies:[[:space:]]*//p' | head -n 1 |
        tr ',' ' '); do
        [ "$dep" != "$1" ] || continue
        case " $ADDONS " in *" $dep "*) echo "$dep" ;; esac
    done
}

if [ $mode = install ]; then
    for addon in $selected; do selected="$selected $(deps_of "$addon" | tr '\n' ' ')"; done
fi
addons=
for addon in $ADDONS; do
    case " $selected " in *" $addon "*) addons="$addons $addon" ;; esac
done

# toc_files <addon>: the files its .toc lists, one per line, with / for \ (CRLF, blank lines and # lines left out).
toc_files() {
    tr -d '\r' < "$ROOT/$1/$1.toc" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^#/d' -e '/^$/d' \
        -e 's|\\|/|g'
}

# missing_files <addon>: one line per file its .toc lists that is not there; fails when there is one.
missing_files() {
    local addon=$1 file bad=
    if [ ! -f "$ROOT/$addon/$addon.toc" ]; then
        echo "$addon: no $addon.toc"
        return 1
    fi
    while IFS= read -r file; do
        [ -n "$file" ] || continue
        if [ ! -f "$ROOT/$addon/$file" ]; then
            echo "$addon: $addon.toc lists $file, which is missing"
            bad=1
        fi
    done <<EOF
$(toc_files "$addon")
EOF
    [ -z "$bad" ]
}

# unlisted_files <addon>: one line per .lua or .xml of its folder (but under tools/, tmp/, dist/ or docs/, and
# Bindings.xml) that its .toc does not list; fails when there is one.
unlisted_files() {
    local addon=$1 file bad=
    while IFS= read -r file; do
        [ -n "$file" ] || continue
        echo "$addon: $file is not in $addon.toc"
        bad=1
    done <<EOF
$(LC_ALL=C comm -13 <(toc_files "$addon" | LC_ALL=C sort -u) <(cd "$ROOT/$addon" &&
    find . \( -path ./tools -o -path ./tmp -o -path ./dist -o -path ./docs \) -prune -o \
        -type f \( -name '*.lua' -o -name '*.xml' \) ! -path ./Bindings.xml -print | sed 's|^\./||' | LC_ALL=C sort))
EOF
    [ -z "$bad" ]
}

# version_of <addon>: sets version, and placeholder when the .toc's version is $PLACEHOLDER; fails, saying why, when
# there is no usable version.
version_of() {
    local addon=$1 from="its .toc's ## Version:"
    placeholder=
    version=$(tr -d '\r' < "$ROOT/$addon/$addon.toc" | sed -n 's/^##[[:space:]]*Version:[[:space:]]*//p' |
        sed 's/[[:space:]]*$//' | head -n 1)
    if [ "$version" = "$PLACEHOLDER" ]; then
        placeholder=1
        from="the first entry of ns.Changelog in Changelog.lua, since its .toc says $PLACEHOLDER"
        version=
        if [ -f "$ROOT/$addon/Changelog.lua" ]; then
            version=$(tr -d '\r' < "$ROOT/$addon/Changelog.lua" | awk '
                /^ns\.Changelog = \{/ { on = 1; next }
                on && /^[ \t]*\{[ \t]*"/ { sub(/^[ \t]*\{[ \t]*"/, ""); sub(/".*/, ""); print; exit }')
        fi
    fi
    case $version in
    "" | [!0-9A-Za-z]* | *[!0-9A-Za-z._+-]*)
        echo "$addon: no usable version in $from (found '$version')"
        return 1
        ;;
    esac
}

# stage <addon> [folder]: copies its package to <folder>/<addon> ($TMP by default) and sets version; fails, saying
# why on standard error, on a missing file or no usable version.
stage() {
    local addon=$1 file out="${2:-$TMP}/$1"
    missing_files "$addon" >&2 || return 1
    version_of "$addon" >&2 || return 1
    while IFS= read -r file; do
        [ -n "$file" ] || continue
        mkdir -p "$out/$(dirname "$file")" && cp -p "$ROOT/$addon/$file" "$out/$file" || return 1
        chmod 644 "$out/$file"
    done <<EOF
$(toc_files "$addon")
$(for file in $EXTRAS; do [ -f "$ROOT/$addon/$file" ] && echo "$file"; done)
EOF
    file="$out/$addon.toc"
    if [ -n "$placeholder" ]; then
        sed "s/$PLACEHOLDER/$version/g" "$ROOT/$addon/$addon.toc" > "$file" || return 1
        touch -r "$ROOT/$addon/$addon.toc" "$file"
    else
        cp -p "$ROOT/$addon/$addon.toc" "$file" || return 1
    fi
    chmod 644 "$file"
}

# inside_repository <physical path>: whether the folder is this repository or in it, but not under its tmp/.
# Compared by identity (-ef) up to /, not by text: on a Mac another case or /System/Volumes/Data names the same folder.
inside_repository() {
    local dir=$1
    while :; do
        [ "$dir" -ef "$ROOT/tmp" ] && return 1
        [ "$dir" -ef "$ROOT" ] && return 0
        [ "$dir" != / ] || return 1
        dir=$(dirname "$dir")
    done
}

if [ $mode = check ]; then
    status=0
    for addon in $addons; do
        missing_files "$addon" || status=1
        [ -f "$ROOT/$addon/$addon.toc" ] || continue
        unlisted_files "$addon" || status=1
    done
    exit $status
fi

if [ $mode = install ]; then
    if [ ! -d "$target" ]; then
        echo "package.sh: no folder $target" >&2
        exit 2
    fi
    dest=$(cd -P "$target" && pwd) || exit 2
    # Every refusal before anything is copied.
    refused=
    if inside_repository "$dest"; then
        echo "package.sh: refused: $target is inside this repository ($dest)" >&2
        refused=1
    fi
    for addon in $addons; do
        path="$dest/$addon"
        if [ -L "$path" ]; then
            echo "package.sh: refused: $target/$addon is a symlink (to $(readlink "$path"))" >&2
            refused=1
        elif [ -e "$path" ] && [ ! -d "$path" ]; then
            echo "package.sh: refused: $target/$addon is not a folder" >&2
            refused=1
        elif [ -d "$path" ] && inside_repository "$(cd -P "$path" && pwd)"; then
            echo "package.sh: refused: $target/$addon resolves inside this repository" >&2
            refused=1
        fi
    done
    [ -z "$refused" ] || exit 1
elif ! command -v zip > /dev/null 2>&1; then
    echo "package.sh: zip not found" >&2
    exit 2
fi

mkdir -p "$ROOT/tmp" || exit 2
TMP=$(mktemp -d "$ROOT/tmp/package.XXXXXX") || exit 2
trap 'rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM

if [ $mode = install ]; then
    # Every package staged before anything is copied.
    staged=
    for addon in $addons; do
        stage "$addon" || exit 1
        staged="$staged $addon:$version"
    done
    for entry in $staged; do
        addon=${entry%%:*}
        rm -rf "${dest:?}/$addon" && cp -Rp "$TMP/$addon" "$dest/" || exit 1
        echo "$target/$addon ${entry#*:}"
    done
    exit 0
fi

mkdir -p "$ROOT/$dist" || exit 2
status=0
for addon in $addons; do
    # Each zip from its own folder: the addon, then its dependencies beside it (their versions don't name the zip).
    root="$TMP/zip.$addon"
    if ! stage "$addon" "$root"; then
        status=1
        continue
    fi
    zipfile="$dist/$addon-$version.zip"
    bad=
    deps=
    [ $dist = dist ] && deps=$(deps_of "$addon")
    for dep in $deps; do
        stage "$dep" "$root" || bad=1
    done
    if [ -n "$bad" ]; then
        status=1
        continue
    fi
    rm -f "$ROOT/$zipfile"
    if ! (cd "$root" && find . -type f | sed 's|^\./||' | LC_ALL=C sort | zip -X -D -q "$ROOT/$zipfile" -@); then
        echo "$addon: zip failed" >&2
        status=1
        continue
    fi
    echo "$zipfile ($(find "$root" -type f | wc -l | tr -d ' ') files: $(cd "$root" && ls | tr '\n' ' ' | sed 's/ $//'))"
done
exit $status
