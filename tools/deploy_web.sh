#!/bin/sh
# Exports the Web build and publishes it to the gh-pages branch, which
# GitHub Pages serves. Rebake the sound first if it changed:
#   godot --headless -s tools/bake_sounds.gd
set -e
cd "$(dirname "$0")/.."
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html
touch build/web/.nojekyll
rev=$(git rev-parse --short HEAD)
tmp=$(mktemp -d)
cp -r build/web/. "$tmp"
cd "$tmp"
git init -q -b gh-pages
git add -A
git commit -q -m "Web build of $rev"
git push -f "$(git -C "$OLDPWD" remote get-url origin)" gh-pages
rm -rf "$tmp"
