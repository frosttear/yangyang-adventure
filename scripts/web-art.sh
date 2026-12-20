#!/usr/bin/env bash
set -euo pipefail
site=${1:?Web output directory required}
cp assets/ui/title-logo.ttf "$site/"
mkdir -p "$site/icons"
cp web/icons/*.png "$site/icons/"
cp web/manifest.webmanifest "$site/"
mkdir -p "$site/windmill" "$site/snow" "$site/workshop" "$site/tide" "$site/garden" "$site/rain" "$site/first_snow"
# Keep file names stable for the game and change the URL only when art changes.
for image in assets/{windmill,snow,workshop,tide,garden,rain,first_snow}/*.webp; do
  name=$(basename "$image")
  hash=$(sha256sum "$image" | cut -c1-16)
  cp "$image" "$site/${image#assets/}"
  sed -i "s|<!-- WINDMILL_ART -->|<meta name=\"$name\" content=\"$hash\"><!-- WINDMILL_ART -->|" "$site/index.html"
done
grep -Fq '<!-- WINDMILL_ART -->' "$site/index.html"
mkdir -p "$site/album"
cp references/photos/yangyang/yangyang-*.webp "$site/album/"
