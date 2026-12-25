#!/bin/bash
# Baut die Browser-Fassung nach web/dist: GODOT=/pfad/zu/godot web/build.sh
set -e; cd "$(dirname "$0")/.."; mkdir -p web/dist; touch web/dist/.gdignore
"${GODOT:-godot}" --headless --path . --export-release Web web/dist/game.html >/dev/null 2>&1; cd web/dist
gzip -9 -c game.wasm > engine.gz; gzip -9 -c game.pck > data.gz; sed "s/__GZWASM__/$(stat -c%s engine.gz)/; s/__GZPCK__/$(stat -c%s data.gz)/; s/__PCK__/$(stat -c%s game.pck)/; s/__WASM__/$(stat -c%s game.wasm)/" ../index.html > index.html
for f in js icon.png audio.worklet.js audio.position.worklet.js; do mv game.$f index.$f; done; rm -f game.* index.pck; cp ../intro.mp3 ../music.mp3 ../intro.mp4 ../intro.webm ../poster.jpg ../../intro/blur.webp ../../intro/show.webp ../../intro/show.json .; ls -l
