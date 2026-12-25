# Art bible

The one living document for the look of the game. Owner: the Artist thread. Art Director: Eilam.
Older research (dollhouse-style, visual-style, hand-moodboard) is folded in here; the originals
stay in the project's shared folder under `research/` and `style-refs/`.

## Where the game stands (0.20.0, 2026-11-15; read first)

The game changed a great deal on 2026-11-13 and 14: read `docs/GDD.md` section 0. For the look:

- **The story is a god against the bureaucracy**, in two ways, control and freedom. Not a street-artist god: murals and the Vandalist are gone. "Grey to colour: freedom" below is the main visual idea; whether gold stays the god's colour is open.
- **Feature freeze on districts**: only the Slums. The map is now 97 larger buildings in nine blocks.
- **Placeholders the Artist owes a real look for**, all drawn in code today:
  - **The rooms.** Eilam wants the planner to feel like a realistic doll's house: rooms inside the building, furnished, simple isometric 3D, by use and level. Today they are flat coloured blocks on a separate screen (`scripts/rooms/room_editor.gd`). His colour code: blue homes, red fear, yellow shops, purple offices, stronger colour for a higher level; the placeholder colours do not follow it yet. Fourteen kinds (`data/rooms.tres`), plus the stairs and a "closed" state.
  - **Key buildings**: nine, each with a name (Bureau of Forms, Permit Office...) on a red board on the roof. They should read at a glance as City Hall's, and differently once opened and once yours.
  - **Inspectors**: a blocky man in a coat with "! INSPECTOR" over his head. The **Fixer**, **Reps** and the **Secretary** are coloured capsules.
  - **Whose building**: a gold plate on the roof, a ring on the ground round each block, a bar over a building being taken. They break the rule below ("props, not tints").
  - **The outside decorations** to come: a slot under every window for flower boxes, cameras, air conditioners.
  - **The HUD**, the wheels and the room palette have no art direction at all.
- Kept as inspiration: bureaucracy as a physical thing in the city (red tape round buildings, forms in the wind, people stuck in queues).

### What the Programmer's screenshots of 0.10.0 show (for the Artist)

1. **The Slums do not look like the Slums.** The table below asks for faded browns, mustard, peeling teal and dim warm light; the game shows clean lilac-blue and peach boxes. This is the biggest gap.
2. **The blur is too strong** at ordinary zoom: only a narrow band in the middle is sharp (`data/art_style.tres`: `dof_blur`, `tilt_blur`, `tilt_width`).
3. **Scale.** The houses outside the map are about three times the size of the city's buildings, so the city reads as a small model in a field of giants. The map's edge is a hard dark square.
4. **Text.** White help text over a bright sky is unreadable; landmark signs are huge from above.
5. **Missing from this document:** any direction for the UI (HUD, wheels, icons, font), for the miracles' effects, for sound, and for people beyond coloured capsules (a comedy needs people you can read).
6. **Where the effort goes.** Most of this document is facade realism (cornices, window pairs, the Cratial kit) that the god camera with its blur will not show. The problems above are all at the coarse level: palette, silhouette, scale, who holds what. The Cratial licence for shipping is still unchecked.

## The craft miniature (working direction, awaiting Eilam's final word)

Since 2026-11-18 every new picture of the city is made in this look, and Eilam has steered it round by
round. He has **not** yet said that it replaces the look the game shows today ("The look" below); the
coordinator set it as the working direction on 2026-12-22. New art follows this section. The game's
code does not change for it until he decides; the Programmer first tries it in a separate trial.

Each rule says where it stands: **[E]** Eilam decided it, **[P]** built or proposed, his verdict is open.
Where two decisions disagree, the later one is written here and the earlier one is under "Replaced".

**The idea [E].** The city is a handmade miniature that a master model maker built on a work table. Not
scrap, not a child's craft. The player's imagination completes it.

### Material
1. **Real material at the wrong size [E].** A model maker's material is not scaled down with the object:
   big bricks, coarse weave, big wood grain, thick frames and legs. When unsure, exaggerate: he picked the
   bolder version every time. But a texture must fit the detail modelled beside it (a painted brick is as
   big as a modelled brick), each material at its own size, never one scale for all.
2. **Materials pretend [E].** A "metal" pipe is smooth painted plastic, glass is a sheet with a painted
   sheen. Never true PBR metal; metal also renders black in the Compatibility renderer.
3. **Every material has its own surface [E]**, never one shared grain: foam cells on brick, palette-knife
   filler on stucco and pavement, long brush strokes on painted wood, sandpaper only on road and tar.
4. **Every material takes light its own way [P].** Lacquer, varnish, toy plastic and glass carry a painted
   reflection; brick, plaster and paving stay matte. One matte value for everything read as "painted".
5. **Organic things: a simple shape and a photographed material [E].** Trees are soft lumpy clumps on a
   twisted-wire trunk with his sponge texture (tile 0.55). Modelled leaves and buttons were rejected.

### Buildings
6. **Carved walls [E].** Brick is carved in relief (height map with parallax), not printed. The brick is
   **Eilam's own set** at size 0.62 with **his own numbers** (normal 9.73, height 2.5): never swap his
   values for ours. Files: `craft-city/textures/eilam-bricks-2026-11-21/`.
7. **Framing is real volume [E].** Corners, floor bands and lintels are separate simple pieces standing
   proud, a paler cousin of the wall in a plain material. The wall texture is never stretched over them.
   Modelled bricks (arches, corners, lintels) keep the wall brick's own course and length, 0.367 m and
   0.795 m, or they fall out of step with it **[P]**. White corner stones are tinted to old stone: lighter
   than the wall, never the brightest thing in the street **[P]**.
8. **Windows [E].** Thick dark frames, truly recessed, clean. Under a brick arch the window itself rises
   into the arch. **No flower boxes, shutters, air conditioners, washing or balconies on a facade**: they
   are kept for the game's outside-decorations mechanic.
9. **Many small, different buildings [E]**, dense, never a few large ones. Neighbours do not share wall,
   roofline or window type. Heights in one band with a few exceptions **[P]**.
10. **Roofs [E].** Flat, calm, thick slabs at stepped heights. One big household object per roof, never the
    same as its neighbours', and the middle left clear for the mark that says whose building it is. Pale
    cornices that turn the corner; every wall top has a pale coping.
11. **Key buildings are one whole household object [E]**, a biscuit tin today.
12. **Set by hand, not wavy [E direction, strength P].** Each part is straight, but placed a little off as a
    rigid piece: more shift, less turn, full on big parts and half on small ones. No leaning walls, no
    bent walls, no visible glue.
13. **Dirt is welcome [E, 2026-11-19]** when it comes from the building: streaks under sills and cornices, a
    splash band at the foot, wash in the joints. Clustered: most walls clean, some buildings much dirtier.
    Evenly spread dirt reads as "planned" and was rejected. Decided for the Slums; other districts open.

### Everything small
14. **Household objects [E].** Everything small beside or on a building is a recognisable object, in detail
    (the dimples of a thimble, the crimps of a bottle cap are what make it readable): pin street lamp,
    push-pin hydrant, thimble bins, pencil or eraser chimneys, cork water tank, dice, cotton reels,
    masking-tape road lines.
15. **Mixed scale stays [E].** Every reviewer asks to unify it; it is his choice and the charm.
16. **Vehicles [E]** are matchboxes, erasers, toy bricks and lolly sticks with button wheels, in full colour.
17. **People [E]** are old wooden dolly pegs, only painted: no added hair, hats, skirts or arms, and not
    bigger. They waddle from prong to prong (version 16 stays).

### Light, table and camera
18. **Desk-lamp light [E].** A warm wide pool that follows the camera, a cool dim surround that is never
    black, lit shops, cream lit windows. Full saturation belongs to objects, people and ownership; walls,
    roofs and ground are quieter.
19. **The map ends on the builder's work table [E].** Only a table with a few tools, always a blurred
    background, judged from the game camera. No other models and no unbuilt boards behind it.
20. **Judge from the game camera first**, then close up. Tilt-shift stays weak at play zoom **[P]**.

### Motion [E]
Flowing, with weight and life: anticipation, one landing, a small bounce. No stop-and-go, no jitter, and not
an even lift either (see "Adding a floor").

### Rooms [E]
Large furniture is a fine 1:12 doll's-house miniature in real wood and fabric; the small things round it are
household objects, and are only decoration. Eilam's own models keep their shape and textures. The catalogue
is under "Eilam's furniture set".

### Replaced (do not go back to)
| Earlier rule | Replaced by |
| --- | --- |
| No dirt at all (2026-11-18) | dirt tied to the building (13) |
| Texture scale 2.4 on everything | each material fitted to its details (1), his brick at 0.62 (6) |
| Clean, with a slight bend (`wobble`) | straight parts, set a little off (12) |
| Dark slab cornices, mansards, turrets, coloured roofs | flat calm roofs, pale cornices (10) |
| Peg people with wool, hats and arms; small roof props in number | painted pegs (17), one big object per roof (10) |
| Studio room and white unbuilt boards round the map | the work table only (19) |

### Open for Eilam
1. Does this replace the game's current look everywhere?
2. How strong the hand-set shift should be, and whether his brick is final.
3. The hero building's way of baking a detailed model onto a light one, for some buildings or none.
4. Dirt outside the Slums; street width (a wider street is also the Designer's and the Programmer's call).

### For whoever builds it
- It must run on the Compatibility renderer: no real reflections or bounced light, so sheen, crevice
  darkening and soft shadows are painted or baked.
- Nothing that runs along a wall is made per piece, and an effect is looked at bare before it is coloured.
- Brick joints go flat beyond about 45 m from the camera (`carve_far`), or walls turn blotchy.
- The Slums as game parts, with a README on how to drop them in: `/mnt/project-files/art/craft-city/kit-slums/`.
- Files, flags and history: `/mnt/project-files/art/craft-city/HANDOFF.md`; reviews in `craft-city/reviews/`.

### What the Slums kit weighs (2026-12-22)
Measured by the senior artist on the finished kit; not a limit anyone has approved. New districts should not
come out heavier.

| Part | Triangles |
| --- | --- |
| Buildings, full, all 97 | 1.29 million; half are under 11,900, the largest is 44,600 |
| Buildings, light, all 97 | 434,000; half are under 4,100, the largest is 15,000 |
| Person (peg) | 348 |
| Small street objects | 74 to 415 (bench 108, meter 89, hydrant 246, thimble bin 280, lamp 415) |
| Larger street objects | cafe table 640, vendor cart 667 |
| Cars; trucks and bus | 830 to 1,320; 1,230 to 1,560 |

- **Two versions of every building:** the full one up close, a light one from 35 m in the game's 75 degree
  camera. The light one keeps the outline, windows, bricks and roof object, and drops undersides, cut edges and
  anything narrower than 13 cm. The game opens at 135 m, so mostly the light ones are drawn. Every new building
  is made in both.
- **Drawing:** a version is one mesh and one draw call (one more per shadow cascade). With 300 pegs and shadows
  counted, in the game's camera: 260 draw calls and 1.68 million triangles from 135 m, 306 and 2.07 million from 35 m.
- **Textures:** one shared set, two 9-layer arrays, a mask and a sheet of 64 painted people. The arrays and the mask
  are 512 px: at 1024 the picture was the same from 12 m.
- **Memory and download:** 88 MB of video memory for the meshes, both versions loaded; a build grows by about 36 MB.
- **Still open:** frame time is not measured; the Programmer does that in the trial. The light buildings come close
  to the advisors' 300-400 thousand triangles for a district **[P]**, but people, street objects and shadows
  come on top. If the trial is slow: `carve_steps` to 0 first, then shadows from the light buildings only.

## The look (what the game shows today)

Realistic objects, stylized like a toy or dollhouse miniature, seen from above like a diorama.

- Saturated, warm colours; **no outlines**. Cel shading in 3 soft bands, cool shadow tint, warm sun,
  a toy-like rim light on sunlit edges (`data/art_style.tres`).
- Tilt-shift and depth of field when the camera is high; a soft warm wash over the picture.
- Materials are matte. No glossy realism, no PBR shine.
- Proportions are slightly chunky and exaggerated (big doors, fat roofs), details are readable
  from the god camera, not from a street-level eye.
- Humour lives in the props: laundry, boarded windows, flags, signs, tiny absurd details.
- The god's hand is a **white cloth glove** (`assets/models/god_hand`).
- Tone: a comedy. The story is being reshaped (cult versus a god against bureaucracy); until it
  settles, cult branding such as gold rings and robes is provisional.

## Palette

| Role | Colour | Notes |
| --- | --- | --- |
| Cult / believers | gold `#FFC726` | belief, owned buildings, plates |
| Priests | white | drawn larger |
| Core building beacon | violet `#9E4DD9` | |
| Sky / shadows | cool blue-lilac | shadow tint `#D6CCF0` |
| Sun | warm cream `#FFEDCC` | |

Keep gold reserved for the cult. Rivals and the state use their own hues (police: blue,
City Hall: stone grey and civic green; the rival cult: a colour not used by a district).

## Camera and readability

- High three-quarter view, buildings fade when they block the view.
- A building must read at 3 distances: silhouette (roof shape and colour), mid (facade and use
  prop), close (windows, doors, people).
- Who holds a building is shown by props on it, not tints: banner and roof flag (yours),
  boards and rubble (abandoned), flower boxes (luxury), laundry (poor).
- People are small coloured capsules in the crowd MultiMesh. Group colour is the
  readable layer; clothing detail is never needed.

## The 6 districts (one per stage, in order)

Each district gets one dominant colour, one building type and one signature prop family, so a
screenshot tells you where you are.

| # | District | Feels like | Colour / light | Buildings | Signature props |
| --- | --- | --- | --- | --- | --- |
| 1 | Slums | crowded, patched, warm and shabby | faded browns, mustard, peeling teal; dim warm light | low brick walk-ups, many abandoned | laundry lines, boarded windows, dumpsters, fire escapes, trash bags, water tanks |
| 2 | Workers | honest, grey, loud | steel blue, rust orange, smoke grey | factories, tenements, loading docks | loading docks, cooling units, hot dog carts, security gates |
| 3 | Students (university) | young, messy, bright; new cafes among the old tenants | primary pastels, banners; clean white and sage where the cafes moved in | dorms, a lecture hall, cheap cafes, a few converted lofts | easels, bike racks, cafe tables, posters, podium, flower boxes, real estate signs, scaffolding |
| 4 | Tourism and nightlife | loud, lit, shiny | neon pink, cyan, gold; night-leaning light | hotels, bars, theatres | awnings, neon signs, taxis, revolving doors |
| 5 | Financial | cold, tall, tidy | glass blue, steel, one gold accent | towers, banks | bank entrances, security cameras, plazas |
| 6 | Old civic quarter | proud, stone, pompous | warm limestone, green copper roofs | City Hall, courts, monuments | bell tower, statues, flags, portico |

The game has only the Slums for now (a Map Lab map, `data/maps/slums/`); the other five wait.
Gentrification was dropped on 2026-12-23 (Eilam); its streets and props are part of the Students.

## Residents (8 archetypes)

Markers first, models later. One colour per archetype, readable in the crowd, plus a small
head/hat or prop shape when close.

| Archetype | Colour | Close-up cue |
| --- | --- | --- |
| Homeless | muted brown | shopping cart / blanket |
| Blue collar | denim blue | hard hat |
| Student | bright teal | backpack |
| Pensioner | lilac grey | cane |
| Clubber | hot pink | party hat |
| Pink collar | coral | name badge / apron |
| White collar | pale grey-white | tie, briefcase |
| Bohemian | olive green | beret / scarf |

Believers get a gold ring or tint over the archetype colour. Exact values
go in `data/people.tres` once the designer confirms the table.

## Grey to colour: freedom (proposed, not built)

Direction from Eilam: colour follows independence. A district has a freedom value 0..1; at 0
everything is grey and uniform, at 1 it is full street-art colour. Concept picture:
`art/concept-sheet-2-grey-to-colour.png` in the project's shared folder.

Shader plan, so no gameplay code needs to know about colour:

- One global shader uniform: a small `freedom_map` texture (for example 64 x 64, one channel,
  blurred so district edges fade over a few metres) plus the city bounds. The game rewrites it
  when a district's value changes (rarely).
- `toon_common.gdshaderinc` samples it by world x/z and scales the existing `saturation`
  towards grey by the value. Ground, buildings, props and people all follow with no
  per-object parameters, so MultiMesh and merged building meshes stay as they are.
- Grey is not flat: keep a slight warm-cool tint so a grey district still looks like a toy.
- Needs a quick check that a global sampler uniform works on the Compatibility renderer.
- The colour grade in `screen_pass` is left alone, so camera effects stay the same everywhere.

Walls: a mural is a decal quad on a wall (white ground, bold bright shapes) that ignores the
grey-out so it always pops; a covered wall is a flat beige slab in the same place; a camera and
a fine notice are small props. The district systems place them.

## Rooms: the doll's house (proposal, agreed direction 2026-11-15)

Eilam's rule: **the furniture says what the room is** (a home looks like a home), and **the level adds rooms' worth of furniture, dearer and more of it**. Colour is the second layer: blue homes, red fear, yellow shops, purple offices, stronger with level (the demo: https://claude.ai/artifact/6mCDkXaD3VemsUGao46qfC, source `art/tools/dollhouse-rooms.html`). The building is shown cut away from the front, camera high, floors tall enough to see into every room.

| Kind (`data/rooms.tres`) | Colour | Level 1 | Level 2 adds | Level 3 adds |
| --- | --- | --- | --- | --- |
| Family Flat, Row Flat | blue | bed, bedside table | sofa, table, rug, plant | bookcase, picture, standing lamp, big bed |
| Duplex, Common Room (advanced homes) | blue | as flat, two floors / a shared table and benches | more beds, a sofa | rich furnishings |
| Shop, Corner Shop, Market | yellow | counter, till, shelves | sign, display table with goods | glass case, awning, a customer |
| Stock Room | yellow | crates, a pallet | taller stacks | forklift or trolley |
| Desk Room | purple | one desk, chair, lamp | second desk, filing cabinets, plant | boss desk, rug, bookcase |
| Archive | purple | tall shelves of boxes | ladder, more rows | card index, reading table |
| Vault | purple | steel door, strongbox | stacked cash, second door | bank-vault wheel, guard |
| Training Room | purple | benches, whiteboard | lectern, stamp table | stage, banner |
| Guard Room | red | barrier, camera, bars | second camera, guard at a desk | gate, red bell, monitor wall |
| Laundry Room | teal (utility) | washers in a row | dryers, folding table | line of machines, soap crates |

**Where the models come from** (decision for Eilam, in this order of cost):
1. **Kenney Furniture Kit** (CC0, about 140 models in glTF): bed, double bed, sofa, tables, rug, lamps, bookcase, desk, chair, cabinets, plants, washer and dryer, shelves. It is flat-coloured, so it needs the same toon pass as everything else. Eilam downloads it (the cloud cannot reach kenney.nl) and drops the zip in the Drive folder.
2. **Meshy** for what the kit lacks, in our miniature style (the prompt is in the art book): shop counter with till, glass display case, shop awning, vault door and strongbox, security camera, barrier gate, guard desk, filing cabinets, crate stacks, stamp table, whiteboard, red-tape reel. About 12 models, one image each.
3. Nothing hand-made in Blender unless a model cannot be generated.

Budget: every room in a building shares models, so draw calls stay low by merging each room's furniture into one mesh when the building is opened. The planner is a close-up, so these models may be richer than street props.

**Open for the Designer:** the rooms have a `tier` only for homes today. Do shops, offices and fear rooms also have levels (upgrades), or is "level" a home-only idea? The table above assumes every kind can have three levels.

### The room designer and furniture (built 2026-11-15, game 0.27.0)
- In the game: F1, Room designer. 3D only (the front cut-away is gone). Room files are format 1 (JSON per room kind and level); the room files store unscaled sizes in metres.
- Numbers, all in `data/room_designer.tres`: `furniture_scale` 3.0 (Kenney pieces are about half true size; at 3.0 a desk is about 1.15 m wide), `snap` 0.25 m when placing or dragging (Shift = free), grid lines every 0.5 m on each floor (`grid_step`).
- Model sources and licences: Kenney Furniture Kit (CC0, in `assets/models/kenney_furniture/`); `art/kits/` holds KayKit Restaurant Bits and Quaternius House Interior (both CC0) and three CC-BY props (CCTV Camera, File Cabinet, Office Chair) in `office_pack_cc_by/`. Every CC-BY model that ships must be listed in `art/kits/CREDITS.md` and in the Credits screen (`data/title.tres`, `credits`). Never use the Gundam model from the Office Pack.
- Meshy props are paused (Eilam, 2026-11-15; Blender later). Approved so far: CCTV camera and barrier gate (version a), in the shared project files. Lesson: Meshy fakes floors, makes paper-thin shelves and cracks on flat panels; use it only for complex shapes and check every model close up from several sides. Still missing: cash register, display case, safe, shop counter (build in Blender).

## Realistic furniture (decided 2026-11-16, Eilam)

Eilam wants furniture more realistic than the flat Kenney kit, even at some cost in performance, because the game is tested as a Windows build on a modern PC, not in the browser.
- **Look:** saturated toy/dollhouse colours (stronger than Kenney), real materials (wood grain image, brushed steel, glass with a round profile, leather inlay), rounded edges (bevels), pieces built from several shapes rather than boxes. Plants are crossed alpha leaf cards, never lumps. Wall pictures are framed with a mat; goods sit on shelves and in display cases.
- **Modular where players build:** the shop counter is a kit on a 0.43 grid (end left, end right, straight, corner, register segment); display case, safe, shelf, filing cabinet, armchair, sofa, coffee table, chairs, stool, lamps, tall bookcase, rug, three pictures, clock, three plants. 26 pieces in `assets/models/artist_furniture/`, made by `tools/blender/build_furniture.py` (headless `bpy`, so any piece can be changed and rebuilt).
- **Budget per piece (proposal for the PC build, to confirm with the Programmer):** up to about 3,000 faces (the bookcase is the largest), one embedded 256 px texture, materials shared by colour. Weight today: 2.4 MB for all 26.
- **Replacing Kenney:** gradually, most seen first: shop counter and register (done), display case (done), sofa and armchair (done), beds, desks and chairs for the offices, kitchen run, washers and dryers, then the rest. Kenney stays for what has no replacement yet.
- **Open:** a few pieces still look simple (shelf goods, bin); wood is a flat tiled image, not a real photo.

### Furniture rules (from the Sims 4 and Paralives study, 2026-11-17; awaiting Eilam's approval)

Researched by the coordinator, adapted by the Artist. Tags: **S** = from a source (Sims 4 Marketplace creator guidelines, Maxis June 2017 dev update, Paralives Steam post and wiki), **P** = proposal. Where the Artist changed a rule, it says so.

**Shape**
1. Thin parts (legs, armrests, tops, handles) a bit thicker than real, **1.15-1.3x** (P; the study said 1.3-2x, cut because Eilam chose "more realistic" and the room view already draws pieces 3x).
2. The silhouette reads at thumbnail size from the game camera; drop detail under about 2 cm (P).
3. Every piece lives inside a per-type block: footprint, build volume, decoration slots; geometry never leaves the footprint (S).
4. No rotation in our game, so spend effort on front, top and one side; keep the back simple (P).

**Modelling**
5. Budget (P, from S: Sims 4 uses 800 tris per tile): 800-1,500 tris per tile of footprint, up to 3,000 for a hero piece, 150-400 for clutter.
6. Bevel every visible hard edge, 1-2 segments, a little wider than real (P).
7. Origin centred on the footprint, bottom at Y=0; wall objects: bottom middle at the back; merged vertices, outward normals, scale applied (S).
8. Footprints in whole or half cells, real metres (S: Sims snap to full, half and quarter tiles).
9. One level of detail; a second (about 50%) only above 2,000 tris (P).
10. Named empty nodes as decoration slots on tables, shelves, desks and sills (S: small, medium, large slots; P: empties in glTF). Needs the Programmer.

**UV**
11. One texel density across the catalogue: **256 px per metre**, 512 px for hero pieces (P, from S: Sims 4 about 256 px per tile). A 2 m sofa gets 512 px, a mug 128 px.
12. One unique, non-overlapping 0-1 UV set per piece so AO can be baked; mirror only hidden parts (P).
13. UV islands grouped by material zone (cushions, legs, top, frame), **at most 4 zones** (S: Paralives recolours per part). Artist change: a zone is its own Godot surface and material, so it can be swapped at runtime without a mask shader; the Programmer confirms this.
14. Leaf cards share one plant atlas (P).

**Texture and material**
15. Diffuse, a normal map from bevels only, packed roughness/metal at half size (S: Sims uses diffuse, normal, quarter-size specular).
16. Soft baked AO at 50-70% in the albedo (P).
17. Wood grain and weave scaled up slightly, no photo noise (P; the study said "simplified", the Artist keeps real materials because of the realistic decision).
18. Saturated mid-values, no pure black or white; wear is only a slight lightening of edges (P, matches the saturated decision).
19. Zones that change colour are painted neutral grey at 60-70% value and tinted; **wood zones swap the texture instead of tinting** (Artist change: tinting a real wood image looks muddy).

**Colour and sets**
20. Every colour and pattern variant is fixed with exact values before modelling (S: Maxis).
21. One global palette: about 6 woods, 4 metals, 12-16 fabric and paint colours; 6-10 swatches per piece, always including white, black, light wood and dark wood (P). Reason (S): the top Sims 4 complaint is wood tones that do not match across sets.

**Catalogue**
22. Design in sets (seat, table, storage, light, textile, wall piece) that share the palette (P).
23. Clutter is the long tail of the fun (books, mugs, plants, frames, cushions, rugs, lamps): aim for 2 clutter pieces per furniture piece (P).
24. Never block a placement; reward with snap and sound (S: Unpacking's pillars are contemplation, discovery, expression, no fail states).
25. No free resize; 2-3 size variants instead (P).

**Upholstery recipe (tried on the pink sofa, 2026-11-17).** A flat colour with a faint weave reads as plastic. Every upholstered piece gets: (1) a 512 px twill weave (diagonal ribs about 9 px, a second finer cross-weave, only a faint slub, and no cloudy colour variation: blotches on the cushion tops draw the eye at game distance), with a matching roughness map (0.65-1.0, rougher in the ribs) and a normal map at strength about 0.45; (2) real tufting where there are buttons: a gridded front face (about 20 cuts), puffed in the middle, each button pulled in with a smooth pit (depth about 0.018, sigma about 0.019 in raw units; deeper pits become dark spots that pull the eye) and soft valleys (depth 0.008) between neighbouring buttons, faded to zero at the cushion edge so no crease shows; (3) ambient occlusion in vertex colour (`Col`, multiplied into the base colour, at most 12% darker) in pits and valleys; every other mesh of the piece gets a white `Col` so the material works; (4) a welt (a 5-sided tube, tube radius 3 mm, 5 points per corner) along the top and front edges of every cushion, sitting just inside the bevel; (5) bevels of 5 segments. In Blender the material also has Sheen (weight 0.7, rough 0.45, pinkish tint), but the glTF importer in Godot drops it. What survives in Godot Compatibility: albedo, normal, roughness, vertex colour as albedo, shadows. What does not: sheen. A soft rim light (`rim` 0.22, `rim_tint` 0.6) on the material in Godot does work in Compatibility and fakes the fuzz, but it must be set in code (the art style pass), not in the file. Cost: the sofa is 3,536 faces (grids of 18 cuts on the backrests, pillows decimated to 8%), still 18% over the 3,000 hero budget. Test lighting that suits it in Godot Compatibility (tried 2026-11-17, not yet in the game): sun 0.24, flat warm ambient 0.36, a faint upward bounce light, contrast 0.9, saturation 0.92; a sky as ambient source ignores its energy in Compatibility. Script: `/mnt/project-files/art/sofa-pink/pink_material.py` (not in the repo).

**Soft parts and cloth simulation (tried 2026-11-17, not adopted).** A Blender cloth sim (subdivided box, pressure, dropped on the seat with collision, baked) gives real fabric wrinkles, but headless it is hard to control: the cushion slid off, fell through the colliders, or pinched against the arm, and it took many parameter runs per cushion. Inflating without collision gave a blocky pillow. Until a tuned setup exists, soft parts are built as rounded boxes with a few pleats, and heavily soft pieces should come from a bought pack. Script: `/mnt/project-files/art/sofa-pink/pink_cloth.py` (not in the repo).

**From a photo to a piece:** pick the type and its block; sketch front, side and top over the block with the thickness exaggerated; model, bevel, check the budget; set origin, scale and slot empties; unwrap by zone at the fixed density; bake AO, paint grey albedo; assign palette swatches; check in the game at the game camera beside three existing pieces; render the thumbnail.

**Artist's stance on the tension (stylised Sims vs "more realistic"):** the pipeline rules (3, 7, 8, 10-13, 20-25) apply in full because they make furniture mixable and recolourable. The shape and surface rules (1, 17) are applied in a milder form. A bought pack such as the ithappy one can be judged by the same yardstick: it passes on budget and footprint, but its single palette texture cannot be recoloured by zone, so each piece used needs a UV and material pass. The rules do not make the pack unnecessary: they let the Artist make hero pieces, while a pack gives volume.

## Furniture checklist (every piece, before Eilam sees it; Eilam 2026-11-18)

What the sofa rounds taught us, as one list. Each item is checked in a Godot screenshot, not in
Blender.

1. **Real size and origin.** Model at real-world size (the reference's own measurements). The
   origin sits at the bottom of the legs and the leg tips touch y = 0. Legs are short and sunk a
   little into the frame, never loose pieces with a gap.
2. **Contact.** Dark AO where the legs meet the floor and the frame, and under the seat. Without it
   the piece floats.
3. **Cushions are pillows, not boxes.** Puffy in the middle, the edges pinched to the seam line, thin
   corners; never one even bevel. A slight sag where people sit, a small random difference in shape
   and angle between cushions, cushions leaning on each other and overhanging the frame a little,
   piping or a seam where the reference has one.
4. **Tufting** (where there are buttons): a 1-2 cm dent round each button with a soft falloff and
   dark AO inside; the fabric puffs between buttons; 3-6 creases per button in the normal map, not
   in geometry; small recessed buttons close to the fabric colour.
5. **Fabric.** High roughness, a soft rim or sheen at the edges, a fine fibre or rib normal map
   (corduroy ribs follow each panel's direction).
6. **Materials baked.** Bake to albedo, normal, roughness and AO before the glTF export (Godot drops
   Blender's procedural nodes and sheen). Export with modifiers applied and smooth normals. Unshaded
   test: shown with no light, the albedo has no painted shadows or highlights (de-light it if it
   does, typical of AI textures); if it is clean but still looks heavy, lower the AO and normal
   strength.
7. **Judged in the fixed Godot scene**: the same HDRI as the sky, AgX tonemap, matched exposure, the
   Compatibility renderer. Blender renders are not shown as results.
8. **Budget.** A few thousand triangles (large detailed 6-8k, normal 3k, small 500-900).
9. **Soft upholstery starts from TRELLIS**, not from scripted primitives: the corduroy sofa (10
   scripted rounds, binned 2026-11-17) showed code does not reach photo quality on soft furniture.
   Eilam makes the image and the TRELLIS model; the Artist cleans, reduces and applies 1-8.

## Eilam's furniture set (2026-12-22, in the Room Designer since that night)

Sixteen pieces Eilam made (Google image, then TRELLIS), reduced by the protocol below with his shapes and
textures kept, in `assets/models/artist_furniture/` with an icon and a placement file each. Eilam
approved the set for the game on 2026-12-23.

| Piece | Triangles | Real size, metres (wide x deep x high) |
| --- | --- | --- |
| `armchair_cream` | 6,000 | 0.95 x 0.86 x 0.82 |
| `armchair_red` | 6,000 | 0.63 x 0.67 x 1.04 |
| `bed_boucle` | 6,000 | 1.78 x 2.15 x 1.13 |
| `bed_carved` | 8,000 | 1.90 x 2.15 x 1.79 |
| `chair_oak` | 3,000 | 0.50 x 0.54 x 0.82 |
| `dresser_carved` | 6,000 | 1.15 x 0.61 x 1.13 |
| `dresser_rustic` | 8,000 | 1.30 x 0.74 x 1.04 |
| `fridge` | 3,000 | 0.80 x 0.81 x 1.74 |
| `lamp_thimble` | 3,000 | 0.86 x 0.68 x 1.44 |
| `nightstand` | 3,000 | 0.52 x 0.45 x 0.60 |
| `plant_monstera` | 1,999 | 1.17 x 1.20 x 0.94 |
| `plant_thimble` | 3,000 | 0.76 x 0.40 x 0.94 |
| `sofa_mustard` | 6,000 | 2.05 x 0.91 x 0.92 |
| `sofa_navy` | 6,000 | 1.85 x 1.07 x 1.02 |
| `table_marble` | 3,000 | 0.94 x 0.95 x 0.84 |
| `vase_blue` | 3,000 | 0.24 x 0.24 x 0.43 |

- **Files are at true size; the room draws them at 1.5** (`scale` in each `.place.json`). The room designer's
  world is a doll's house about one and a half times true size: a Kenney fridge stands 2.76 m there and a
  chair 1.41 m. At 1.0 these pieces looked like children's furniture beside them. This replaces the
  "real-size models use 1" note of the placement plan. In the trial's rooms the numbers are smaller, see
  "Proportions, wallpapers and floors".
- **Footprints** are whole 0.5 m squares; up to 15 cm may hang over the edge. A plant takes the squares of
  its pot, its leaves may hang over a neighbour.
- **Textures** are 1024 px for large pieces and 512 for small ones, colour (with crevice darkening painted in)
  and normal only, no metal.
- **Marble table, repaired (2026-12-22):** its top came out of TRELLIS as a pillow and its metal foot as pale
  paint. The top is pressed flat and thin and the foot painted brass; the marble is Eilam's own.
- **Known weak spot:** the leaves of the small plant are thick.
- **One family to a room:** a flat Kenney piece beside these reads as from another game. In the catalogue the
  set gets a group of its own, "handmade"; the Kenney pieces stay, so rooms made with them still open.
- **Level 1 rooms** made with this set only: the Family Flat and the Row Flat are in the game; the Tall Family
  Flat waits for Eilam in the project files, `art/furniture-set/`, as it replaces an older design. The game looks
  into a room straight from the front, a little from above: the back wall and the first two metres of floor show.
  What the set lacked is in the next section.
- **Left out:** the wicker lamp (his model has a gap down one side, it needs a new TRELLIS run), the burlap
  sofa (replaced by the mustard one in his own test room), the corduroy sofa (he dropped it).
- **Rebuild a piece:** `tools/blender/reduce_furniture.py` (original to light model), then
  `tools/blender/finish_furniture.py` (size, icon, placement file). The originals stay in the project
  files, `art/trellis-02` to `08`, `art/batch2`, `art/bed-boucle` and `art/plant`.
- **AI disclosure (Steam):** all sixteen are image-to-3D models.

### Thirteen built pieces (2026-12-23, waiting for Eilam's eye)

Shops, offices and utility rooms had no furniture in this look, so the Artist built it in Blender from
code: `mail_cabinet`, `desk_oak`, `counter_shop`, `bed_metal`, `chair_barber`, `door_practice` (Rep Center),
`board_secret` (Secret Office), `washer_front`, `shelf_goods_wood`, `shelf_files`, `rack_clothes`,
`barrier_guard`, `desk_screens`. Models, icons, placement files, pictures and the catalogue patch are in the project files,
`art/furniture-set/new-pieces/`, until he has seen them.

- **How:** `tools/blender/craft_pieces.py` and `craft_pieces2.py` build them with `craft_kit.py`: plain solid parts
  with cut edges, then wood, brushed paint, wool, cork and paper made in Blender and baked into one colour and one
  normal picture of 1024 px. `finish_furniture.py` does the rest. 1,000 to 7,000 triangles, no AI in the models.
- **When to build and when to ask Eilam for a model:** hard things made of boards, tubes and boxes are built and
  sit well beside his. Soft or carved things (sofas, armchairs, ornaments) still come from him.
- **What made them fit the set:** quiet wood (fine fibres, only a hint of arches; strong stripes read as a cartoon),
  dulled reds and creams (the room's light brightens them), dark in the crevices, paint rubbed off at the edges.
- **Design for the front:** the game looks straight into the room. Clothes hung edge-on read as carrots from there;
  turned a little to the front they read as coats.
- The `mojulo` 3D tool was tried first on the mail cabinet: exact shapes, but one flat colour a part and no surface.

### Sculpted pieces (2026-12-23, in the trial build only, waiting for Eilam's eye)

Eilam did not like the built pieces above ("the objects don't look good, build them with mesh modelling"): boards and
tubes read as plastic beside the TRELLIS set. The bed, the desk and the barber's chair were made again, and nine new
pieces the same way: `stove_iron`, `shelf_kitchen`, `clock_wall`, `tea_set`, `radio_old`, `suitcases`, `lamp_table`,
`rug_rag`, `stairs_flight`. The rest of the thirteen and twelve wait for a yes on these three.

- **How:** `tools/blender/sculpt_pieces.py <piece> <outdir>`, with `sculpt_kit.py`. A heavy model of curved parts (turned
  legs, bent bars, mouldings, scrolls, buttoned cushions); all parts of one material melt into one skin; blankets and
  pillows are simulated cloth; then a light mesh of 3,000 to 8,000 triangles with colour and normals baked onto it.
  `finish_furniture.py` does the rest (`"scale"` and `"grid": 0.25` in its settings for these rooms). No AI in the models.
- **What makes them belong beside Eilam's:** an old-fashioned, curved outline; posts clearly thicker than bars; joints
  nearly black, edges rubbed pale; a few separate dents, never an even wobble (that reads as melted); grain along each
  part; one deep fold in cloth instead of many small ones.
- **For the walls** (senior artist): `picture_oval`, `picture_landscape_gilt`, `rack_coats`. Pictures hang larger than
  life (scale 1.5 to 1.7), or they are a brown dot in the planner. The coats are in the Barber Shop only: hanging clothes
  are the sign of the Clothing Shop.
- **Still better from TRELLIS:** soft upholstery and rich carving.
- **The people of the planner** are painted clothes pegs, `tools/blender/peg_people.py`: one sheet of pictures, eight people
  plain, with the hat of level 2, and as the old tenants, and a dashed one for somebody missing.

### Rooms that say what they are (2026-12-23, in the trial build only, waiting for Eilam's eye)

Sixteen finished rooms for the trial of the new economy, with Eilam's set, the thirteen pieces above and twelve
more made for them (`tools/blender/craft_pieces3.py`): `parcel_pile`, `mirror_barber`, `typewriter`, `paper_stack`, `mannequin`,
`board_lesson`, `shelf_paper`, `clothesline`, `can_giant`, `table_disguise`, `press_stamp`, `booth_guard`. Everything is in the project files,
`art/furniture-set/trial-rooms/`.

- **The size to judge at:** in the planner one place of a room is about 125 by 100 pixels, with a label over its
  top right corner. Judge a room at that size, not in a big picture.
- **One big thing per room says its name:** the red door and the chalk lesson for the Rep Center, a giant pencil for
  the Stationery Shop, a waist-high tomato tin for the Corner Shop. Small goods on a shelf are a blur at this size;
  without the big thing people saw "a shop" and not which.
- **A bed for everybody who lives there** (a double bed is two), so the number of residents can be counted.
- **A sign belongs to one kind of room.** The clothes rack stood in four rooms and stopped meaning anything; now it
  is in the Clothing Shop only, and the Secret Office has a table of false moustaches.
- Tested by showing the rooms, unnamed and shuffled, to a fresh reviewer, twice. Not a fully blind test: the reviewer
  had the project's notes, which name some of the room kinds. After the tomato tin the Corner Shop is read at once; the
  Guard Room (booth, cap, barrier) is still a guess.

### The special plot's sixteen pieces (2026-12-24, in the trial build only, waiting for Eilam's eye)

Every building of the special plot (GDD, Eilam's own design) is a household thing as large as a house: a department
store of gift boxes, a clinic in a first-aid box, a library of five books, hot tubs that are teacups. Models, pictures
and the hookup are in the project files, `art/plot-pieces/`.

- **How:** `tools/blender/plot_pieces.py <piece> <outdir>`, with `craft_kit.py`: plain solid parts, 700 to 2,700
  triangles, one picture of 512 px with no normal map (nothing finer shows from the city's camera).
- **Say it with the outline.** From above at 45 degrees, only the silhouette and two or three big areas of colour
  arrive. The ice cream tub, books and gift boxes were named at once by a reviewer who had seen nothing else. What
  failed had small things on a flat sheet; it got one large thing instead (one fat duck in a pie dish, four thick
  plasters, eight big plants for sixteen).
- **A household thing in every piece.** The ball court had none and was only a court until it lay on a clipboard.
- **Few, large windows,** never on a ribbon or a book's spine: they are for the size, and they hide what the thing is.
- **Darker than it should be:** the city's sun burns pale colours to white, so the pictures are baked at 0.72 of their
  brightness (`TONE`). Judge them in the game, not in Blender.
- **Water is blue and nothing else is** beside it; the fountain's tiers are white china for that reason.

### The Shrine, its house and the yawn (2026-12-24, in the trial build only, waiting for Eilam's eye)

The god's room in the second district: a home-made shrine by neighbours who don't quite know what a god looks like.
Models, pictures and the numbers for the game are in the project files, `art/shrine/`.

- **The statue** is a hand of tins, painted gold but for the little finger, on an upturned washtub, with an umbrella for
  a halo. A fist without faith; it opens in four steps, and the candles and the bulbs light with it.
- **What tells the story** is the failed gods upstairs (a mop, a teapot, a boot, each with a tag NO) and the child's
  drawing "LIKE THIS" over the workbench. An outsider read the whole joke from one picture.
- **Lavender is the god's colour**: the umbrella, this one wallpaper, the stripes of the candles, the stamps, the yawn.
  Nothing else in the city or the rooms uses it.
- **States as pictures:** a room that changes is several room files in which only the changing pieces differ. What lights
  up is a small model of plain colour over the dull one, so nothing is built or loaded twice.
- **The house** is an old chest of drawers with four drawers for four floors; they slide out when the Shrine is at work.
  Lit windows are amber without glow, because glowing yellow burns to white in the city's sun; only bulbs glow.
- **To be read from far out** a thing needs one bold shape on a plain disc. The statue itself on the roof was a purple
  blur; the same hand cut out of cardboard is read at once.
- **How:** `tools/blender/shrine_pieces.py` (the room, sculpted) and `shrine_house.py` (house, letters, moon and sign, in
  the manner of the special plot's pieces, files of several nodes with one picture).

### What hangs under the windows (2026-12-24, in the trial build only, waiting for Eilam's eye)

Eilam's idea: flower boxes, air conditioners and cameras, hung by the player with one sweep of the hand. Models and
numbers are in the project files, `art/sills/`; `tools/blender/window_things.py` builds them.

- **By the hundred:** 220 to 420 triangles each and one picture of 256 px for all of them. Every part has as few sides as
  it can, and nothing is rounded.
- **One bold sign each:** a row of paper flowers, a round fan, a white eye. A plain dark lens vanished on the wall; the
  doll's eye is read from across the street and is funnier.
- **Beware of stripes:** a yellow label on the black film tin made a front full of bees.
- **Two sorts of flower box** in turns, or a full front looks printed.
- **Open sheets** (petals, leaves) must show their face to the street: Blender draws both sides, the game only one.

### What a block becomes, free or taken (2026-12-25, in the trial build only, waiting for Eilam's eye)

Eilam's idea: the street itself shows how a block was won. Models, sizes and pictures are in the project files,
`art/city-becomes/`; `tools/blender/street_things.py` and `chalk_drawings.py` build them.

- **Free is household and untidy:** a thread reel and corks for a cafe, washing across the street, chalk on the road, a
  band on a gramophone record. **Taken is polished and always the same few things** (the glove, the gold stamp, the queue),
  and only their size and number grow, until it is too much.
- **The glove with a raised finger:** the thumb stands well out at half its reach. Folded, the gesture is rude; all the way
  out it is an L. The back has three seams and a hem. The same holds for the glove drawn in chalk.
- **White isn't white in the sun:** a statue is painted at 0.62 of its brightness, or it loses its fingers. Chalk is one
  step stronger than looks right on paper.
- **Pale things need a dark or coloured foot** (thread, egg cup, ribbon in the god's lavender): the pavement is as pale.
- **No yellow line for the queue:** gold tape already means "yours". Ink footprints and velvet ropes instead.
- **What tells from above** is the thing lying flat: the record says music before anybody sees the band.

### Proportions, wallpapers and floors (2026-12-23, in the trial build only, waiting for Eilam's eye)

Eilam: the room builder looked badly out of proportion, and they want wallpapers and floors to choose from.

- **What was off:** furniture stands at 1.5 times life size, so a floor of 3.2 m was a ceiling of 2.13 m; a person was
  73 cm tall beside it; the stairs had seven giant steps; a bare room had nothing that tells the size.
- **The sizes now (scale D, picked by Eilam 2026-12-23, who asked to cheat it further so more fits in):** a floor is
  3.2 m high, a room 3.5 m deep, the grid 0.25 m, a person 0.62 of the floor. Every piece has its own scale, 1.15 to 1.4:
  beds, tables and desks shrink more than chairs, shelves and small things. The camera is a long lens almost from the
  front (fov 16, turned 0.30, down 0.20 radians). The skirting board stays on the floor and the paper is cut at the top.
- **What did not work:** raising the floor to 4.0 m around the same furniture. It made a bare hall; low rooms with tall
  people right beside the furniture read as a doll's house.
- **A full room:** pieces stand against a wall or touch each other, something hangs on the wall, something stands on
  every table, and the front 0.7 m stays free for the people. The layouts are in the project files,
  `art/scale-2026-12-23/handover/` (`README.md` there has every number).
- **The set:** eight papers and six floors, drawn by `tools/room_finishes.py` as printed craft paper, painted card and
  veneer, in the project files at `art/room-finishes/`. A paper is a picture of one whole bay (4 x 4 m), a floor 2 x 2 m.
- **Pattern sizes that work** (room metres): stripes 25 cm with little between the two colours, checks 33 cm, big flowers
  33 cm across. Larger ones shout over the furniture. The thin green bed needs a paper that isn't green or mint.
- **The room kind's colour** stays on the cut front edges, whatever the paper.

## Models from Eilam and from photos: the low-poly protocol (tested 2026-11-17)

Two cases. **A photo only**: image-to-3D (Meshy, one run, `should_remesh: false`, shape only),
then the steps below with our own fabric on the high-poly (see the upholstery recipe above;
the full photo steps are in `/mnt/project-files/art/PHOTO-TO-MODEL-PROTOCOL.md`).
**A ready model** (a ~95,000-triangle GLB with its own textures): keep its look and textures,
and only reduce it. Judge every result in Godot (Compatibility, warm light) beside the original.

1. Look first: delete junk parts (a floor slab came inside one sofa: split into loose parts,
   remove the flat ones).
2. Pick the method by what the object is built like:

| Object | Examples | Method | Budget |
| --- | --- | --- | --- |
| Hard and simple | fridge, side table, sofa, wooden chair | plain Decimate (UV-delimited), keeps the original UVs and textures | 3,000 |
| Hard and simple, tiny budget | same | clean method (below) | 500 |
| Soft and round | armchair, soft bed | clean method | 500 to 3,500 |
| Layered or recessed | carved dresser, duvet in layers | clean method, finer voxels, with the cage | 1,500 or more |
| Thin and open (ropes, wicker) | rattan lamp | alpha shell: a lathe shell of about 900 triangles with a baked colour + alpha texture (misses are transparent, glTF `MASK` 0.5), plus the bulb and base as a small normal mesh | about 1,400 |
| Leaves | monstera | plain Decimate keeps UV and alpha texture | 2,000 |

   Since 2026-12-22 the clean method has a sealed version, `tools/blender/reduce_furniture.py`: it thickens the
   thin TRELLIS skin inward before the remesh, bakes the crevice darkening and tames burnt-out whites. It beat
   every older result on the same models (fridge, sofa, chair, bed, armchair), also on hard objects, so use it
   first and plain Decimate only for leaves.
3. **The clean method**: voxel remesh the original (size = longest side / 220, finer = 450 for
   layers), Decimate to the budget, Smart UV, then bake normal and colour from the original at
   2048 with a **cage** (the low mesh pushed out by about longest side / 120, rays 2.5 times
   that), export 1024 WebP.
4. Tested and rejected, do not repeat: Shrinkwrap after decimating (snaps points to the wrong
   layer and makes spikes and blotches), QuadriFlow retopology (collapses layered models),
   curvature-weighted Decimate (breaks the drawers and leaves black patches), plain Decimate
   below about 3,000 on a soft model (ragged), a Smart UV on a ragged mesh (shards).
5. Show one picture: original beside reduced, same camera, in Godot. Say what is different.

## Facade styles (catalog, first four: New York)

Source: Eilam's reference photos (Wikimedia Commons, CC BY-SA: reference only, never in the game),
cards drafted by the researcher thread and checked here against the Cratial kit. The Designer turns
this into procedural rules. Later styles: federal, cast-iron, beaux-arts, art-deco, taxpayer,
modern-glass, plus Chicago, Philadelphia and Los Angeles.

**What they share (the main finding):** a building does not read as a "cube with windows" because of
three things. (1) Base, middle and top are different: a ground floor that is not the same as the
floors above, and a top that ends with a cornice or a crown. (2) A strict window rhythm that is
broken on purpose in one place (a bay window, a stoop, a shopfront, an entrance). (3) One main
material with edge details (lintels, cornice, corner) in a second colour. Rows repeat one silhouette
and vary the details (colour, hoods, bays). Street furniture on the facade (fire escapes, awnings,
air conditioners, signs) does as much for the look as the wall itself.

| | Brownstone | Tenement | Prewar apartment | Projects |
| --- | --- | --- | --- | --- |
| Floors | 3-4 + raised basement | 5-6 | 9-16 | 6-8 slabs, 13-25 towers |
| Width | 2 bays (about 8 m), in rows | 2-3 bays per lot, corners wider | 4-5 bays, corner buildings | free slab, cross or Y plan |
| Base / middle / top | stoop to parlor floor / identical floors / heavy bracketed cornice | shopfront / identical floors / sheet-metal cornice | rusticated stone base with canopy / brick middle / decorated top floors | none, plain on purpose |
| Material, colour | brown sandstone, some brick | red-orange brick, strong shopfront colours | beige brick, light stone base and top | red-brown brick only |
| Window rhythm | tall, aligned, parlor floor tallest, bay window | dense even grid, light sills and lintels | even grid, pairs, small balconies | small, even, no frames |
| Signature | stoop, iron railing, bay | fire escapes, shop awnings, AC units | canopy, belt courses, corner tower | repeated buildings on lawns |
| Roof | flat, hidden | flat, parapet, water tank | flat, penthouse, water tank | flat, mechanical box |
| Fit | middle to upper, quiet | poor to mixed, dense (Slums) | rich, by parks and river | poor, city edge |

**Buildable from the Cratial kit (4 m bay, 3 m floor):**

- Have: flat, rectangular-window and arched-window walls, corners, bay-window walls (outcrops
  left, right, centre), main and service doors, trim strips, roof edges, fire-escape platform
  and stairway, brick colours (dark, red, tan), trim colours (white, brown, green).
- Missing, to model as small extra modules (cheap, a few hundred faces each): stoop with railing,
  bracketed cornice, shopfront with awning, entrance canopy, balustrade, rusticated stone base
  (can be a texture swap on the ground-floor wall), air conditioner (already Meshy).
- To test: the kit has one window per 4 m bay, but a real tenement has about two. Check whether
  the wider wall and window variants carry two, otherwise halve the bay with a narrow module.
- Order of value for the Slums: tenement first (fire escapes, shopfront, brick), then projects
  (easiest: one tower or slab, rotated), then brownstone, then prewar for the rich districts.

Projects are laid out at block level (free-standing in a superblock with lawns and paths), unlike
the other three, which sit on the street line in rows; that is a layout rule, not a building rule.

## Facade rules (from the reference photos, tested in the Facade Lab)
Windows follow rules, not dice. Lab: https://claude.ai/artifact/Vn8t5saorTDnzZgoErVpwM (source `/mnt/project-files/art/tools/facade-lab.html`).
- **One dominant window per building** (tenement: plain or tall; brownstone: tall, taller on the parlor floor; prewar: plain or square). The top floor may switch to arched.
- **Column groups = apartments.** Tenement windows come in pairs. Air conditioners and curtains belong to a column group and repeat up its floors, never per single window.
- **Renovation by column.** One or two whole columns get a large modern window with a dark frame and no sill.
- **Wildness (0-1), one meter per scene.** Raises renovated columns, boarded windows, graffiti on shop shutters and grime streaks; also widens the per-building floor-height scale (up to 12%), so neighbours' floor lines do not line up.
- **Seen in 3D (Google Earth, 12 shots, reference only, on Eilam's PC under `claude\refs\3d`):** tenement: jagged roofline with water tanks, bare brick side walls with an air-shaft notch, a shop on almost every ground floor. Brownstone: front depth from stoop and yard, rear extensions with gardens. Prewar: E, H and U plans around courtyards, setbacks, busy rooftops. Projects: cross and Y towers turned off the street grid, no street wall, no shops.
- **In the lab so far:** shop awnings, air-shaft strip on tenement side walls, roof clutter when wildness is high.
- **Massing varies with the seed:** floors, width, depth (14-18 m), colour, a front courtyard notch (cut into a U), a lower rear extension, roof bulkheads, shop awnings. Projects pick a slab, a cross or a Y plan, turned a little off the street grid.
- **Cornice rule.** A cornice may only sit on an *anchor*: the exposed top edge of a street-facing wall, with sky or a setback above it. It is never on a side or back wall. When the top floor steps back, the cornice drops to the full wall below and the recessed floor gets only a thin band or parapet, so it never floats. The "cornice kept" meter (0-1) decides per building and per anchor: intact, partly lost (a shorter run), or stripped to a parapet or nothing. The profile (bracketed, band, heavy, parapet) is picked per building from a list per style. Projects get no cornice. Still to add: one run across neighbours of the same height, and a base band on prewar buildings.
- **Still to add:** continuous sill bands (brownstone, prewar), a fixed fire-escape column, roofs that differ between neighbours, side walls and courtyards, signs.

## Adding a floor: the animation (approved by Eilam 2026-11-18, for the Programmer)

Reference: the Artist's prototype, version 14, page https://claude.ai/artifact/5q5PyP7DuDdNr9sQH9xmqi
(close and far camera). Source in the project files: `art/craft-anim/godot/main.gd` (`--anim`),
video `art/craft-anim/out/anim14.mp4`. Reached after 14 versions and seven review rounds. Eilam's
rejections are binding: nothing falls or flies in from nowhere, no hand, no scaffold, no big slabs,
no pieces passing through each other, no jitter, no stamp or price on the building (that is the UI
designer's), and do not smooth it into an even lift (version 12 "felt less alive").

The idea: the building itself grows. It squats, the roof is pushed up and the new floor comes out
of the seam under it, overshoots, hangs, lands, bounces once. The whole thing is 1.1 s.

Motion is stepped on twos: 12 poses a second, each held 2 frames (`floor(t * 12) / 12`). Times from
the click (t = 0). "Roof" is the roof's height as a share of one floor (0 = old roof, 1 = new).
"Squash" scales the building's height about its feet; its width and depth scale by
`1 + (1 - squash) * 0.6` about its middle, so it bulges when it squashes and thins when it stretches.

| t (s) | roof | squash | what happens |
| --- | --- | --- | --- |
| 0.000 | 0 | 1.00 | rest |
| 0.083 | 0 | 0.975 | squat starts |
| 0.167 | 0 | 0.955 | deeper; shudder: whole building 0.05 m sideways, alternating each pose |
| 0.250 | 0 | 0.945 | deepest, shudder |
| 0.333 | 0.40 | 1.07 | burst: stretched tall and thin; puffs come out of the seam; flag cloth bends down |
| 0.417 | 0.90 | 1.05 | papers thrown from under the roof |
| 0.500 | 1.10 | 1.00 | over its mark, hangs |
| 0.583 | 1.08 | 1.00 | still hanging |
| 0.667 | 0.97 | 0.975 | lands: contact squash, camera dips 0.12 m for this one pose only, brick flecks and crumbs |
| 0.750 | 1.00 | 1.00 | rest; the new floor's windows light one by one, 0.04 s apart, left to right |
| 1.100 | | | everything still; done |

Between keys the values change linearly (the poses land on the keys). Never dip the roof below 0.97
after the landing: a deeper settle reads as the floor collapsing.

Effects (all look like craft material, hard edges, no smoke):
- Puffs: 6 off-white felt balls (#F0E8D9), alpha-cut, uneven sizes (two about 2 m, the rest
  0.7-1.1 m), bunched at the two ends of the seam between the old top and the new floor, not in a
  row. They move 0.35 m outward and a little down over 3 poses, then shrink to nothing over 2.
- Papers: 3 form sheets (0.8 x 1.0 m) from the roof's two ends, thrown sideways (4.5-6.5 m/s), up
  (3-4 m/s) and slightly forward; they tumble, a new angle each pose, and land flat on the
  neighbours' roofs and stay. They never fade in mid-air.
- Flecks: 8 small brick and mortar chips (0.1-0.17 m) and 4 crumbs from the seam at the landing,
  gone in about half a second.
- Flag on the roof (a building of yours): the cloth bends with the roof's speed (down on the way
  up, a little up on the overshoot), then one small whip after the landing.
- Window lights: warm (1.0, 0.8, 0.48), a little brighter as each comes on, then steady.
- Scale puffs and papers up with camera distance (the prototype uses distance / 32, never below 1);
  at the game's far zoom they need about 1.5 times that.

For the game (from the reviewers; the prototype cannot show these):
- A click during the animation starts the next floor's squat at once; it never queues. Only the
  newest burst of papers and puffs plays.
- Vary each play a little: 2-4 papers, their directions, puff sizes +-20%, overshoot 1.06-1.10.
- The game keeps running; nothing pauses.
- Today `DecreeLooks.grow` stretches the building's mesh over `grow_time` (2.5 s) with an
  ease-out-back. The table above can drive the same stretch (roof share to mesh height) as a first
  step. The full look reveals the new floor under a roof that is pushed up: the prototype cuts the
  new walls with a clip-plane uniform in the building shader (`clip`, discard above it) and moves
  the roof as its own piece.
- Sound is not designed yet (proposal: a creak on the squat, a cardboard pop on the burst, a paper
  rustle).

## Assets in use (and rules)

- Kenney modular buildings (CC0) for facades, merged per building by `building_visual.gd`.
- Meshy props in `assets/models/meshy/`, 512 px JPEG textures, matte, scaled in metres, base at
  y = 0. AI-generated: keep the list for Steam's AI disclosure.
- Cratial Stylized Modular Apartment Kit (bought 2026-11-01) is the next building set, see
  the pipeline below.
- Everything shown with MultiMesh or a shared mesh and material; no per-instance materials.

### Slums: first asset list, in priority order

1. Abandoned and patched low-rise facades (use Kenney now, Cratial later), with boarded windows. *Have it.*
2. Laundry line, fire escape, dumpster, trash bags, water tank. *Have them.*
3. Peeling-paint colour variants of the facades (palette work only, no new models).
4. Graffiti/poster decals on ground floors (new, cheap).
5. Homeless archetype props: shopping cart, blanket, barrel fire (new).
6. Cult headquarters: the multi-purpose core building with a hand statue and banner. *Mostly have it.*
7. Street clutter: puddles, cracked sidewalk decals, stray cats (new).

## How we work

- **Quick experiment, then a picture.** Eilam decides by looking. For any art question the Artist
  makes the cheapest test that answers it (one building, one street, one render), sends the picture
  with a clear recommendation, and does not write long reports. Token cost is part of the brief.
- **Honest objection first.** If a direction is weak, too costly or hurts the look, say so plainly
  and offer an alternative. Eilam decides.
- Concept sheets and comparison renders go in the project's shared folder under `art/`.

## Decisions

- 2026-12-22 (coordinator, for the night Eilam handed him approvals): the craft miniature is the **working
  direction** for new art, awaiting Eilam's final word. If he adopts it, the Cratial facade plan below is
  dropped.
- 2026-11-11: **Building look = simplified Cratial modules** (decimated by about half, clean UV per
  module, one 1024 px atlas, one merged mesh per building). Tested against Kenney as it is, and
  Kenney's shapes with Cratial brick (`art/compare-*.png`): the brick-only hybrid loses the trim
  and window frames that make the miniature read, so it is dropped. Kenney stays only where a
  district has no Cratial modules yet. Licence for shipping the models still to be checked.

## Cratial kit pipeline

Source (Eilam's Google Drive folder, link-shared, not committed to the repo because of size):
https://drive.google.com/drive/folders/1NP4JkBa8uaWG2b9tQObL27SoMHdWWg22
Remote Control on his PC is no longer needed: the files download straight from Drive.

Inventory (checked 2026-11-11, Blender 3.6 file):

- `Modular_Apartment_Kit.blend` (519 MB) and `Textures_Modular_Apartment.zip` (917 MB, TGA at
  1024, 2048 and 4096 px). A third file, `blender-geometry-nodes_procedural-buildings.zip`,
  is an unrelated 2021 free Blender procedural-buildings demo (blend and video); ignore it.
- 71 modules, 4 m wide and 3 m per floor (1 floor = 3 m, so no rescale needed): flat, curved and
  rectangular window walls, corner and accent corners, outcrop (bay) walls left, right and centre,
  main and maintenance doors, roof straights, corners and outcrops, trim pieces, fire stairs
  (platform and stairway), window accents. Most modules come in two detail levels (`_01` simple,
  `_02` detailed). Modules are 15 to 2300 faces each.
- 6 ready-made apartment buildings (about 21 x 10 x 9.5 m). They cost 37k to 126k faces each:
  far too heavy to repeat in a city, so we never use them as-is.
- 20 materials in 6 texture sets (Accessories, Brick, Entrances, Roof, Trim, Windows) with
  colour variants (brick dark, red, tan; trim brown, green, white; roofs beige, blue, charcoal).
  Full PBR maps (base colour, normal, roughness, metallic and more).

Plan:

1. Use only the `_01` (low) modules plus a few `_02` for the district core buildings; skip the six
   ready-made apartments.
2. Build each building from modules in code, as now with Kenney (`building_visual.gd` merges to one
   mesh per building); colour variants by material swap.
3. Textures: use the 1024 px set, converted to JPEG, one atlas per set; drop normal, metallic and
   roughness maps (the toon shader makes everything matte). The repo stays small.
4. Export as `.glb` to `assets/models/cratial/` with the licence file, only the modules in use.
5. Far buildings use a plain merged box in the facade colour (LOD).
6. Compare a Slums street built from Cratial with the Kenney one and show Eilam both before
   anything is replaced.

Risks (honest): the kit is realistic, so the toon shader and a matte material do the toy look;
the free Kenney set may already be close enough for a clear Slums readout, so step 6 is a real
decision, not a formality. The licence must be checked for redistributing models in a shipped game.

## Open questions for Eilam

- Does the cult's gold stay the only "meaning" colour?
- Day only, or a day/night mood per district (nightlife wants night)?
