#!/bin/sh
# Makes the download smaller: the photographed textures (Eilam's furniture, the title
# screen's pictures) are packed as lossy WebP in place of lossless, a fifth of the size.
# Run after a first `godot --import`, then import again. Godot's .import files are not
# kept in git, so the build does this each time (.github/workflows/alpha-web.yml).
cd "$(dirname "$0")/.." || exit 1
for import in assets/models/artist_furniture/*.webp.import assets/models/artist_furniture/*.png.import \
		assets/ui/title/*.import; do
	[ -f "$import" ] || continue
	sed -i 's/^compress\/mode=0$/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.85/' "$import"
done
