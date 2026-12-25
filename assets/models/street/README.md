# What a block becomes: free or taken

The Artist's things for the street, made in Blender from code (`tools/blender/` on `main`), 2026-12-25. For the trial;
Eilam has not seen them yet. In metres, 0 at the street, the front to **+z**; one picture for each file. `StreetModels`
hands out their nodes by name.

- `cafe`: tables with their cups (`table_reel`, `table_button`), `stool_0..3`, `pole` and `shade` (which folds round it),
  the big `cup`, the `board`.
- `washing`: six pieces of clothing and `flag_0..4`; y 0 is the line.
- `band`: the `stage` is a gramophone record, 6.24 m; `drummer`, `guitarist`, `trumpeter`.
- `statues`: a foot and a hand for each size, with one origin, so that the hand can turn; `large_hand_at_you` leans
  forward. On a reel of thread, an egg cup and a wedding cake.
- `stamp`: 3.8 m wide, with `tails`, its ribbon, for walls only.
- `queue`: `post`, a `rope` of 2.4 m along +x, and the `sign`, whose card is empty (its middle at y 3.27).

The flat ones are in `assets/textures/street/`: `chalk.webp` (15 of 16 cells; 0 is the glove, 1 to 7 are drawn by
`tools/chalk`, the rest are the Artist's), `door.webp` and `feet.webp`.
