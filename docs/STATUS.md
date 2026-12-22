# Status: where the work stopped

Kept by the Programmer. Read this first when you pick the code up again; update it when a round ships or the queue changes. What shipped is in `CHANGELOG.md`.

**Now: Pre-Alpha 0.35.0** (2026-12-22), interface step 3 of 5. `main` and `alpha` hold the same game.

**Restore point: Pre-Alpha 0.34.0**, saved 2026-12-22 on Eilam's word before the night's work: commit `76172a8` on `main`. The branch `claude/project-thread-4zlb47-save` keeps the same game and is frozen: don't push to it or delete it. There is no tag, because this project's cloud sessions are refused when they push one.

## Queue, in order

1. **Title screen "Form 1-A".** Approved by Eilam 2026-11-19. It replaces the look of `scripts/title/title_screen.gd`; the menu items stay. A still picture of the city stands in for the live orbiting one at first. The version on the clip comes from `project.godot`.
2. **Interface step 4: the refusal note and the inspector's audit form.** The glove wags a finger, the refused building gets a red dashed outline and the neighbour that would help a white dotted one. A pink form slides in under the exposure dial, with a pin on the inspector's destination and his route as a red dotted line.
3. **Interface step 5: the room editor as a dollhouse with its front off.**
4. **Hold music and new effects** from the sound designer (`sound/final/HANDOFF.md` in the project folder). Eilam has not heard them yet, so the way back must stay one line.
5. **Eilam's furniture in the room designer**: 15 pieces (not the marble table) as their own group; Kenney's stay. The files are in `assets/models/artist_furniture/`, the change in `art/furniture-set/hookup.patch` in the project folder. Report the web download size.
6. **The other screens**, in the order of `ui/screens/SCREENS-BRIEF.md` in the project folder. Not the opening: it waits for Eilam's own document.
7. **The craft look as a separate trial**, once the senior artist hands over a game-ready Slums kit: measured, and kept off `main` and `alpha`.

Interface steps 1 to 3 (tape strip, dial, minutes slip; action tags, cuff tag; paid actions) shipped in 0.32.0, 0.33.0 and 0.35.0.

## Briefs

- Interface, "the god's desk": https://claude.ai/artifact/4qD14ZmN72zLYAEY7DeaL2, pictures in the project folder under `ui/` (`v4.png` is the latest).
- Title screen: project folder, `ui/title/TITLE-BRIEF.md` and `ui/title/titleA4.png`.

## Waiting on someone else

- **The Slums as 8 blocks:** waits for the Artist's approved picture or a list of buildings per block. A hand-picked layout needs a change in `tools/maplab/export_map.js`.
- **Paid art packs:** wait for Eilam to create a private repo for them, to be linked in as a submodule.
- **Decorative walls in the room planner, and small things snapping to spots on furniture:** on hold until the Designer gives the go.
- **AgX tone mapping:** its own step, if the Artist still wants it. The blur curve in `shaders/depth_of_field.gdshader` is measured for ACES and has to be measured again.

## Not in the repo

The craft-miniature districts, the interface mockups, and the new sounds and music are in the project folder (`art/`, `ui/`, `sound/`), not here. The restore point does not cover them. None of them is in the game yet, except the interface textures used by steps 1 and 2 (`assets/ui/`).

One old branch was never merged: `claude/project-thread-dymbv0`, the local Map Lab checker (a tool, not part of the game).
