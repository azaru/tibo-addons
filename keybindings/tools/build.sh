#!/bin/sh
# Builds dist/TiboRoleBind-<version>.zip with the files the .toc lists.
# "tools/build.sh install <AddOns folder>" also copies the addon and TiboKit there.
set -e
cd "$(dirname "$0")/.."
version=$(sed -n 's/^## Version: //p' TiboRoleBind.toc)
stage=tmp/build/TiboRoleBind
rm -rf tmp/build
mkdir -p "$stage" dist
for file in TiboRoleBind.toc Bindings.xml LICENSE $(grep '\.lua$' TiboRoleBind.toc); do
    mkdir -p "$stage/$(dirname "$file")"
    cp "$file" "$stage/$file"
done
rm -f "dist/TiboRoleBind-$version.zip"
(cd tmp/build && zip -qr "../../dist/TiboRoleBind-$version.zip" TiboRoleBind)
if [ "$1" = install ]; then
    # The TiboKit dependency goes along, with the files its own .toc lists.
    kit=tmp/build/TiboKit
    for file in TiboKit.toc LICENSE $(grep '\.lua$' ../TiboKit/TiboKit.toc); do
        mkdir -p "$kit/$(dirname "$file")"
        cp "../TiboKit/$file" "$kit/$file"
    done
    cp -R "$stage" "$kit" "$2/"
fi
rm -rf tmp/build
rmdir tmp 2>/dev/null || true
