#!/bin/sh
# Makes the download smaller: the photographed textures (Eilam's furniture, the props of the
# street and the lawns, the title screen's pictures) are packed as lossy WebP in place of lossless, a fifth of the size.
# Run after a first `godot --import`, then import again. Godot's .import files are not
# kept in git, so the build does this each time (.github/workflows/alpha-web.yml).
cd "$(dirname "$0")/.." || exit 1
for import in assets/models/artist_furniture/*.webp.import assets/models/artist_furniture/*.png.import \
		assets/models/meshy/*.jpg.import assets/models/plots/*.webp.import assets/ui/title/*.import; do
	[ -f "$import" ] || continue
	sed -i 's/^compress\/mode=0$/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.85/' "$import"
done
# The papers and floors of the rooms and the people in them are seen from afar: smaller copies
# keep them from shimmering.
for import in assets/textures/room_finishes/*.import assets/ui/pegs.webp.import; do
	[ -f "$import" ] || continue
	sed -i 's/^compress\/mode=0$/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.85/; s/^mipmaps\/generate=false$/mipmaps\/generate=true/' "$import"
done

# This is the one script of the branch that the publishing workflow runs, so the trial's
# first version is built from here too (once, and only there).
if [ -n "$GITHUB_ACTIONS" ]; then
	timeout 600 tools/export_first_trial.sh > /dev/null 2>&1 || echo "The first version of the trial was not built."
fi
