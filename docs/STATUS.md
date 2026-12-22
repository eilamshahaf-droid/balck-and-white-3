# Status: where the work stopped

Kept by the Programmer. Read this first when you pick the code up again; update it when a round ships or the queue changes. What shipped is in `CHANGELOG.md`.

**Now: Pre-Alpha 0.39.0** (2026-12-22): loading, the labels in the city, the pause sign and the Esc menu. `main` and `alpha` hold the same game.

**Restore point: Pre-Alpha 0.34.0**, saved 2026-12-22 on Eilam's word before the night's work: commit `76172a8` on `main`. The branch `claude/project-thread-4zlb47-save` keeps the same game and is frozen: don't push to it or delete it. There is no tag, because this project's cloud sessions are refused when they push one.

## Queue, in order

1. **The other screens**, in the order of `ui/screens/SCREENS-BRIEF.md` in the project folder. Done: 1 to 4 (0.39.0). Next: Loan and Bury the File (5), the Fixer's cards (6, which also replace `props/breach_marks.gd`), the district file (7), district won (8), the room designer (9). Not the opening: it waits for Eilam's own document.
2. **The craft look as a separate trial**, kept off `main` and `alpha`, and measured. The kit has arrived: `art/craft-city/kit-slums/` in the project folder.

All five interface steps have shipped, 0.32.0 to 0.38.0.

## Shipped, but Eilam hasn't given a verdict

- **Provisional rules (0.37.0), approved for the night by the coordinator:** an inspector who comes up short does not return (`return_seconds` in `data/inspectors.tres`, was 90), a minutes step for a second Desk Room, and a full refund in the Office until the first building is taken (0.39.0, `Rooms.refunds_in_full`).
- **A Training Room in use can't be taken out** (0.38.0, the Designer's word for now).
- The dollhouse (0.38.0). Eleven rooms and the plain flat stand furnished with the Programmer's drafts (`data/rooms/drafts/`) until the Artist or Eilam designs them; a design in `data/rooms/designs/` replaces its draft.
- The hold music and the new effects (0.36.0). The way back is one line, see `data/sounds.tres`. The other songs (swing, bossa, lounge) and the telephone version are in `sound/final/music/` in the project folder.
- Eilam's furniture in the room designer (0.36.0). The Artist's new Tall Family Flat (`art/furniture-set/room-drafts/`) is left out until Eilam has seen it.
- The live city behind the title screen: a still picture stands in for it.

## Briefs

- Interface, "the god's desk": https://claude.ai/artifact/4qD14ZmN72zLYAEY7DeaL2, pictures in the project folder under `ui/` (`v4.png` is the latest).
- Title screen: project folder, `ui/title/TITLE-BRIEF.md` and `ui/title/titleA4.png`.

## Waiting on someone else

- **The Slums as 8 blocks:** waits for the Artist's approved picture or a list of buildings per block. A hand-picked layout needs a change in `tools/maplab/export_map.js`.
- **Paid art packs:** wait for Eilam to create a private repo for them, to be linked in as a submodule.
- **Decorative walls in the room planner, and small things snapping to spots on furniture:** on hold until the Designer gives the go.
- **AgX tone mapping:** its own step, if the Artist still wants it. The blur curve in `shaders/depth_of_field.gdshader` is measured for ACES and has to be measured again.

## Not in the repo

The craft-miniature districts, the interface mockups and the sound sources are in the project folder (`art/`, `ui/`, `sound/`), not here. The restore point does not cover them.

One old branch was never merged: `claude/project-thread-dymbv0`, the local Map Lab checker (a tool, not part of the game).
