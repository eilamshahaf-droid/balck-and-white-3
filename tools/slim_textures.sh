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
# The bumps of the furniture are seen from further off than its colours: half as large.
for import in assets/models/artist_furniture/*_nrm.webp.import assets/models/artist_furniture/*_normal.webp.import \
		assets/models/artist_furniture/*_rgh.webp.import; do
	[ -f "$import" ] || continue
	sed -i 's/^process\/size_limit=0$/process\/size_limit=512/' "$import"
done
# The papers and floors of the rooms and the people in them are seen from afar: smaller copies
# keep them from shimmering.
for import in assets/textures/room_finishes/*.import assets/ui/pegs.webp.import; do
	[ -f "$import" ] || continue
	sed -i 's/^compress\/mode=0$/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.85/; s/^mipmaps\/generate=false$/mipmaps\/generate=true/' "$import"
done

# This is the one script of the branch that the publishing workflow runs, so what the browser fetches
# later (HeadStart) is packed from here, and the trial's first version built (once, and only there).
if [ -n "$GITHUB_ACTIONS" ]; then
	"$HOME/godot/godot" --headless --path . --import > /dev/null 2>&1
	mkdir -p out
	touch out/.gdignore   # not a part of the game being exported beside it
	"$HOME/godot/godot" --headless --path . -s tools/pack_later.gd -- out/later.pck
	[ -s out/later.pck ] || exit 1
	timeout 600 tools/export_first_trial.sh > /dev/null 2>&1 || echo "The first version of the trial was not built."
fi
