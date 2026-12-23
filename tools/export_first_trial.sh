#!/bin/sh
# Keeps the trial's first version (0.1.3, the first ten minutes) playable at /trial/first/
# while the newest one, at /trial/, grows into the whole district. Only for the publishing
# workflow, which exports this branch into out/ and publishes that folder: the first version
# goes into out/first. Run by tools/slim_textures.sh. Whatever fails here, the newest
# version is published all the same.
FIRST=713c4a01fa84618632427f2fe6e8cbb53694b2fe
GODOT="$HOME/godot/godot"
cd "$(dirname "$0")/.." || exit 1
here=$PWD
work="${RUNNER_TEMP:-/tmp}/first-trial"
[ -d "$work" ] && exit 0
git fetch -q --depth=1 origin "$FIRST" && git worktree add -q --detach "$work" "$FIRST" || exit 1
cd "$work" || exit 1
"$GODOT" --headless --path . --import
tools/slim_textures.sh
"$GODOT" --headless --path . --import
mkdir -p build/web "$here/out"
"$GODOT" --headless --path . --export-release Web build/web/index.html
[ -s build/web/index.pck ] || exit 1
touch "$here/out/.gdignore"   # not a part of the game being exported beside it
mv build/web "$here/out/first"
