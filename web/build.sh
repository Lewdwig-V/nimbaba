#!/bin/sh
# Build the browser version from the last commit: sh web/build.sh <output folder>
set -eu
mkdir -p "$1"
out=$(cd "$1" && pwd)
cd "$(dirname "$0")/.."

# love.js, the browser build of LÖVE 11.5. Its compat version needs no special server headers.
engine=https://raw.githubusercontent.com/Davidobot/love.js/c4f04e185033a7c9fbefa9be3bec88c41a90421b
curl -sSfL "$engine/src/compat/love.js" -o "$out/love.js"
curl -sSfL "$engine/src/compat/love.wasm" -o "$out/love.wasm"
curl -sSfL "$engine/LICENSE" -o "$out/LICENSE-love.js"
(cd "$out" && sha256sum -c) <<SUMS
86a993add89e4b62af875995ad954f39a23725f3f48553a1618b520738b228a0  love.js
8e955d3ca1db20c2c3509313c0093cf81826fc391f509194f85562ac57c601fa  love.wasm
SUMS

git archive --format=zip -o "$out/game.love" HEAD '*.lua'
cp web/index.html web/icon.png "$out/"
