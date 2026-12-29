#!/bin/sh
# Runs the game with LÖVE 11.5, from .love/, /Applications or the PATH.
# Get it from https://love2d.org and unzip love.app into .love/
cd "$(dirname "$0")" || exit 1
for love in .love/love.app/Contents/MacOS/love /Applications/love.app/Contents/MacOS/love "$(command -v love)"; do
	[ -x "$love" ] && exec "$love" "${GAME:-source}" "$@"
done
echo "LÖVE not found: put love.app in $(pwd)/.love/" >&2
exit 1
