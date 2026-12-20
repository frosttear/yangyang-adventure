#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

output=build/edgeone
version=${GODOT_VERSION:-4.7.2}
release="https://github.com/godotengine/godot/releases/download/$version-stable"
editor="Godot_v$version-stable_linux.x86_64"
templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$version.stable"
scratch=$(mktemp -d)
trap 'find "$scratch" -depth -delete' EXIT

if [[ -z ${GODOT_BIN:-} ]]; then
  curl --fail --location --retry 3 "$release/$editor.zip" -o "$scratch/editor.zip"
  unzip -q "$scratch/editor.zip" -d "$scratch"
  GODOT_BIN="$scratch/$editor"
fi

if [[ ! -s "$templates/web_nothreads_release.zip" ]]; then
  curl --fail --location --retry 3 "$release/Godot_v$version-stable_export_templates.tpz" -o "$scratch/templates.tpz"
  mkdir -p "$templates"
  unzip -jo "$scratch/templates.tpz" templates/web_nothreads_release.zip -d "$templates"
fi

site="$scratch/site"
mkdir -p build "$site/engine"
touch build/.gdignore
git rev-parse --short=8 HEAD > build-commit.txt
"$GODOT_BIN" --headless --path . --editor --import --quit
"$GODOT_BIN" --headless --path . --export-release Web "$site/index.html"
test -s "$site/index.html"
test -s "$site/index.wasm"
test -s "$site/index.pck"

gzip -9nc "$site/index.wasm" > "$scratch/engine.gz"
wasm_hash=$(sha256sum "$scratch/engine.gz" | cut -d ' ' -f 1)
loader_hash=$(sha256sum web/edgeone-wasm.js | cut -d ' ' -f 1)
wasm_asset="engine/$wasm_hash.wasm.bin"
loader_asset="engine/$loader_hash.js"
mv "$scratch/engine.gz" "$site/$wasm_asset"
mv "$site/index.wasm" "$scratch/index.wasm"
cp web/edgeone-wasm.js "$site/$loader_asset"
cp edgeone.json assets/ui/town-ui-OFL.txt assets/ui/title-logo-OFL.txt web/loading.webp "$site/"
bash scripts/web-art.sh "$site"
GODOT="$GODOT_BIN" python3 scripts/wechat/build.py --edgeone-assets "$site"
sed -i '/<script src="index.js"><\/script>/i\    <script src="__LOADER__" data-wasm="__WASM__"></script>' "$site/index.html"
sed -i "s|__LOADER__|$loader_asset|; s|__WASM__|$wasm_asset|" "$site/index.html"
grep -Fq "src=\"$loader_asset\" data-wasm=\"$wasm_asset\"" "$site/index.html"

# Use decimal bytes to stay below the limit on both Git and direct uploads.
oversized=$(find "$site" -type f -size +24999999c -print -quit)
if [[ -n "$oversized" ]]; then
  printf 'EdgeOne file limit exceeded: %s (%s bytes)\n' "${oversized#"$site/"}" "$(wc -c < "$oversized")" >&2
  exit 1
fi

mkdir -p "$output"
find "$output" -mindepth 1 -depth -delete
cp -a "$site/." "$output/"
printf 'EdgeOne Web build: %s\n' "$output"
printf 'WASM: %s -> %s bytes\n' "$(wc -c < "$scratch/index.wasm")" "$(wc -c < "$site/$wasm_asset")"
