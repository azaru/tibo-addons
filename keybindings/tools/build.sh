#!/bin/sh
# Builds dist/RoleBind-<version>.zip with the files the .toc lists.
# "tools/build.sh install <AddOns folder>" also copies the addon there.
set -e
cd "$(dirname "$0")/.."
version=$(sed -n 's/^## Version: //p' RoleBind.toc)
stage=tmp/build/RoleBind
rm -rf tmp/build
mkdir -p "$stage" dist
for file in RoleBind.toc Bindings.xml LICENSE $(grep '\.lua$' RoleBind.toc); do
    mkdir -p "$stage/$(dirname "$file")"
    cp "$file" "$stage/$file"
done
rm -f "dist/RoleBind-$version.zip"
(cd tmp/build && zip -qr "../../dist/RoleBind-$version.zip" RoleBind)
if [ "$1" = install ]; then
    cp -R "$stage" "$2/"
fi
rm -rf tmp/build
rmdir tmp 2>/dev/null || true
