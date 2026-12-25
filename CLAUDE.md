# CLAUDE.md

> **This branch is the trial of the new economy** (GDD sections 1 to 11; brief:
> `design/trial/trial-brief.md` in the project folder). Its systems *replace* the ones on `main`,
> which keeps the previous economy (GDD section 14). **Never merge this branch into `main` or
> `alpha`** until Eilam has played it and says yes; then it becomes the game. It is published at
> https://eilamshahaf-droid.github.io/balck-and-white-3/trial/ : push this branch, then start
> `alpha-web.yml` by hand on `main` (it builds the trial only while `config/release_stage` in
> `project.godot` is "Trial"; if that build fails the Alpha is still published). Its first version
> (0.1.3) stays at /trial/first/ (`tools/export_first_trial.sh`). It saves to a file of its own
> (`user://trial.save`), so it can't touch the Alpha's city. Merge `main` into it now and then, never the other way.

Guide for every Claude session that works on this repo. Read it before writing code.

## The project

**Godministration** (working title, Eilam 2026-11-15; was "Spin Cycle"): an original god game with city building, made in **Godot 4** (standard build, GDScript, no C#).
A comedy: you are the god of a small cult taking over an NYC-like city, district by district,
up to City Hall; the hand is the whole interface. The design is `docs/GDD.md` (owned by the
Game Designer thread) and the look is `docs/ART.md` (owned by the Artist thread); build what
they say. `README.md` is the player-facing guide in Hebrew; `CHANGELOG.md` is the update log
in English.

`docs/STATUS.md` says where the work stopped and what comes next; the Programmer keeps it current.

Eilam, the owner, is not a programmer. Code quality is our responsibility, not his.
He chats in Hebrew; everything in the repo and in the game (UI, dialogue, code, comments,
commits) is in English.

Eilam runs the latest Godot 4 on Windows (4.7 at the time of writing). The project declares
the 4.3 feature level; do not use APIs newer than that without updating `project.godot`.

## Architecture

```
project.godot        main scene, autoloads, window settings
scenes/              title.tscn (the title screen, the main scene), main.tscn (the game), room_designer.tscn (furnishing the room kinds), city_planning.tscn (planning sandbox), map_lab.tscn (2D map generator playground)
scripts/             gameplay scripts for main.tscn
scripts/people/      residents: Population, Resident records, archetypes, staffing, debug card
scripts/props/       Meshy props: facade and roof dressing, sidewalk props, building-state props, their models
scripts/inspection/  the city's answer: Inspectors, the Inspector body, settings
scripts/rooms/       the rooms inside buildings: Rooms, layouts, room kinds, the editor
scripts/fixer/       the Fixer's actions at key buildings: settings, actions, one set per key building
scripts/roomdesign/  the room designer: format-1 room files, the furniture catalog, wallpapers and floors, the 3D view
scripts/title/       the title screen and the player's settings
scripts/ui/          the interface's pieces (the god's desk): desk, dial, icons, settings
scripts/planning/    the city-planning sandbox (model, roads, terrain, visuals, UI)
scripts/maplab/      the map lab: districts' street styles, blocks, land use, menu
data/                every tunable number, as .tres resources (one per system); data/maps/ the stage maps
shaders/             toon (cel) shading, ghost fade, depth of field, tilt-shift + colour grade
assets/effects/      flat pictures for effects (the form that flies about)
assets/ui/, assets/fonts/  the interface's paper textures (Eilam's), its little pictures (icons/) and fonts (OFL / Apache), with notes
assets/textures/room_finishes/  wallpapers and floors of the rooms
assets/textures/street/  the chalk drawings on the road (made by tools/chalk and by the Artist), the painted door, the ink soles of the queue
assets/audio/kenney/ Kenney CC0 sounds (Interface Sounds, RPG Audio, Impact Sounds), with a licence note
assets/audio/desk/, assets/audio/music/  the Sound Designer's effects and the hold music, with notes
assets/models/       third-party models (Kenney CC0, the god's glove from the WebXR hand, MIT) and our Meshy props (meshy/), with licence notes
tests/               headless tests that drive the real game (run before pushing), and pace_sim (a bot that plays the Slums fast, for balance)
tools/slim_textures.sh  packs the photographed textures smaller; the web build runs it between two imports. On GitHub it also makes `out/later.pck`
tools/pack_later.gd  the pack of the browser build that comes while the title is read (see Title screen)
tools/chalk/         draws the chalk picture sheet of the free blocks' street (Node with Playwright)
tools/maplab/        the Map Lab generator and the stage map exporter (Node)
docs/                STATUS.md (where the work stopped and the queue), GDD.md (design), ART.md (art bible), screenshot for the README
```

### Main game (`scenes/main.tscn`)

The scene is small; most nodes are built in code at startup.

| Node | Script | Role |
| --- | --- | --- |
| `Main` | `city.gd` (`City`; + `world/city_plan.gd`, `world/plan_builder.gd`) | Builds the stage's map (`CityPlan.load_file(StageProfile.now().map_path)`, made in the Map Lab, see Stage maps): `PlanBuilder` lays the ground with its land colours, the streets as ribbons along their centre lines, every building turned to face its street (local -z), doors and trees; every building is its own node in group `buildings` (what the player takes, `City.building_nodes[i]`, index = map building index) with meta `block` (the map unit it stands in); `BuildingBox.building_of(collider)` turns a hit into a building. Taxis, litter, pigeons. The street graph people walk: `node_position`, `nearest_node`, `random_neighbor`, `walk_from`, `route(from, to)` (the shortest walk). Day/night (`set_daylight`). Tunables `data/city.tres`, light `data/lighting.tres`. |
| `CityProps` | `props/city_props.gd` (+ `street_prop.gd`, `prop_model.gd`, `prop_kind.gd`) | Dresses the built city with the Meshy models: air conditioners under windows and water tanks / cooling units on roofs (MultiMesh per kind and chunk of town; roof props follow new floors and hide under a penthouse; everything is placed in the building's own frame, whose local -z is its street), and sidewalk props the hand can pick up (`StreetProp`; trash bags squash under weight and on landing; dumpsters and bags in poor districts). Tunables `data/city_props.tres`. |
| `StateProps` | `props/state_props.gd` | Shows who holds a building with Meshy props on top of it, redressed on `Districts.building_changed` and on the floors decree: banner and roof flag (yours), laundry (poor districts). |
| `CameraRig` | `god_camera.gd` (+ `see_through.gd`, its `glass`) | B&W-style camera: grab-and-drag the city, orbit, zoom to cursor, fly-to, `go_home()` (key 1), `show_place(at, close, building)` (use it for every "Show me": it looks for a side from which the place can be seen, else turns what hides it to glass), fade buildings that block the view (`glass`, a `SeeThrough`: `look_through_to`, `rids`, signal `seen_through`: `CityProps` and `StateProps` bare them meanwhile). `best_view` also shuns a way through a house (`SeeThrough.would_go`); `ArtStyle.look_past` keeps the blur off what is looked at behind glass, or at a `Sight` (`sharp_at`). |
| `Surroundings` | `world/surroundings.gd` (+ `world/outskirts.gd`) | Scenery past the map, built once into merged meshes, a square of land each (`SurroundingsSettings.piece`) so that what is out of view isn't drawn, coloured by their vertices (`add_piece`; flat ground casts no shadow): land and hills (with a height-map collision floor), the river, promenade and bridges, the map's streets running on into it, outer neighbourhoods and woods, clouds, and the depth haze that hides the edge. |
| `Population` | `people/population.gd` | The people you can see. Every person is a `Resident` record (name, `ResidentArchetype`, rank, home, family); `census.gd` (`Census`) builds them, a family of up to 3 per building, each with an archetype by the kind of district (`Districts.kind_at`, `data/archetypes.tres`); about one in `residents_per_body` has a `Citizen` body at a time (`street.gd`, `Street`); `crowd.gd` (`Crowd`) draws every body in one MultiMesh. The numbers are `Economy`'s; residents are the faces. Ranks that matter (`Resident.Rank`): the Secretary (`HIGH_PRIEST`, `priest`, found by `found_cult`), Reps (`MISSIONARY`) and the Fixer (`AGENT`); `convert_to` changes one and emits `rank_changed`, `recruit(building)` picks somebody for `Training`, `dismiss` sends him home. A Rep set down by the hand emits `canvasser_set_down` (`Campaigns` listens), the Fixer `fixer_set_down` (`Breaches`; `bound_for` says to which office: the one he is held over, else `Resident.sent_to`); nobody else takes orders (`work_of(who)` are the houses he could work at, `nearest_of` the one he walks to from wherever he is set down, `liftable` who can be lifted; the Secretary, tapped or set down, says the slip's line, `secretary_asked`). Counts: `missionary_count`, `free_reps()`, `agent_count`, `fixers()`. |
| `Faith` | `faith.gd` (`Faith`) | The paperwork pool (`belief_pool`, the old name; fed by `Economy` through `settle`; `spend`, `give`), and exposure (`add_exposure`), which fades by itself. |
| `GodHand` | `god_hand.gd` (+ `hand_reach.gd`: what it can get hold of, `reach`; `hand_visual.gd`, `hand_motion.gd`: how fast it moves, in the hand's own ticks; `hand_wind.gd`: what it blows on; `hand_marks.gd`: shadow, throw arc, outline) | The interface: pick up, throw, tap, knock; a double click flies the camera. A man is caught from `near_miss_px` away (`reach.near_man`: he is `hovered`, ringed and pressed); a press that misses him by little only closes the fingers and he looks up (`_snatch`, `Inspector.look_up`). What is thrown leaves at the hand's speed, turns over and has air against it (`HandSettings`, "Holding and throwing"). A click on a building of yours emits `own_building_clicked` (`HandTools` opens its rooms), on any other `building_clicked` (its tags open and stay); after `only_drag()` the press is no click. Letting go of what it held emits `released`; what leaves the city while it hangs there leaves `held` empty by itself. Papers in the city that take a click or a grab ask for it here, not with a Control: `papers` (a sign, a card at the edge; a click emits `paper_clicked`, which `HandTools` answers) and `handles` (the sign over an inspector, the ring round him, the name of somebody of yours); a paper that only says something goes into `shields`, so that no click falls through it. Emits signals for the tools. |
| `GameMenu` | `ui/game_menu.gd` (+ `ui/kraft_sign.gd`) | Esc with nothing else open: the sign OUT TO LUNCH, Settings (`SettingsSheet` on a `Clipboard`) and Quit to title: a scrap says the city is filed as it stands (`Saving.save`), and only when it could not be written does quitting ask first. Holds everything still through `Pause.hold`. It stands early in the scene, so whatever closes on Esc by itself gets the key first (`_unhandled_input` runs from the last node up). |
| `ConversionNotes` | `conversion_notes.gd` (+ `ui/floating_note.gd`) | Says when to float "+ Rep" and the like over people (`Population.rank_changed`), and what an inspector did, rooms closing and the Fixer's jokes over buildings; `FloatingNote.pop(from, spot, line, look)` is the shared scrap of tape (a Control in the group `city_notes`, `HUD/Desk/Notes`). What anybody *says* is `Voice.say(who, words, when)` or `say_as(from, voice, words)` (`ui/voice.gd`), which puts it on the line at the bottom (`SaidLine`). |
| `Decrees` | `decrees.gd` (`Decrees`, + `decree_looks.gd`) | The floors decree on a building of yours (`Districts.owns()`): more floors, so more rows for rooms; paid in paperwork and `Treasury` money; `issue`, `price`, `is_done`, signals `decree_issued`, `paid` and `roof_moved(building, drop)`. The floors push up on screen (docs/ART.md, "Adding a floor"): `FloorGrowth` (`floor_growth.gd`) moves three pieces of the building (`BuildingVisual.build_part`) through the poses of `data/growth.tres`, `GrowthEffects` throws the puffs, papers and chips and lights the new windows (`BuildingVisual.panes`); whatever stands on a roof follows `roof_moved`. `show_shop(building, on)` puts up or takes down the shop sign (meta `decree_use`, group `shops`) when `Rooms` says so. |
| `BuildingMenus` | `building_menus.gd` (`BuildingMenus`) | What the tags over a building offer: `items(building)` and `choose(id, building)`. Yours, or one that asks you in: Rooms (emits `rooms_requested`), +Floor. A neighbour in an open block: This One Next. A closed block: Win them over (on its office "Know a man for this?" while there is no Fixer, `hire_requested`), on the next house to come Sign for its head (the form), and on its office Send the Fixer or, once open, a Rep. A free block has none. Every tag says its price or, greyed, why not. |
| `BlockParty` | `ui/block_party.gd` (`BlockParty`) | The row of blocks, large, and for the first one a banner under it, in the upper middle, where everything great is shown. Nothing pauses. |
| `HandTools` | `hand_tools.gd` (`HandTools`, + `ui/action_tags.gd`) | What a click on a building that is not yours, or holding the button still on any, opens, drawn as kraft tags on an arced column beside the fingertip (`ActionTags`: each action id keeps its place, `UiSettings.tag_slots`; the one chosen stays a second with a tick, `keep`, and eats the clicks on it; short of its price by a moment it shakes and waits, `BuildingMenus.soon`, `EarlyClick` on papers with a price): `BuildingMenus`, or the Fixer's cards where he is. Let go beside them they stay open until a click picks one, or puts them away. The bare ground has none. |
| `Districts` | `world/districts.gd` (`Districts`, + `district_view.gd`, `block_marks.gd`) | The blocks (map units: `block_of`, `block_members`, `office_of`) and who holds every building. A block's `State`: OPEN (your own, its office is `headquarters`), CLOSED (its office is in `keys` and sends inspectors), TAKEN (your office now, `take`), LEFT (the last one gave up by itself, once `blocks_to_win` are taken or free: `is_won`, `left_office`; `has_won` whether any block counts for you, `has_closed` whether anybody still sits somewhere) or FREE (every building came over, `join`; then the ordinary house nearest to the headquarters asks you in, `asks`, `house_asked`: it stays theirs, but `plans(i)` is true for it as for yours). Every house you take, or furnish after it asked (`furnish`, `house_numbered`), gets a number (`number_of`), which `HouseNumbers` paints on its roof and City Hall's cards name. The house with a `HouseTenant` asks before the nearest one (`hosts`). Next to an open, taken or free one (`borders_open`) a block can be chosen; `blocks_before` are those to be won first (`first_before` the nearest, `why_not_yet` says it: "Permit Office first"). `settled_count`, `freed_count`, `joined_in`, `places_of` (grid places), `is_key_open` / `open_key` (the Fixer's work). An office may hold a kind of room until its block is won (`StageProfile.holds`, `holder_of`, `held_at`). Signals `building_changed`, `building_joined`, `block_changed`. `DistrictView` lays the tape on the ground (gold round yours, dashed until all signed; blank round the one being won, strips of colour as buildings join) and gold leaf on your roofs; `BlockMarks` the pennants on roofs that joined (after `JoinLights`, `props/join_lights.gd`, lit the windows from the ground up) and a gold halo over the office of every block that counts for you. |
| `Wishes` | `world/wishes.gd` (`Wishes`, + `wish_kind.gd`, `wish_settings.gd`, `glad_wave.gd`) | From `from_blocks` blocks won on every closed block wants one thing before all of its houses sign (`of(block)` a `Wish` of a `WishKind`: open rooms of a kind, two more full houses, a piece on a lawn, or an order of the Fixer's at that office): `anyway(block)` houses sign whatever it is, `says(block)` its words by how many are still missing (`WishKind.last` for the last one), then it `holds_back` until the wish is true, once and for good (`granted`; `is_glad`). Given out all at once (`written`), no two the same, the dearest to the smallest block. `GladWave.at(building, first)` is the sheet a house waves as it signs then. `data/wishes.tres` (loaded with `load()`). |
| `Plots` | `world/plots.gd` (`Plots`, + `plot_kind.gd`, `plot_settings.gd`) | The special plot of a big block (`Unit.plot` of the map; its lawn), yours once the block is won (`is_open`, `asks`). Four `PlotKind`s, each once in the district; four places, a piece costs money and needs `visitors`: the free blocks' people with no work, or everybody of a taken block. `gain_of(kind id)` is what one adds now; `Economy` asks for the park's pull and the mall's money, `haste()` and `taking()` shorten what `Pull`, `Campaigns` and `Breaches` count. `why_not`, `build`, `take_out`, `undo`. A block City Hall took back keeps it, standing still. No house asks in a freed block with a plot. `data/plots.tres` (loaded with `load()`). |
| `PlotLawns` | `props/plot_lawns.gd` (+ `plot_lawn.gd`, `plot_models.gd`, `plot_visitors.gd`) | The lawns in the city: path, grass, the "Reserved" post, the pieces (`PlotModels.mesh(kind, place)` and `paint`, the Artist's in `assets/models/plots/`), the glass one of what would come (`try_on`), and the visitors walking there (one MultiMesh). A lawn is a paper of the hand's (`GodHand.papers`). |
| `Economy` | `world/economy.gd` (`Economy`, + `economy_words.gd`, `shortages.gd`) | Who lives and works in every building of yours, and what it comes to a second (`sum_of(i)`, a `Sum`; `money_rate`, `paperwork_rate`, `points`: the pull). A home fills in a minute and adds points as it fills (`points_to_be` is what the homes come to when full); one whose need (`RoomKind.needs`, the Mail Room) is missing gives half; people work in the building they live in, the room that earns most for each worker first, and a room short of them gives less in proportion. `plan(i, adding, leaving)` is what a change would come to (the room editor), `leaves_little` when a room would leave hardly any income (its price turns red), `lacks` (`Shortages`: `lack_of(i)`, `short_room`) what is missing, and `words` (`EconomyWords`) all of it in words: `missing_in(i)`, `earns_line` and `more_line` for a shop's income and what its missing people would add. Upkeep that can't be paid closes rooms one by one: training, offices, utilities. The headquarters pays a holiday pay and runs its own rooms for free until four minutes (`pay_left`) after City Hall notices: `EconomySettings.notice_after` seconds in the city (`in_city`) after block number `notice_block`. Tunables `data/economy.tres`. |
| `Pull` | `world/pull.gd` (`Pull`) | Freeing blocks: the points of all homes aimed at one closed block, or two from the second settled one on (`aim`, `targets`, `most`, `target` the one nearer its end, `leaves_for` the one a third choice replaces, `why_not`). `share_of(block)` is what each gets: half while that is enough for the next building of both, otherwise all for the one nearer its end (`is_waiting` the other). Whatever is said about a block asks about that block. Building n joins at n x `price(block)` (more for each block freed before, `plot_share` of it where there is a lawn to win), the nearest to the headquarters first, the office last, in `join_seconds()`, or at once when the god fills in the form for it (`fill_form`, 100 paperwork; `why_not_form`); nobody joins or signs while an inspector looks around (`Inspectors.is_watching`), nor the last house of the district while the player is in a house (`last_waits`). With the papers full the form can be filled in for the next building before the pull is enough (`can_sign_ahead`, `sign_ahead`, `is_ahead`; one at a time, given back if the block goes another way), and it signs once the pull gets there. A petition keeps its price from the first signature on (`price`, `full_price` what a fresh one asks; `price_words` what a tag says of both). A block that waits for its wish has no share of the pull, and once that is true the others sign `WishSettings.join_gap` seconds apart; each quarter of the Fixer's bar signs one more (`sign_another`, `heard_a_word`; `would_sign` is how many are left for him). Where an order of the Fixer's was paid for and done (`Breaches.has_worked`) the last house waits for the player's word (`asks_last(block)`, `waits_last`, `asking()`, `let_sign`; the sheet `LastName`, `ui/last_name.gd`, the node `HUD/Desk/LastName`, `open_for`). `SigningLine` stands the neighbours in line before the next house when the pull is enough for all. Tunables `data/pull.tres`. |
| `Training` | `people/training.gd` (`Training`) | Rep Centers and the Secret Office run a short course and send their people out; the room closed or taken out, they are gone (`Population.recruit`, `dismiss`). |
| `Rooms` | `rooms/rooms.gd` (`Rooms`, + `building_layout.gd`, `room_kind.gd`, `room_settings.gd`) | The rooms inside every building of yours. A `BuildingLayout` per building (columns and stairs from the stage map, `grids` in its `stage.json`) and the `Piece`s on it; never turned. The headquarters has a `cellar` of `cellar_rows` under its grid (rows -1 and down, no stairs) for the kinds marked `RoomKind.cellar` only; go over `BuildingLayout.storeys()` to include it, over `rows` for the house alone. A `RoomKind` says where it goes (`where`: any, ordinary or office buildings; `ground`: on or off it), what it needs, houses, employs, makes and costs. `why_not`, `why_not_have`, `place`, `remove` (all back within `regret_seconds`, then half the money), `close`, `reopen`; `swap` puts a room where others stand (`why_not_swap`, `why_not_leave`), and `undo` brings back what the last swap or `remove` took (`undo_left`, signal `restored`). A `Piece.tenant` came with the building (`StageProfile.tenants`, a `HouseTenant` by map index: their room and its place, what they answer, their sign and shirts) and never leaves; it costs nothing until your first room stands there (`Economy.bill_of`); `BuildingLayout.is_untouched` counts a house with only tenants as empty. A kind may wait for a block won, a house taken, another room (`after_blocks`, `after_houses`, `after_room`) or the office that holds it (`holder_of`); `is_locked` is all of that. The first room of a kind may be given (`RoomKind.first_given`, `is_given`): ask `money_of(kind)` and `paperwork_of(kind)` for a price, never `kind.money`. `reached` is what a block won opened, `kinds_opened` says so, `unseen` the kinds whose card is still "new"; people and work have levels (`RoomKind.level`, `skilled_workers`). `data/rooms.tres` (loaded with `load()`: fourteen kinds). |
| `Sills` | `world/sills.gd` (`Sills`, + `sill_kind.gd`, `sill_settings.gd`, `props/sill_things.gd`, `props/sill_models.gd`, `props/sill_eyes.gd`, `ui/sill_view.gd`, `ui/sill_pictures.gd`) | What hangs under the front windows of your houses, in a district with `StageProfile.sills`, once the first block is won (`is_open`): `hang(index, window, kind)`, `take_off`, `kind_at`; a window is `Vector2i(its number in the floor, the floor)` of `front(index)`, which `BuildingVisual.windows` reads from the kit's modules, and `place` is where a thing hangs. `share_of(index, id)` is what they come to (ten of a kind count): `Economy` asks for `flowers` (pull) and `air` (shops), `Inspectors.demand_cost(building)` for `cameras`. `HousePlan.hung` and `follow` are what builders bring, after the rooms. `SillThings` shows them (a MultiMesh per model and house, a child of the building), with their hops, falls and nails; `SillEyes` turns the cameras after inspectors; `SillView` (`HUD/Desk/Windows`) is the view with the sweep, opened by `BuildingMenus.sills_requested`, where a click takes the nearest place. All fronts of such a district are bare otherwise (`CityProps.strip`). Tunables `data/sills.tres` (loaded with `load()`). Test: `tests/sill_test.tscn`. |
| `Seals` | `rooms/seals.gd` (`Seals`, + `floor_seal.gd`, `seal_settings.gd`, `seal_painter.gd`, `props/seal_papers.gd`) | The floors City Hall sealed before you came, in a district with `StageProfile.sealed`: one in every house but the headquarters (`on`, `of(index)` a `FloorSeal`: its row, the kind of room behind it and where). When City Hall gives up they fall one after another (`fell`; saved half-way it goes on). `BuildingLayout.seal` keeps rooms, pencil and plans off that floor, and the meta `Seals.MARK` on the building keeps a new floor off the house (`Decrees.is_sealed`). `open` (papers, `price()` rises with each) and `tear` (exposure, not from `tear_gate`) emit `opened`, and `Rooms` puts the room in (`Piece.found`: it cost nothing and gives nothing back). `SealPainter` draws paper, hole, wax and slips over the dollhouse and says what is under the hand; `RoomEditor` does it, a pull at the paper too. `SealPapers` (the node beside it) wraps the floor on the street (without wax in a free block), lets it fall, and asks `CityProps.cover` to keep that wall clear. Tunables `data/seals.tres` (typed plain, may be `preload`ed). Test: `tests/seal_test.tscn`. They fall when somebody calls `let_fall(after)` (`Farewell`, `LastSeal`), slowly at first and then faster; `SealPapers` leaves the pieces flat on the pavement. |
| `Pencil` | `rooms/pencil.gd` (`Pencil`) | Rooms put down before there is money for them: a kind in `RoomSettings.pencil_late` asks first while few blocks are left, `is_asking`; `draw` stands one in the house as a drawing (`BuildingLayout.drawings`: it takes its places, `is_free` knows it, nothing else counts it) at the end of one `line` for all houses (`RoomSettings.pencil_most`), and `next` is built by itself as soon as it can be paid (`built`): the one that can be paid soonest, which then stays the next until it stands, or the one the player chose (`put_next`, a click on the drawing; only the eraser in its corner rubs it out), for which all money is kept (`saving_for`). For ten seconds after a room was taken in the hand (`hand_full`) or put down from it nothing is built. What is remembered of the last headquarters (`remember`, `Plan.remembered`, `is_remembered`; `EarlyRooms`) waits after everything else, the cheapest first and first of all for the player to see it (`look_at_remembered`), and `forget` rubs it out. `price` and `wait` are what it needs. `rub_out`, `why_not`, `ordinal`. Builders (`draw_house(index, plan)`, `has_builders`, `built_in`, `stop_builders`) put up a whole `HousePlan` (`rooms/house_plan.gd`: a house you planned, as it would be in an empty one of the same size, its mail room elsewhere if need be, with what is `blocked` there; `all_for` the best earner, the best puller and the last) in the same line, and don't count against the most. A house City Hall takes back loses its drawings. While one is saved for, the money in the strip reads "$430 of $800" with a bar; `NextScrap` (`ui/next_scrap.gd`, under the strip in the city) shows the drawing that is next with its picture, house, "$63 of $180" and a bar (the hand on it outlines the house and lists what comes after, a click opens the house), and `SavingBar` (`ui/saving_bar.gd`) says the same on the planner's card. |
| `RoomEditor` | `rooms/room_editor.gd` (`RoomEditor`, + `dollhouse_view.gd`, `draft_painter.gd`, `pencil_pictures.gd`, `mat_pointer.gd`, `room_palette.gd`, `room_totals.gd`, `pull_card.gd`, `room_pictures.gd`, `dollhouse_settings.gd`) | The editor's screen, the dollhouse (interface step 5, 0.38.0): the building with its front off on a green cutting mat. `RoomEditor` lays the screen out, holds what is in the hand and does the placing; under the headquarters `CellarPainter` (`cellar_painter.gd`) draws the cellar: its rooms' outlines in chalk are buttons (`chalk_under`), and where a floor would get too low only its top looks out from under the street until `slide`; the mat hides the city, so the root viewport draws no 3D while it is open. `DollhouseView` draws the house, with `HouseShape` (`house_shape.gd`: where every place, floor edge and the cellar is on the screen; ask it, never measure again), `RoomWords` (`room_words.gd`: what is said of a room), `FloorStrips` (`floor_strips.gd`: the names on the wood) and `HouseNotes` (`house_notes.gd`: dashes, yellow notes, the tenants' words): rooms, plain flats (an empty place is a bare flat being painted, with its people on a crate, never a hole), stairs, peg people (homes fill first), the edge of every floor as a strip of wood with the rooms' names (yellow under the hand, and saying more), the picked room where it would stand (green or red dashes, a refusal on a yellow note), every place it could go outlined (`find_open`); over rooms that could make place (`aim`, `leaving`) `TablePhotos` (`table_photos.gd`) takes those out to the table as photographs, and afterwards clips them with the Undo button to the room it undoes (`Rooms.undone_by`) or lays them into the hole. `HouseNotes.offer` says on the room in the hand what a click does ("Buy now", "Draw, pay later"). `PegPeople` (`peg_people.gd`) draws the people of a room wherever it is drawn, from the Artist's sheet `assets/ui/pegs.webp`, and gives back where they stand, so that `PeopleNames` (`people_names.gd`) can say who is under the hand (a name for every place in a house, the family of the petition in its first home, workers are people of the homes; `RoomKind.job`, words in `data/people.tres`); the staircase is a picture too (`RoomPictures.stairs`, designs `room_stairs*`). `RoomPalette` has a card per room, written in little pictures (`IconText`; a room that can't be paid yet has a pencil beside its price, "Draw, pay later" until `Pencil.has_drawn`; one for the ground floor a small house with that floor lit, `FloorNumber.draw_ground`), with those still closed under them as low cards with a lock, or with the name of the office that holds them (`ClosedRooms`, `closed_rooms.gd`), and `NextFloor` (`next_floor.gd`) the pale floor on the roof with its button; kinds that are one room in another shape share it (`RoomSettings.shapes_of`, `name_of`: use that name on screen). `LastPhoto` (`last_photo.gd`) the live photograph of the last house of a block, or of one that sent City Hall away (`HousePhoto`, `ui/house_photo.gd`, a SubViewport over the same city, which `NoSlip` among City Hall's cards uses too); `RoomTotals` the index card, each number with what it would become (`Economy.plan`); `RoomSigns` the pictures a room's card says it in; `PlanPhotos` (`plan_photos.gd`) the photographs that lie in an empty house ("Like one of these?", from house number `RoomSettings.plans_after` + 1 on, also beside a house with fewer than `plan_begun` + 1 rooms; beside it with a room in the hand or after a click elsewhere, `is_aside`) and "Stop the builders"; `RaceCard` (`race_card.gd`) City Hall's appeal on pink while your homes can answer it; `PullCard` the pull of all homes against the block being won (two: a bar each), hatched for what the room in the hand would add. Missing people are dashed pegs. `DraftPainter` draws the rooms in the line on it (paper, one pencil line round the shape, tape, the ticket with the sum it is built at, the eraser, the colour that rises when paid), from the drawings `PencilPictures` makes of the photographs with `shaders/pencil.gdshader`, once each; `MatPointer` is the arrow, the pencil (a click would pencil the room in) or the glove that says no. `RoomPictures` photographs each kind once, when first needed, a floor a frame, in a SubViewport world of its own (group `no_toon`), from its design in the room designer (`DesignStore.furnished`: the player's own, or the one that ships, `data/rooms/designs/`) in the same `RoomShell` as there; the cut edge of a room is always in its kind's colour (`edge_width`); nothing headless. `_shown` is the kinds on offer. Left click places, right click puts down, the tag on a room under the hand ("x $100 back", `TakeOutMark`, `take_out_mark.gd`) takes it out, Esc goes back. Whatever stands in the column at the right asks `SideColumn` (`side_column.gd`, `stand`) for its place, so that no slip of City Hall's lies on "Open it" and "Tear it". Does not pause the game. Tunables `data/dollhouse.tres`. |
| `Pause` | `pause.gd` (`Pause`) | The player's own pause (Space): pauses the tree but keeps `keep_awake` (camera, hand, wheels, editor, HUD) working; the hand lifts nothing meanwhile. A `KraftSign` hangs from the number strip and the colour drains (`ArtStyle.set_drain`). `still(on)` stands the city still for a moment without it being a pause (no sign, no dimming; the yawn). `hold(on)` stops everything, the hand too, while the menu is up, and gives the pause back as it was. Not available while the opening is up. |
| `Inspectors` | `inspection/inspectors.gd` (`Inspectors`, + `inspector.gd`, `inspector_settings.gd`) | The city's answer, on a timer: at `first_visit`, then every `next_visit` seconds (`StageProfile`), `at_once()` inspectors (more with exposure; never more than `InspectorSettings.most_out` out, the rest wait and set out one by one; with exposure for more they come sooner, `is_hurried`) leave the nearest closed office, each for a building of yours (the headquarters only while it is all you have). At the door he asks once for `demand_cost()` paperwork (or takes what there is) and looks around for `inspect_seconds`; meanwhile nobody joins you. The hand can lift him, even off the door; he comes back for the rest, and the third time he goes home (`throws_home`, `sent_home`). Several for one house stand side by side (`Inspector.place`, `aside`); `landed` is how hard he came down (`SoundCues`). A loud action of the Fixer sends one to his door: with no papers, `Breaches.caught`. `bury()` lowers exposure (`BuryButton`, under the dial with the hand on it or by itself while it helps (`bury_helps`), and under the Fixer's cards), and `Graves` puts up a small stone beside the headquarters for each file. What they come as (`Inspector.Look`: hat, helmet, neighbour; `InspectorLooks` makes the pieces) is learned with the blocks won and never forgotten (`send_to(building, look)`): a helmet takes one throw more, a neighbour hides (`is_hiding`): no trail, sign, ring or clock, and he loses sheets of paper (`sheet_lost`, `Leavings`); tapped, his moustache slips (`on_tapped`), lifted he loses it (`mask_lost`, `is_unmasked`). With no closed block left nobody comes and the clock is gone. `InspectorTrails` lays his way ahead on the street as red dots. Tunables `data/inspectors.tres`. |
| `Witnesses` | `inspection/witnesses.gd` (`Witnesses`) | "Somebody saw that": from `seen_from_blocks` blocks won every inspector or clerk the hand throws adds `seen_exposure`, up to `seen_until`; the nearest passer-by looks up with a scrap over his head. Set down is not seen. Numbers in `data/inspectors.tres`, "Exposure". |
| `Leavings` | `inspection/leavings.gd` (+ `lost_thing.gd`) | What an inspector thrown once too often leaves on the street: his hat (`LostThing`, it flies off when he is thrown and he fetches it when he gets up, `Inspector.lose_hat`) and a pink note. Ten at most; not saved. |
| `Tapes` | `inspection/tapes.gd` (`Tapes`, + `room_tape.gd`) | City Hall's red tape on a room: an inspector who looked round undisturbed (`Inspectors.left_house`) tapes what earns most in that house (`choose`; a home where nothing earns, never a tenant's room or the cellar). The room stands still (`Rooms.hold`, `Piece.taped`; ask `Piece.runs()`, not `open`, whether a room works) until the hand takes the tape off (`pull`) or `tape_seconds` are over. One in a house (`on`). `RoomTape` is the tape on the wall. On the screen `TapeScraps` (`ui/tape_scraps.gd`, the node `HUD/Desk/Tape`) hangs the scrap on its waving end and says to the hand where it can be had (`GodHand.ends`: a pull of `pull_px` or a click, `end_pulled`), `TapeSlip` (`ui/tape_slip.gd`) is the pink slip, `TapePrint` (`ui/tape_print.gd`) draws the strips, in the planner too, where a click tears them off. `loss_of(piece)` writes what the room doesn't bring. Numbers in `data/inspectors.tres`, "Red tape", and `data/ui.tres`, "City Hall's tape". |
| `Appeals` | `world/appeals.gd` (`Appeals`, + `appeal_settings.gd`, `answer_line.gd`, `props/appeal_ribbon.gd`) | City Hall appeals: the first time the third, fourth and fifth block is settled, a `Clerk` leaves a closed office `after_seconds` later for the settled block nearest to it: a taken one's office, a free one's nearest house (`Districts.appealed`, `building()`). He is at the door after `walk_seconds` and in after `door_seconds` more. Answers (`answered`, `How`): the hand until `day_seconds`, a Rep at the door (`Campaigns.send` takes that building meanwhile), `pay()`, or the homes (`homes_answer`: pull for that whole block; by themselves, wherever he is, and `more_pull` more than when he set out; `said_no` is that house for a while). `is_too_late`: his own office closes before he is in, and the ribbon falls off. `parting` is the clerk who packs his hat because the last office gave up; `Farewell` waits for him. `lost`: `Districts.lose`, the block is CLOSED again but `was_won`: what it held stays open, its signed houses stay yours (`is_partly_yours`), an office that joined sends nobody (`sends_inspectors`), and the Fixer starts at `Breaches.leave_bar`. `AppealRibbon` ties the red ribbon (and `HouseNumbers.cover`s the number), `AnswerLine` (a `SigningLine`) stands the neighbours there, `InspectorTrails` draws his footprints. Tunables `data/appeals.tres`. |
| `KeyMarkers` | `props/key_markers.gd` | A signboard with its name on each key building (`Districts.keys`). Placeholder look. |
| `Breaches` | `world/breaches.gd` (`Breaches`, + `ui/key_cases.gd`, `fixer/`) | The Fixers at key buildings (round C), one from each open Secret Office (one in each office building of yours). `send(building)` (or the hand setting a Fixer down there, `Population.fixer_set_down`) puts one at its door (`targets`, `has_fixer`, `fixer_at`, `is_at`); there holding the button on it opens its own actions as cards (one dashed line while he is on his way; `ui/fixer_cards.gd`, `FixerCards`, run by `HandTools`; over them, while the homes pull there, the button that signs for the next house) (`actions_at`, `FixerAction`s found by the key building's name in `data/fixer.tres`): `act(building, action)` costs paperwork, money and exposure, takes a while (`doing_at`, faster under the hand) and then fills part of the key building's bar (`bar_of`). Quiet and loud actions share their numbers by sort (`FixerSettings.paperwork(a)` and so on); a quiet one is slow and never seen (no exposure), a loud one emits `loud`, and `Inspectors` sends one to the door: with no papers the Fixer is sent back and the bar drops (`caught`). `part_filled` says when a quarter of a bar (`WishSettings.bar_parts`) is full, once each. From `gate_exposure` he starts nothing (`why_not_act`). While he is elsewhere a bar falls back `left_fade_per_minute`. The envelope (`FixerSettings.envelope`, only money) is one more action everywhere once the block that holds `Districts.ENVELOPE` was won (`has_envelope`). A full bar: `Districts.open_key` lets a Rep take it, and taken it is a second office. `call_back`, `why_not`, `price_of`. Signals `action_started`, `loud`, `opened`, `changed`. `KeyCases` draws a pin with his head on the roof, yellow while he waits for orders (`waiting()`), and as the open paper (`OpenPaper`) City Hall's pink card beside the building (the bar, the action, "Orders for the Fixer"); for an office out of sight, also one Reps are taking, a pin at the right edge that flies there. `settings` is `data/fixer.tres` (loaded with `load()`). |
| `Surprise` | `inspection/surprise.gd` (`Surprise`, + `surprise_settings.gd`, `props/busy_offices.gd`, `ui/surprise_papers.gd`) | An inspector set down (not thrown) at the door of a closed office beside a block that counts for you inspects his own people: `offices()` while one is on the hand, `near()`, `let_in`; `Inspectors.lose` takes him off the list, and `Pull.sign_another` has one house of that block sign. Once for each office (`used`), from `from_blocks` blocks won. The first inspector after that is led past such a door (`_lead_past`, `Inspector.head_for(…, by)`). `BusyOffices` stands the doors ajar (`Door.stand`, the building's meta `door`), lets the blinds down and leaves the card at the door; `SurprisePapers` (`HUD/Desk/Surprise`) is the scrap over each door and the yellow tag at the near one (over its roof, the door stays free; `hides` an office whose own papers wait meanwhile). Tunables `data/surprise.tres`. A door that can't take him says why (`why_not`). |
| `Grants` | `world/grants.gd` (`Grants`, + `grant_settings.gd`, `ui/grant_tag.gd`) | City Hall takes applications, from the first time the papers are full and while there is room for the money (`can_apply`): `apply` sends 150 of them, and after `seconds` the money falls out of an envelope, coin by coin (`is_paying`). One at a time; the envelope waits while `BlockParty` is on. `GrantTag`, one line high in the row `Hud` hangs under the strip, is tag, tape with a thin bar and envelope in one. Before the first block is won only one can be sent. Tunables `data/grants.tres`. |
| `Favour` | `world/favour.gd` (`Favour`, + `favour_settings.gd`, `props/cellar_man.gd`, `rooms/cellar_guest.gd`, `ui/favour_papers.gd`) | The Fixer's first job for nothing, for whoever has no Fixer when the second block is won. `State`: WAITING in the headquarters' cellar, CARRIED on the hand (`take`, `put_back`; `GodHand.carried`, whose clicks are `carried_to`), WORKING at an office (`do_at`, any house of a block in `offices()`), LEAVING until the player saw him go, GONE. The deed is `Breaches.do_favour`: a quarter of the bar, which one house hears of, but no word with them (`Wishes`; `was_in(block)` for the petition). `CellarMan` is where he stands in the city, `FavourPapers` (`HUD/Desk/Favour`) draws him there with his tag, `CellarGuest` draws him alone in the cellar's light (the chalk only comes in as he writes his price), and set down anywhere he walks to `WayAhead.to` (`CellarMan`, `is_walking`). Tunables `data/favour.tres`. |
| `WayAhead` | `props/way_ahead.gd` (+ `ui/way_papers.gd`, the node `HUD/Desk/Way`) | Who hangs from the hand and has work to go to (a Rep, the Fixer, the man from the cellar) shows where: yellow dots along the streets to `to`, the nearest of `among` to the fingertip; `WayPapers` the yellow paper there ("Let go: he walks there") and the scraps on the other offices. While it is on, `DeskFrame.is_quiet` hushes those houses' own labels. |
| `StreetLife` | `world/street_life.gd` (`StreetLife`, + `street_life_settings.gd`, `sight.gd`, `props/street_doors.gd`, `props/street_cafe.gd`, `props/cafe_models.gd`, `props/street_chalk.gd`, `props/street_lines.gd`, `props/roof_band.gd`, `props/painted_door.gd`, `props/street_pieces.gd`) | What the people of a free block do to their street by themselves, a little after its party: the first paints its doors, the next has a cafe, the third chalks on the road, then washing and flags across the street, a band on a roof and a door painted on the pavement (`Thing`, `thing_of(block)`; `began` tells the six nodes `StreetDoors`, `StreetCafe`, `StreetChalk`, `StreetLines`, `RoofBand`, `PaintedDoor`, which show it and hand back a `Sight` with `set_sight`; all of them are `sights()`). `StreetPieces` is many small things of one shape in one MultiMesh that spring up one after another; `StreetModels` hands out the Artist's models (`assets/models/street`: `mesh(file, node)`, `paint(file)`, `part`; they look to +z), for the decrees too. The band plays one song and stands still after it (`RoofBand`). No number changes and nobody asks the player. The Secretary says a line about it (`Voice.say_about`), and a click on that flies to the `Sight`: a place, the spots that must be seen, how far and how steep. A new thing is a `Thing`, a line in the settings and a node that listens to `began`. The chalk is a picture sheet (`assets/textures/street/chalk.webp`, drawn by `tools/chalk/chalk.js`) in quads with `shaders/chalk.gdshader`. Tunables `data/street_life.tres`. |
| `Edicts` | `world/edicts.gd` (`Edicts`, + `edict_settings.gd`, `block_ground.gd`, `props/edict_show.gd`, `props/edict_thing.gd`, `props/queue_people.gd`, `ui/edict_cards.gd`, `ui/edict_fans.gd`, `ui/edict_pictures.gd`, `ui/studio_pictures.gd`) | The god's decrees: a block you took gets one of three things for its street (`Edict`: statue, gold stamp, queue), and the same again makes it bigger in every block that has it (`level`, three sizes). `waiting` are the blocks that have none yet, `choose(block, edict)` emits `issued`. No number changes. `EdictShow` puts them there (`PARTS`: what stands at each size), shows the violet ghost of a card under the hand (`offer`), plays the sounds in the chosen block only and has the Secretary say a line. `BlockGround` is the way round a block: `place(along)`, its `corners`, the `door` it begins at, room for the giant (`tall_place`). `EdictThing` builds the things out of `StreetModels`. On the desk `EdictCards` (three cards, up once by themselves when the row of blocks has gone; while a decree stands up the desk is gone, `QuietDesk`) and `EdictFans` (at the lower left, for those put off). `StudioPictures` is the photographer for papers (the lawns' cards use it too); **every sun in the tree is turned like the city's by `ArtStyle`** unless it is in the group `no_toon`. Tunables `data/edicts.tres` (loaded with `load()`). |
| `Shrine` | `world/shrine.gd` (`Shrine`, + `gift_house.gd`, `shrine_settings.gd`, `props/shrine_house.gd`, `rooms/shrine_card.gd`) | Second district only: the house somebody leaves you once the first block is won (`came`; `StageProfile.gift_house`, a `GiftHouse`, added to the plan by `add_to` as the building `Districts.gift`: `is_gift`, `bring_gift`; `plans` is true for it, `is_yours` never; no block, seal, inspector or floor of its own, and only homes and utilities). Its tenants (`GiftHouse.tenants`; `Rooms.tenant_in` says whose a room is) are the Shrine, a mail room and one home. Everybody in a full home there lights a candle a minute (`candles`, `a_minute`, `lit` the first time: from then on the strip has them), `yawns()` is what they come to. `ShrineHouse` stands in the yard and shows it arrive, open its drawers and raise the hand on its roof when a yawn is ready; `ShrineCard` is the planner's card. On the desk `ShrineHand` (`ui/shrine_hand.gd`) is the statue's hand with the yawns in it, a click takes one. Everything of the god's is lavender (`UiSettings.god_paper`, `god_ink`; types `GodNote`, `GodForm`). Tunables `data/shrine.tres`. Test: `tests/shrine_test.tscn`. |
| `EarlyRooms` | `world/early_rooms.gd` (`EarlyRooms`) | The rooms that stand in the headquarters when you come to a district (`StageProfile.early_rooms`, `Rooms.give`: for nothing), where they were in the last one (`Carried.home`), whose other rooms `Pencil.remember`s. `Along.arrive` calls it, in every new city. |
| `Along` | `world/along.gd` (`Along`, + `carried.gd`, `packing.gd`, `stray_house.gd`, `along_settings.gd`, `props/carriers.gd`, `props/neighbour.gd`) | One house comes along to the next district. `Carried` is what comes (the house as it stood with its rooms, the plans of the others, the open kinds, how it ended), chosen before the city is made like `StageProfile` (`Carried.now()`, null for nothing; kept in the save's header; `-- --along=free|control|light` for checks): **it, `StageProfile` and `StrayHouse` must not name `Districts`, `Rooms` or anything of the UI** (a load cycle), so `Packing.carry` fills it. `add_to` puts the house on the free lot of the home block (`StageProfile.lot_*`) as the building `Districts.carried` (`is_carried`, `is_guest` with the Shrine's house: no block, seal, inspector or new floor). `is_unlicensed` until the first block is won: its shops earn and its homes pull nothing. A room that came (`Piece.came`) costs nothing. `Along` gives what else comes: after Control a Fixer until the first block is won, after Freedom `Districts.hear()`, a neighbour (`heard`) who asks at once, joins last and doesn't count before. `StrayHouse` is the one for a player who starts there. `Carriers` carries a house (`up`, `gone`, `crooked`; `Districts.move_house`, whose `house_moved` whatever hangs on a house listens to). Tunables `data/along.tres` (its arrays must be stored in the file). Test: `tests/along_test.tscn`. |
| `HouseArrival` | `world/house_arrival.gd` (+ `ui/house_choice.gd`, `ui/road_card.gd`) | The house is set down in a new city: nothing on the desk, and the city isn't filed meanwhile (`is_on`). `HouseChoice` ("One house comes along. Which?") comes after the certificate, made by `Farewell` (`HousesInView`, `ui/houses_in_view.gd`, finds from where all that can come are in the picture): a dummy hangs from the hand, so that a click only means a house. `RoadCard` is the loading card between two districts (`LoadingScreen.go(…, road)`). In `HouseChoice` the houses worked on longest lie as photographs (`HouseCards`, `ui/house_cards.gd`, cut open with the pictures of `RoomEditor.photographer()`), and no such house stands behind them; the tag is only for the others. |
| `LicenceNote` | `props/licence_note.gd` | City Hall's pink note and the shutters on that house, with "opens with your first block" on them; with the first block won they go up and the note is the doormat. |
| `Yawns` | `world/yawns.gd` (`Yawns`, + `yawn_spread.gd`, `props/yawn_show.gd`, `ui/yawn_papers.gd`, `ui/sleep_slip.gd`) | The god's first miracle: `take` hangs a yawn from the hand (`GodHand.carried`), `cast` lets it go for twenty candles, `put_back` is free. The hand on its tag shows whom it would reach where most of them are (`offer`: the oval in the city, "3 would sleep"); those at one door count as one place (`reached`). For `night_at` seconds everything stands still (`Pause.still`, which is not the player's pause) while it falls and the ring runs out, then whoever is out for City Hall within `reach` sleeps `sleeps` seconds (`Inspector.fall_asleep`, `is_asleep`: his clock stops, the hand can carry him, nobody watches); inspectors go home when they wake (`ShrineSettings.wakes_home`, `Inspectors.end_shift`), the clerk goes on. It runs while the tree is paused, and stops for the player's own pause (`is_running`). `YawnShow` is the night over the place (a quad with `shaders/night.gdshader`, which finds each pixel's place from the depth), the ball, moon and stars; `YawnSpread` has the neighbours yawn one after another; `YawnPapers` the yawn under the glove, the circle and Form 88; `SleepSlip` the card of who sleeps. |
| `Treasury` | `world/treasury.gd` (`Treasury`) | The money: `spend_money`, `add_money`, `can_afford`; `Economy` settles what comes in and goes out (`settle`). |
| `Campaigns` | `world/campaigns.gd` (`Campaigns`) | Buildings that become yours. In every open or taken block they sign over one at a time, the nearest to its office first (`next_in`), 3 seconds a place; `put_first` changes the order. A Rep at the door halves it, and one with nothing to do goes there by himself (`_help`). An office the Fixer opened is taken by Reps (`send`, up to `office_reps` share the work). The hand over a building doubles either. Tunables `data/campaigns.tres`. |
| `Saving` | `saving.gd` (`Saving`) | One automatic save and the way back (Continue on the title). Every system that has something to keep gives `to_save()` (plain values; buildings by their map index) and takes it back in `from_save()`; `Saving` gathers them, writes `user://trial.save` (not the Alpha's file: the browser keeps both games' in one place) (a header, then the state; to a `.new` file first) every `every_seconds`, when the menu opens, when the window loses its focus and when it closes, and puts them back in the order they need each other once `Population.cult_founded` has fired. `Sfx.muted` and `FloatingNote.quiet` hush the way back. `FORMAT` goes up when a `from_save` could no longer take an older state; the save also carries the map's md5, so a new map refuses old cities. `look` (the header, `fits`), `read`, `set_aside` / `take_back` (New Game keeps the old city a while) are static, for the title. Nothing is written headless. In the browser the file reaches the disk (IndexedDB) a frame or so per file under `user://` later, so keep few files there; that is why `project.godot` turns the shader cache off on the web, where it does nothing. **A new thing a system must remember goes into its `to_save` and `from_save`, and into `tests/save_test.gd`.** Tunables `data/saving.tres`. |
| `EventLog` | `event_log.gd` (`EventLog`) | The minute of each thing the trial asks about: first shop, first building signed over and joined, first inspector, blocks won, rooms closed. F1 shows it, and it goes to the console. |
| `Farewell` | `ui/farewell.gd` (`Farewell`, + `office_sign.gd`, `certificate.gd`, `farewell_settings.gd`, `inspection/clerk.gd`) | The end of the district: once a block is LEFT and the player is in the city, the HUD goes, the camera finds a view of the last office (`SeeThrough.look_through_to` turns what hides it to glass), its lights go out, the `Clerk` (an `Inspector` in a grey suit, with a suitcase) drops the keys, the sign turns over (`skip` on any press), then the `Certificate` with the Secretary's card and the buttons, "Next district" first where `StageProfile.next` names one (the papers slide off, `LoadingScreen.go` slides in). `StreetPhoto` (`ui/street_photo.gd`, a `HousePhoto`) hangs beside it: of all sights of `StreetLife` and `EdictShow` the one from which most of their spots are seen. While the player is in a house or a paper is open somebody knocks, for `knocks_for` seconds at most. Headless it only begins when a check calls `begin`. Saved until it was read. Texts, seconds and sizes in `data/farewell.tres`. Where floors were sealed (`StageProfile.sealed`) the end is another one: `LastSeal` (`ui/last_seal.gd`, `Part`), the clerk seals himself in behind a `LastDoor` (`props/last_door.gd`) and the hand pulls the paper out (`press`, `pull_to`, `release`; a click does it all), or after a while he takes the window; then `Seals.let_fall` for all floors, and the certificate. Numbers and lines in `data/last_seal.tres`. `StreetPhoto` shows a `Sight` through `HousePhoto.frame` with its `caption` (halos are left out: `ArtStyle.SCREEN_LAYER` is only for the player's own view). |
| `Stamps` | `stamps.gd` (`Stamps`, + `ui/stamp_row.gd`) | The six stamps on the certificate (`Stamp`, `is_earned`; `before` what earlier cities had, `fresh` this one's): watches the game for them, counts inspectors thrown, people `housed`, when it was won, and whether something thrown hit a pigeon. On the last office's giving up `file()` writes them to `user://trial_stamps.cfg`, where they stay from game to game (`all_earned`, `to_go`, static, for the title). The file keeps the name of the city each was earned in (`earned_in`). `StampRow` draws six dashed rings with their words, thumps only this city's, and says under the hand where another is from. Words, sizes and limits in `data/farewell.tres`. |
| `StageScreens` | `world/stage_screens.gd` | The opening scene: a few text panels (who speaks, what is seen, the line; `DistrictSettings.opening_*`, read through `opening_count`, `opening_speaker`, `opening_direction`, `opening_line`), Next and Skip, over the dimmed, paused world on its own high layer. First run only, remembered in `user://opening_seen`; skipped headless or with `--no-briefing`, shown again with `--briefing`. |
| `ResidentCard` | `people/resident_card.gd` | Debug (B): hover a person to see who they are and lines to family, friends, home, work. |
| `SoundCues` | `sound_cues.gd` (`SoundCues`) | Plays what happened, from the systems' signals: rooms placed, closed and reopened; coins when `Treasury.money` jumps by `coins_min` or more at once; pages when paperwork is spent (not the Reps' upkeep); an inspector sent, stamping (`papers_shown`), short, thrown, giving up; a building taken, a Rep or the Fixer trained, a block complete, a key building opened, a district won, a mark refused. Makes every button click (`Sfx.watch_buttons`). Sound only. |
| `DebugPanel` | `debug_panel.gd` | Testing shortcuts and a per-minute log of money and paperwork in and out, hidden until F1. Not part of the game. |
| `WarmUp` | `world/warm_up.gd` | Shows once, behind the loading card (`LoadingScreen` calls `begin`), what only appears later: a coloured light over the city, a see-through building, a room's picture. Shaders are made when first needed, so without it the first of each freezes the game. **A new effect with a material of a new sort (transparent, glowing, a shader of its own), or a first light of its kind, goes into its list.** |
| `HUD` | `ui/desk.gd` (`Desk`, + `hud.gd`, `ui/exposure_dial.gd`, `ui/ui_icon.gd`, `ui/strike_label.gd`, `help_label.gd`, `mission_card.gd` with `minutes_lookup.gd` (what it looks up in the city) and `secretary_news.gd`, `world/building_tooltip.gd`) | The interface, "the god's desk" (the UI brief, https://claude.ai/artifact/4qD14ZmN72zLYAEY7DeaL2; built in five steps, 0.32.0 to 0.38.0). A CanvasLayer with one full-screen `Desk` Control that carries the Theme (`data/ui_theme.tres`: tape, index card and kraft tag as 9-slice `StyleBoxTexture`s, the fonts in `assets/fonts/`, type variations `TapeStrip`, `Slip`, `Tag`, `HintTape`, `SlipLabel`, `TagLabel`, `TagLabelFlip`, `Number`, `Rate`/`RateUp`/`RateDown`, `Spent`, `Caption`, `Heading`, `SlipTitle`, `SlipText`, `InkBar`, `PinkForm`, `PinkHeader`, `PinkAdvice`), dims while paused and writes the version. Scripts set `theme_type_variation`, never colour overrides; what can be pressed has a thick lower edge that sinks under the finger (`Ink.button`, `TapeButton`, `KraftButton`, `YellowButton`), a paper that only says something is flat (`Ink.paper`), and news on the city is torn (`Ink.torn`); nothing to read is under 16 px. `IconText` / `IconLabel` (`ui/icon_text.gd`, `ui/icon_label.gd`) write lines with little pictures in them ("{person}", "{no_mail}" crossed out, "{~330}" struck out words; `UiIcon`, `assets/ui/icons/`). `Hud` is the tape strip top left (paperwork, money, the pull, the row of blocks, `ui/block_row.gd`), each in a `StripSlot` (`ui/strip_slot.gd`) that is empty until the thing means something, with `PayScrap` (`ui/pay_scrap.gd`) hanging under the money: the holiday pay, a sentence for eight seconds the first time, then "extra $1.5/s, ends in 1:12", and at the end what is gone, in one row with `NextScrap` and `GrantTag` (`UiSettings.money_row_*`: a line high each, 14 px under the strip, on tape); the strip itself only ever says what comes in now. `ExposureDial` top right ("next: 2 in 1:00" under the eye, and marks with more on the ring; until the first exposure only the clock on a scrap; the hand on it shows `BuryButton`); `HelpLabel` (`help_label.gd`) the strip at the bottom right (its button is a "?" after ten minutes) and, on H, `HelpCard` (`ui/help_card.gd`), four pictures of what the hand can do; `MissionCard` the next step, one at a time, latched, with the blocks' wishes as photographs (`WishRow`, `ui/wish_row.gd`) (texts in `data/districts.tres`, "Missions"), with "Show me" (`show_asked`) while the house it is about (`_house_to_show`) is out of sight, a photograph of the office to click where a block is to be chosen (`OfficePhoto`, `ui/office_photo.gd`, a `HousePhoto` from the front), with the two ways to win a block as two cards (`ui/two_ways.gd`, `TwoWays`; a click flies to the office where that way goes on and opens its tags, `way_asked`); the Secretary, touched, says the step, and after that has news (`DistrictSettings.secretary_news`), said like everything else on the line; `BuildingTooltip` the kraft tag beside the building under the hand (`pointed`; a click on it is one on the building, `HandTools._on_house_paper`, and its yellow foot says what that opens), of an office with the picture of what it holds behind tape; over the block being won `Petition` (`ui/petition.gd`) speaks instead: a line for each building with its price, signed as they join, and the yellow button that signs for the next one (`PayButton`); on the side where no house of yours lies, else folded to the next line until the hand is on it; `RefusalNote` a finger wag and why; `AuditForms` City Hall's pink slips (`PinkSlip`, `ui/pink_slip.gd`): rows of one height (`UiSettings.form_size`), an `AuditForm` for one inspector out, and for two or more one paper, `MenSheet` (`ui/men_sheet.gd`), a line each (the list keeps still while the hand is on it, and where one has gone a gap stays until a second after), one `NeighbourSlip` for all who pass for neighbours (a click flies to the nearest of them); a second click brings the old view back; `Spill` (`ui/spill.gd`) lets sheets and buttons fall off a number that is full; `JoinOutline` (`ui/join_outline.gd`, the node `Outline`) the outline round the house that joins next (`HouseLine`, `ui/house_line.gd`: every line round a house is one, thin and dashed where something stands before it), which is its bar (it springs open when the house comes over), with one paper beside it: no label may lie there (`off(rect)`, asked by `DeskFrame.inside`). Where the hand can hurry that house the paper is a button (`is_on_button`; the hand on it holds the door), and the hand a little beside the house helps it too, never the neighbour it is on (`UiSettings.join_beside`, `Campaigns.beside`); `TakeoverBars` (`needed` is that house) one line of tape over whatever else is signing over, being taken or joining ("send a Rep to it" is a button: with none free it opens the planner with a Rep Center in the hand); `NeedFlags` (`ui/need_flags.gd`) a picket sign on a roof with something missing (`Shortages.lack_of`, drawn by `MissingSign` as a dashed red gap with the thing in it, with how many stay away), how far the builders are ("3 of 9"), or "A whole house for you. Furnish it?" (from far only its brass key, `ask_key`) over the neighbour of a house that asks (`Askers`), which is a button; all but the open one a line high (`_is_folded`); `WishCards` (`ui/wish_cards.gd`, the node `Wishes`) a pin with the picture of what a block wants on its office, and as the open paper the card beside it (`speaks_for` a block: then no other label does; `draw_picture` a wish's picture, `draw_tick`), a click on it opens the petition (`Petition.open_for`), which has the wish as a slip with one button; `WishHelp` (`ui/wish_help.gd`) is what that button says, costs and does (`button`, `price`, `why_not`, `go`), the slip's link too; `HeardNames` (`ui/heard_names.gd`) flies the name of who heard a word from the Fixer's bar to the petition; `HeldCards` (`ui/held_cards.gd`) a pin on its roof with the picture of the room (or the envelope) an office holds over a red foot, from the step that asks for a block on (the words are on `BuildingTooltip`; a card only while one falls the papers in `step_back` go; `under(rect)` is what a label must keep off; a click on it is one on the office, and it has no tape once the Fixer opened that: then `OpenedTape`, `ui/opened_tape.gd`, lets it fall off the building); `AppealLabel` (`ui/appeal_label.gd`) the time left for the ribboned building ("taken back in 1:14" on its roof, the open card beside it has the bar of the race, `Appeals.race_share`, `points_missing`) and `AppealAnswers` (`ui/appeal_answers.gd`) the kraft tag with the four answers (a click on that house, its label, the ring, the clerk or any house of that block you don't plan opens it, `open`); `WayHome` (`ui/way_home.gd`) the tag that points to the headquarters when no house is on the screen; `PlanEdge` (`ui/plan_edge.gd`) "PLAN US" at the edge for a house that has waited out of sight; both sit at the edge through `EdgeLabel` (`ui/edge_label.gd`), one at a time; `PlotPapers` (`ui/plot_papers.gd`, the node `Plots`) everything written over a lawn: the sign "What goes here?" (`HandSign`, `ui/hand_sign.gd`, also under `NeedFlags`), the four cards with their photographs (`PlotPictures`), the tag of what stands there and the undo photograph; the camera turns to where the lawn can be seen (`GodCamera.best_view`); `HousePicture` (`ui/house_picture.gd`) the small drawing of a house's rooms on it and on the kraft tag; `TrainingTicket` (a ring that closes over the office, per course), `PeopleMarks` (with the sign of a Fixer on his way, `Citizen.errand_seconds`), `WorldMarks` (what is under the hand) as they say; `Hanging` (`ui/hanging.gd`, the node `Hanging`): whoever hangs from the hand is drawn large there, on paper (`assets/ui/hanging/`, `UiSettings.hanging_of`; his body is hidden, `Citizen.is_on_paper`), nothing is written under him (`rect()`), and let go he shrinks to where he lands; `InspectorSigns` (`ui/inspector_signs.gd`, the node `Signs`) the sign over every inspector and the clerk with his head and what he wears (`Inspector.wears`), which is also the handle to lift him by (`GodHand.handles`; two that would lie on each other stand side by side; a quick click puts him back, `Inspector.put_back`), at the edge when he is out of sight, and the typed name of one who passes for a neighbour; **`SaidLine`** (`ui/said_line.gd`, the node `Said`) is the one place where anybody speaks, at the bottom in the middle, in the planner at the right under the numbers (`RoomEditor.said_room`): face, name and words, one line at a time, the next one waiting 15 seconds at most (`Voice.When`: in turn, answering the hand, or mumbled, which is said only when nobody speaks; `Voice.say_about` adds a link that opens a house), with a speech mark over the speaker; never write what somebody says on a label. `Shouts` (`ui/shouts.gd`, a Node) is what people say to what the hand or the city does to them (thrown, lifted, set down, an office taken, a Fixer too late). Where a kind has several lines pick with `Voice.one_of(lines)`: none comes again before all were heard. **`OpenPaper`** (`ui/open_paper.gd`, the node `Open`, `frame.open`; after the hand let somebody go it opens nothing until the hand was on another house or a sign) knows the one building whose paper is open: the one under the hand or under whose pin the hand is, else City Hall's appeal, the Fixer waiting for orders, the last thing that happened; that one stays folded where it would lie on a man's sign, another house's sign or the headquarters' roof (`_kept_off`). `is_at(house)` says whether to draw the paper, `place(house, room)` lays it beside the house and never on it, `draw_tip` is its edge that points there, `pin(roof)` where everything else stands (`Ink.stick`). **`RoofPosts`** (`ui/roof_posts.gd`, `frame.posts`) is the one post on a roof: whatever hangs over a house asks it for its place (`at(house, rank, alone, roof)`, then `hang`), the higher `Rank` on top; a sign the hand is near stays where it is (`stays`), and for `post_trace` seconds a click where one hung still finds it (`left_at`). Every label pinned to a building asks `DeskFrame` (`ui/desk_frame.gd`, the node `Frame`) where it may be (`inside`, never under the strip or the scraps hanging from it, `top_over`), whether open tags, the slip or the appeal cover it (`is_covered`), whether a paper is open on the desk (`is_open`: only one at a time, whoever opens emits `opened` and `Frame` puts the others away with `put_away`; every label then folds to one short line, `fold`, `draw_fold`, signal `turned`) and whether it may speak at all: a house has one label at a time, the most urgent (appeal, the Fixer's card, the strip, what its office holds, "inspected next"), and the block City Hall appeals for has no other (`is_quiet`). `PaidFeedback` flies buttons and pages from the strip to the building paid for. While three of City Hall's men or their clerk are out (`DeskFrame.is_rush`, `is_rush(after)` for what comes back so many seconds later) nothing else opens by itself: the minutes hang folded on their peg (`MissionCard._put_up`, also while a man hangs from the hand), grants, decrees and the Secretary's news wait. `QuietWatch` (`ui/quiet_watch.gd`, the node `Quiet`): after a while in which nothing happened the Secretary raises a hand ("ask me"), and asked says the slip's line in full. `QuietDesk` (`ui/quiet_desk.gd`): `hush(stay, seconds)` lays the whole desk down but for `stay` (for the yawn, and while the man from the cellar is on the hand), `speak` brings it back. `Pointer`: a paper that hides the glove calls `Pointer.ask(self, on)` and never sets `Input.mouse_mode` itself. Red is only exposure, inspectors and money running out; green-blue (`UiSettings.freedom`) is a block coming over. Numbers in `data/ui.tres` (`UiSettings`). |

World objects, each self-contained and built in code: `citizen.gd`, `taxi.gd`, `swaying_tree.gd`,
`door.gd`, `litter.gd`, `pigeon.gd`.
`building_visual.gd` merges Kenney facade modules into one mesh per building.
`building_box.gd` (`BuildingBox.size_of`) reads a building's box from its collision shape.
`shared_meshes.gd` (`SharedMeshes`) hands out low-poly primitive meshes shared by every instance.
`batched_mesh.gd` (`BatchedMesh`) is a MeshInstance3D drawn together with all others of its mesh
and material: doors, litter, trees, pigeons, taxis and street props use it. `City` holds the
`MeshBatches` (`mesh_batches.gd`), one `MeshBatch` (`mesh_batch.gd`, a MultiMesh) per pair; a batched
mesh hands over its place when it moves. Set its mesh and material before it enters the tree. An
outline, a blend shape or a material of its own needs `stand_out(true, why)`, and hiding its parent
does not hide it.
`sfx.gd` plays every sound: `play(tree, where, event)` in the world, `ui(tree, event)` on the screen; an event plays a random one of its files in `data/sounds.tres` (`SoundSettings`: the desk's own set, or with `use_desk_set` off Kenney's; the desk's never wander in pitch, they are in the music's key), or, with none set, the old sound made in code (surfaces, rain, fire, chimes). `watch_buttons(tree)` makes every button click; `ambience(seconds)` makes the city hum. The autoload `BackgroundSound` (`background_sound.gd`) plays the hum and the hold music behind every scene, paused or not (bus `Music`, `data/audio_buses.tres`); `until_beat()` lets `SoundCues` start the tunes in time with the song. The wheel (`HandTools`) and the room editor call it directly.

Groups used for lookups: `citizens`, `buildings`, `doors`, `god_grabbable`, `shops`,
`wind_reactive`, `no_toon`.

Physics layers (bit values in code): 1 = world (ground, buildings), 2 = citizens,
3 (4) = props (taxis, trees, litter), 4 (8) = critters (pigeons, as Area3D so the hand's wind
query finds them). The hand finds what to pick and what to blow on with physics shape queries
around itself, never by scanning a group.

### Art style (autoload `ArtStyle`, `scripts/art_style.gd`)

Gameplay code creates plain `StandardMaterial3D`s; `ArtStyle` swaps them for the toon shader
once, the frame after a mesh enters the tree, and draws depth of field, tilt-shift and the
colour grade over the screen. Gameplay must not know about the shader. One rule: code that
changes a mesh's `material_override` later (a burnt building, the belief debug tint, a planning
overlay) calls `ArtStyle.restyle(mesh)`. Colour changes on a plain material are synced
automatically. The blur is drawn over what is seen through: a transparent mesh that must stay
(it vanishes wherever the picture is blurred) needs the highest `render_priority` (`PlotModels.paint`),
or alpha scissor, which makes it solid (`shaders/chalk.gdshader`). `V` toggles the style. The god's hand and anything in group `no_toon` are left
alone. Tunables: `data/art_style.tres`.

### Stage maps (`tools/maplab/`, `data/maps/<stage>/`)

Each stage's city is a map made with the browser Map Lab (https://claude.ai/artifact/3Y7T4pbrZucKNvQnHiFbuC).
`tools/maplab/generator.js` is that page's generator (no view), with one change: a city hall only
where there is a civic district. `node tools/maplab/export_map.js data/maps/slums/stage.json`
writes `data/maps/slums/map.json`, which the game loads (`CityPlan`). The stage file holds the
Map Lab settings (a map code from the page, `code`, and/or `params`), the scale (real metres to
game metres, 0.5; floors stay full height), the names of the districts, which game district kind
each Map Lab archetype becomes, and the unit rules (`unit_max`, `unit_min` buildings, `unit_gap`
real metres for neighbours across a street). A stage may pick its blocks by hand instead (`blocks`: the
generator's building numbers, printed with `--pick`; the player's first; buildings in none are left out), keep a lawn
free in one (`plot`: middle, size and angle in game metres) and cap a building's size (`building_max`, `ordinary_max`). With a `factory`
grid half of the ordinary houses, the widest of each block, are factories; `storey` is the height of a floor. The trial's maps are
`data/maps/trial/` and `data/maps/workers/`. Any scene, check or bot plays another district with `-- --stage=workers`. Each district kind can have a style file,
`data/maps/styles/<kind>.json` (street pattern, land use, building mix, height, ART.md facade style
per building kind), applied before the map is made. Units are the game's blocks (buildings are taken one at a time; a whole block pays a
bonus): a block or a run of one, 8 to 14 buildings in the Slums (97 buildings, nine blocks and the core); each district's core is its own unit (the public building nearest
its middle). The exporter prints the start district's unit count and how far its farthest unit
is from the core, for the Balance Tester. `json` files are in the web export
(`include_filter` in `export_presets.cfg`).

### Map generator (`scripts/mapgen/`)

Makes the layout of a city, with no nodes: `MapGenerator.generate(spec, settings)` turns a
`MapSpec` (seed, streets, plazas, park, district grid, optional fixed archetypes) into a
`MapLayout` (road lines, block kinds, skyline, district per block, an `Archetype` per district,
the start district). Deterministic by seed, so the sandbox can roll fresh maps and levels can
be saved specs in `data/maps/`. `map_preview.gd` (`scenes/map_preview.tscn`) draws one. Archetypes
live in `data/mapgen.tres` (`MapGenSettings`); load it with `load()`, as its array is typed.
`organic_streets.gd` (`OrganicStreets`, with `tensor_field.gd` and `street_tracer.gd`) makes bending
streets from a direction field, as street lines only; the 3D city does not use it yet. A `StreetStyle`
(four of them in `data/mapgen.tres`, grouped from `tools/city_stats.csv` by `tools/cluster_city_styles.py`)
sets how grid-like or winding they are.
Test: `tests/mapgen_test.tscn`.

### Map lab (`scenes/map_lab.tscn`)

A 2D playground for the map generator. `LabMap.build(LabParams, MapLabSettings, MapGenSettings)`
makes districts with `MapGenerator`, streets with `StreetTracer` over a `DistrictField` (a
`TensorField` in which each district lays out its streets in the `StreetStyle` its archetype's
`LandUseMix` names), joins ends that stop short (`EndJoiner`), finds blocks by painting the streets
on a grid (`CityBlocks`) and gives each a `LandUse.Use` (`LandUsePlanner`). `map_lab.gd` draws it,
`LabPanel` is the menu (sliders listed as `LabSlider`s), `LabCamera` zooms and pans. Pure data up to
the view, so `tests/map_lab_test.tscn` checks the same maps. Tunables: `data/map_lab.tres`.

### Room designer (`scenes/room_designer.tscn`)

A tool scene for the Artist and Eilam, opened from the title screen ("Room Designer"); "Done"
returns. It furnishes each room kind (`data/rooms.tres`; one level, `RoomDesign.LEVEL`, kept in the files) with the
Kenney Furniture Kit (`assets/models/kenney_furniture/`, CC0, with the side-view icons the
Artist's browser editor used). `room_designer.gd` (`RoomDesigner`, a CanvasLayer above the art
style's screen layer) is the screen, laid out on a `CuttingMat` (`ui/cutting_mat.gd`, the room editor's too) the way a
`DesignerLayout` says (three in `data/room_designer.tres`: a PC, a phone lying, a phone standing; a small window
gets a phone's, in its own points): `furniture_page.gd` (`FurniturePage`) the drawer with its tabs Furniture, Decor
(`decor` pattern), Walls and Floors (`FinishSwatch`), sorted by sort of room (`sets`), handmade pieces first (its pictures are
photographs of the models, `furniture_pictures.gd`, `FurniturePictures`); `designer_bar.gd` (`DesignerBar`) Undo, Room file, Done;
`piece_tag.gd` (`PieceTag`) the kraft tag over the picked piece and `piece_card.gd` (`PieceCard`) its sliders (they only emit signals);
`designer_preview.gd` the 3D view in its own world, over the whole mat: put a piece on a floor and drag it. `RoomCamera` fits the room to its
place on the screen from any side, `RoomAim` is what a ray meets, `FloorSquares` the grid lines, `PieceMarks` the line round a piece, `Pinch` (`ui/pinch.gd`, the city's too) two fingers.
How a piece is placed (`FurnitureCatalog.Place`, `place_of`): FLOOR pieces take whole grid squares
(their footprint, turned in quarter turns) on lit places of their row and never overlap
(`furniture_spots.gd`, `FurnitureSpots`: `squares`, `area`, `fits`, `move_to`, `settle`); WALL pieces
slide along the back wall (`hang`); SMALL things (the `small` name pattern, or no wider than
`small_max`) snap to `snap` anywhere and rest on surfaces. A model may have a sidecar
`<model>.place.json` beside its glb (`type` floor/small/wall, `scale`, `footprint` [x, z] metres,
`front` quarter turns, `wall_height`, `surface`, `slots`), which wins over the settings' lists.
Models are drawn their place's `scale` times (default `furniture_scale`: the Kenney pieces are
about half true size, and the room files store unscaled sizes); `furniture_catalog.gd` each model's scene (Kenney's in `model_folder`, the Artist's Blender pieces, `artist_models`, in `artist_folder`), icon, size from its meshes, groups, its `Place`, `new_item` and `rest_height` (stacking); `name_of` is the name on screen (`shown_names` in the settings, or the file's name in words) and what the search looks in; `retired_models` still load but are not on offer;
`room_shell.gd` (`RoomShell`) the box a room stands in, here and in the game's pictures, dressed in a `RoomFinish` for the walls and one for the floor (`RoomFinishes`, `data/room_finishes.tres`; a paper's picture is one bay wide and one floor high, a floor's repeats both ways; `in_kind_color` ones are in greys; the first of each is what a room has by itself). Scale D: a floor is 3.2 m high and a room 3.5 m deep (`RoomDesignerSettings`, and `RoomSettings` for the dollhouse's shape);
`room_design.gd` (`RoomDesign`, `Item`) the design and its file, format 1 as the Artist set it, plus the names of its `paper` and `ground`
(x per cell to the item's middle, y above that floor, z from the room's middle, back negative; a file from a deeper room keeps its distances to the back wall);
`design_store.gd` keeps every design in `user://trial_room_designs.json` at once (the Alpha's own `room_designs.json` is read once), starts from shipped
files in `data/rooms/designs/` (`room_<id>_L1.json`, the Artist's), and hands files out (a download in the
browser, `user://room_files/` on a PC) or reads one back (the page's file picker, or a
FileDialog). The game shows these designs in the room
editor (`RoomPictures`). Tunables `data/room_designer.tres`. Test:
`tests/room_designer_test.tscn`.

### Title screen (`scenes/title.tscn`, the main scene)

`title/title_screen.gd` (`TitleScreen`, a CanvasLayer) builds City Hall's Form 1-A in code: a
clipboard over a still of the model city, with Continue (only with a saved city; struck through when this build can't read it), New Game (`main.tscn`; asks on its own row when it would replace a city), a small line that starts in the second district, Room Designer, Settings
(the next sheet, Form 1-B), Credits (a memo pinned beside it) and Quit (not on the web). A line of
the form is a `FormRow` (`form_row.gd`: tick box, highlighter, pencil and red tick; also the
settings' toggles), a volume a `RulerSlider` (`ruler_slider.gd`). Headless, or with a `--shot`
argument, it goes straight to the game, so the checks and screenshots run as before.
**The browser gets the game in two packs.** `index.pck` holds what the title and the game's code need; the
folders `tools/pack_later.gd` lists (furniture, props, lawns, wallpapers) are left out of the `Web` preset
(`exclude_filter`) and come as `later.pck` while the title is read. `title/head_start.gd` (`HeadStart`, at the root)
fetches and mounts it, then loads the game's files one a frame, so New Game finds them ready; `LoadingScreen`
waits for it. **Nothing the title shows may use a file of those folders**, and a new heavy folder belongs in both
lists. The Windows build has it all in one.
The board is `Clipboard`, a sheet on it a `FormSheet` (headers, labels, gaps), Form 1-B `SettingsSheet`, which the Esc menu opens too.
`ui/loading_screen.gd` (`LoadingScreen.go(tree, scene)`) is the card between scenes: it loads the scene's files one by one between frames (the web has no threads) and ticks a box for a real share of them, then for the scene built and drawn; it stays up while anything is in the group `LoadingScreen.STILL_BUILDING` (`Surroundings`).
`title/player_settings.gd` (`PlayerSettings`) keeps the sound and music volumes, full screen and the
art style in `user://settings.cfg` and applies them at start. Texts, sizes and the credit lines in
`data/title.tres` (`TitleSettings`); looks are type variations in `data/ui_theme.tres` (`FormRow`,
`Memo`, `TapeButton`, `Handwriting`, ...). Add the CC-BY lines of `art/kits/CREDITS.md` there when
one of those models goes into the game.

### City-planning sandbox (`scenes/city_planning.tscn`)

A separate scene with no god and no people; may become a spin-off game.
`city_model.gd` is the pure model (no nodes): blocks, lots, zones, landmarks, growth, metrics.
`road_network.gd` is the street graph, `terrain.gd` the land, `planning_examples.gd` the three
example plans, `planning_visuals.gd` the placeholder looks, `planning.gd` the scene, tools and UI.
Tunables: `data/planning.tres`.

### Tunables

| File | Script (class) | Covers |
| --- | --- | --- |
| `data/stages/<id>.tres` | `StageProfile` (+ `HouseTenant`s) | **everything that makes one district another**: its map, the offices' names and what they hold, the pull's price and step, what the Fixer's actions fill, when and how many inspectors come and what they ask, rooms open from the start, tenants, the lot of the house that comes along and the stray one, blocks to win, the goal's words. `StageProfile.now()` is the one played (`choose` before the city is made: title, Continue, the save's header says which); `load()`ed |
| `data/hand_settings.tres` | `HandSettings` | hand and camera feel |
| `data/balance.tres` | `Balance` | starting paperwork, how exposure fades |
| `data/decrees.tres` | `DecreeSettings` | the floors decree: costs and limits |
| `data/growth.tres` | `GrowthSettings` | the add-a-floor animation: its poses, puffs, papers, chips and window lights |
| `data/people.tres` | `PeopleSettings` | residents, names, walking, bodies on the street |
| `data/archetypes.tres` | `ArchetypeSettings` (+ `ResidentArchetype`s) | the eight archetypes: where they live and work |
| `data/units.tres` | `UnitSettings` | ranks (names, colours), training times |
| `data/art_style.tres` | `ArtStyleSettings` | cel shading, shadow levels and tints, depth of field, tilt-shift, colour grade, the colour left while paused |
| `data/lighting.tres` | `LightingSettings` | tone mapping, exposure, sun and sky fill by day and night (`City.set_daylight`) |
| `data/planning.tres` | `PlanningSettings` | planning model |
| `data/surroundings.tres` | `SurroundingsSettings` | land, river, outer neighbourhoods, clouds, haze |
| `data/city_props.tres` | `CityPropsSettings` (+ `PropKind`s) | which Meshy props go where, how many, how bags squash, building-state and poor-district props, the taxi model |
| `data/districts.tres` | `DistrictSettings` | district kinds and their wealth, borders, key buildings' signs, block rings, mission texts, the opening scene |
| `data/fixer.tres` | `FixerSettings` (+ `FixerActionSet`s of `FixerAction`s) | the Fixer at key buildings: what quiet and loud actions cost and fill, the exposure gate, what an inspector at the door takes, each key building's own actions and jokes |
| `data/city.tres` | `CitySettings` | floor height, glass kinds, street and ground colours, trees, taxis, litter, pigeons |
| `data/last_seal.tres` | `LastSealSettings` | the second district's ending: door, paper, wax, the clerk's times and lines |
| `data/farewell.tres` | `FarewellSettings` | the end of the district: the show's seconds, the sign, the clerk, the certificate and the Secretary's lines |
| `data/treasury.tres` | `TreasurySettings` | starting money, tick |
| `data/economy.tres` | `EconomySettings` | residents, the holiday pay, the stores, training time, the god's attention |
| `data/pull.tres` | `PullSettings` | how long a building takes to join, the form, the line of neighbours (the prices are `StageProfile`'s) |
| `data/wishes.tres` | `WishSettings` (+ `WishKind`s) | the neighbours' wishes: from when, how many houses sign anyway, the gap once it is true, the Fixer's quarters, each kind's words |
| `data/campaigns.tres` | `CampaignSettings` | signing over, a Rep's speed, taking an office |
| `data/grants.tres` | `GrantSettings` | City Hall's grants: what one costs, gives and takes, its tag, form and envelope |
| `data/surprise.tres` | `SurpriseSettings` | the surprise inspection: from when, how near, its seconds and words, doors, blinds and the card |
| `data/favour.tres` | `FavourSettings` | the man in the cellar: when he comes, what he does, his words, the hatch |
| `data/sills.tres` | `SillSettings` (+ `SillKind`s) | what hangs under the windows: prices, shares, the hop and the fall, nails, the cameras' eyes, the view and its cards |
| `data/street_life.tres` | `StreetLifeSettings` | what free blocks do to their street: when, the Secretary's lines, door colours, the cafe's measures and guests, the chalk drawings |
| `data/edicts.tres` | `EdictSettings` | the god's decrees: sizes, places, colours, the queue, the ghost, the cards and fans, their pictures, the Secretary's lines |
| `data/shrine.tres` | `ShrineSettings` | the house somebody left you, its candles, the hand on the desk, the yawn: price, reach, seconds, words and looks |
| `data/along.tres` | `AlongSettings` | the house that comes along: the question, who carries it and how, the arrival, its licence, the gifts, the road card |
| `data/inspectors.tres` | `InspectorSettings` | exposure from work and takings, how many more come with it, coming back, the inspector's walk, patience and look, his red tape, burying the file, the notes |
| `data/appeals.tres` | `AppealSettings` | City Hall's appeals: after which blocks, the clerk's times, what an answer costs, his lines, the ribbon, footprints, label and tag |
| `data/plots.tres` | `PlotSettings` (+ `PlotKind`s) | the special plot: places, prices, visitors, what each kind gives, its words, the lawn, the cards |
| `data/rooms.tres` | `RoomSettings` (+ `RoomKind`s) | the room kinds (shape, price, upkeep, what each gives, where it fits, what it must be next to), the stairs, upkeep and reopening, the grid (bay width, floor height, limits), the stores with no room built, the refund, the Office's first rooms and its steady prices |
| `data/seals.tres` | `SealSettings` | the sealed floors: prices, exposure, what is behind them, and how paper and wax look on the street and in the planner |
| `data/dollhouse.tres` | `DollhouseSettings` | the room editor's look: mat, house, stairs, labels, peg people, tracing paper, the room pictures (camera, light), palette, totals card |
| `data/saving.tres` | `SavingSettings` | how often the city is saved, how long a replaced one is kept |
| `data/sounds.tres` | `SoundSettings` | which files each sound event plays (Kenney's set and the desk's, `use_desk_set`), volumes, pitch spread, how far sounds carry, the city hum, the hold music and its rests, when money clinks |
| `data/title.tres` | `TitleSettings` | title screen: the forms' texts, places and colours, credit lines; the loading card and its tips; the head start |
| `data/said.tres` | `SaidSettings` | who speaks: faces, names, what they shout, how long a line stands; `load()`ed |
| `data/ui.tres` | `UiSettings` (+ the Theme `data/ui_theme.tres`) | the interface: colours, refresh, pause dim, signs and menu (texts, places), the labels in the city, tape strip, paid actions, action tags (size, arc, places per action), cuff tag, exposure dial, minutes slip |
| `data/room_designer.tres` | `RoomDesignerSettings` | room designer: furniture scale, snap and grid, small things, a place's size, the furniture list and groups, surfaces, wall heights |
| `data/room_finishes.tres` | `RoomFinishes` (+ `RoomFinish`es) | the wallpapers and floors on offer |
| `data/mapgen.tres` | `MapGenSettings` (+ `Archetype`s) | the neighbourhood kinds the map generator places |
| `data/map_lab.tres` | `MapLabSettings` (+ `LabParams`, `LabSlider`s, `LandUseMix`es) | map lab menu, land use per archetype, block finding, colours |

### Who owns what

The studio has four standing role threads. All code here belongs to the Programmer.

| Area | Files | Owner thread |
| --- | --- | --- |
| Design, research | `docs/GDD.md` | "מעצב המשחק" (Game Designer) |
| Balance: simulations before a system is coded, the numbers the Designer briefs | `tests/pace_sim.gd` findings, sim artifacts | "בודק איזון" (Balance Tester) |
| All code, tests, builds, the `alpha` branch, the web export, `CLAUDE.md`, `CHANGELOG.md` | everything else | "המתכנת" (Programmer) |
| Look, 3D assets, shaders' art direction, UI art | `docs/ART.md`, `assets/` | "האמן" (Artist) |

The Programmer builds only what the Designer briefed or Eilam asked, and asks the Designer
when the design is unclear.

Role threads in the project can message each other; a session outside the project cannot, so
for it the documents are the channel. Either way, decisions by Eilam
go into the Designer's page (synced to `docs/GDD.md`) and `docs/ART.md` the day they are made, with what
each thread owes; read both before starting work.

### Standing decisions (Eilam; the full text is `docs/GDD.md`, synced from the Designer's page)

**The design is now the economy of Eilam's own document (2026-12-23): GDD sections 1 to 11, built
on this branch as a trial.** The list below still describes the previous economy, which `main` and
`alpha` keep until Eilam has played the trial. On this branch the GDD and the trial brief win; what
still holds of the list is the comedy, the hand, the pause, "it must work when ignored", and the
names on screen.

The Designer's page is the design; the GDD's last section says what is built. In short:

- **The story**: a god against the bureaucracy, a comedy, in two ways: control (take the offices
  over) and freedom (a real majority). Considered, not a fast takeover: do not tune it to go
  faster.
- **The model**: followers are a number per building in one pool; people work where they live
  (clerks make paperwork, sellers money); a Rep (capped) fills a building's bar and stays as
  its Manager; inspectors come from key buildings and are paid in paperwork or carried off by
  the hand; the Fixer opens a key building, which becomes an office; rooms are fitted into
  every building's grid and set room, slots, ceilings and upkeep. Win: 80% of the key buildings,
  or 30% of them and 60% of the district's people.
- **Buildings are taken one at a time**, only next to one you hold; a whole block pays a bonus.
  No empty or abandoned buildings, ever. Nobody is converted in the street.
- **The hand** lifts only Reps, the Fixer and inspectors; where it sets one down is what they
  do. Prefer that to adding wheel slices. Pause is the player's own; nothing pauses by itself.
- **It must work when ignored**: a building never opened in the room editor still works.
- **Only the Slums** until its loop is good, and it is the teaching stage: basic homes only.
  Every later district brings one new idea (Eilam, 2026-12-23); before a second stage the
  per-stage numbers move into one profile.
- **Decided, not built** (GDD section 9; section 14 is what is built): the planner inside the
  building as a doll's house, advanced and luxury blocks, fear and impression as two dials,
  outside decorations, divine powers paid in faith from a Shrine that City Hall fines (GDD
  section 6), stamp and tear.
- Names on screen (the code keeps the old identifiers): `BELIEVER` a Member, `MISSIONARY` a Rep,
  `PRIEST` a Clerk, `HIGH_PRIEST` the Secretary, `AGENT` the Fixer, the cult the Committee;
  `Faith.belief_pool` is the paperwork, `Campaigns` are Reps at work.
- `docs/GDD.md` is a copy of the Designer's page (the link is at its top) plus the Programmer's
  section on what is built. If Eilam
  says the design changed and the copy has not, read the page with the Artifact tool and sync.
- Tell Eilam in a line what you are about to do before long work, and what happened after. He
  wants to be shown, not told at length.

### The Alpha build

The Alpha is the build Eilam plays. It is the branch `alpha`. Eilam never opens the Godot
editor, so every Alpha must be playable in the browser.

- **Browser (the main way):** https://eilamshahaf-droid.github.io/balck-and-white-3/
  `.github/workflows/alpha-web.yml` builds the `alpha` branch but runs on every push to `main`
  (GitHub lets only the default branch deploy to Pages), so push `alpha` first, then `main`;
  it can also be started by hand from `main` (workflow_dispatch). It downloads Godot and
  its web templates, exports the `Web` preset (`export_presets.cfg`, no threads so GitHub
  Pages needs no special headers; the web always uses the Compatibility renderer) and
  publishes it on GitHub Pages. Check that the run is green after each Alpha push.
- **Windows (for the heavier art):** https://eilamshahaf-droid.github.io/balck-and-white-3/Godministration-windows.zip,
  built by the same workflow from the `Windows Desktop` preset (one .exe with the pack embedded,
  `application/modify_resources=false` so no rcedit is needed) and published next to the web build.
  To export it locally, put `windows_release_x86_64.exe` from the 4.4.1 templates beside the web template.
- **Download (fallback):** https://github.com/eilamshahaf-droid/balck-and-white-3/archive/refs/heads/alpha.zip
  always gives the branch's newest commit. Also keep `/mnt/project-files/builds/alpha.zip`
  in step with it.

To refresh the Alpha: bump the version (see Versions), merge the work into `alpha` and push
it, then push `main`, tag, check the workflow run, then open the page and play a minute. To test a web build
before pushing, export it locally with
`godot --headless --path . --export-release Web build/web/index.html` (needs the
`web_nothreads_release.zip` template under `~/.local/share/godot/export_templates/<version>/`),
serve `build/web/` with `python3 -m http.server` and open it in Chromium.

Text resources stay text in the export (`editor/export/convert_text_resources_to_binary=false`
in `project.godot`): converting a `.tres` whose typed array holds a custom class drops the
properties after that array (the residents lost their names and the web build crashed).

Do not rename or delete the `alpha` branch, or the links break.

## Coding rules

These are binding for every change.

### Style

- Follow the official [GDScript style guide](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html):
  tabs, `snake_case` functions and variables, `PascalCase` classes and nodes,
  `CONSTANT_CASE` constants, `_private` names with a leading underscore, lines up to 100
  characters, and the standard order of a script (signals, enums, constants, exports,
  public vars, private vars, onready vars, `_ready`, other virtuals, public methods,
  private methods).
- **Static typing everywhere**: every variable, parameter, return value and loop variable that
  is not obvious from `:=`. Give a resource preload its type
  (`const S: HandSettings = preload(...)`), not a bare `const S = preload(...)`.
- Give every script that other scripts talk to a `class_name`, and type references with it
  (`var city: City`, not `var city: Node3D` plus duck typing). Avoid `get()`, `has_method()`
  and untyped `Dictionary` records where a typed class would do.
- Load a `.tres` whose typed arrays hold a custom `Resource` class with `load()` at run time,
  not a `const` `preload()`: the parse-time preload loads the element script before its
  `class_name` is registered and breaks the typed array.
- Don't index an array or call a method on a property of a `const` preloaded settings
  resource (`U.rank_titles[i]`, `S.kinds.size()`) when the `.tres` doesn't store it: in the
  editor the parser folds it to null and the script fails to load there (the game still
  runs, so only `--import` shows it). Give the settings class an accessor
  (`U.title(i)`) instead.
- Comments explain why, not what. No dead code, no commented-out code, no unused files.

### Structure

- Small, focused scripts and scenes. One system per script; split a script when it passes
  roughly 400 lines or mixes jobs (model, visuals and UI belong in separate scripts).
- Systems talk through **signals**, not hard references. A child never reaches up with
  `get_node("../Something")`; the parent wires it, or it emits a signal.
- Autoloads only for truly global systems (today: `ArtStyle`, `BackgroundSound`).
- Keep visuals separate from logic, so real art can replace placeholders without touching
  gameplay.

### Tunable numbers

- Every number a designer might want to change lives in a `.tres` resource under `data/`,
  as an `@export` on its settings class, never hard-coded in a script. Constants are only for
  true constants (physics layer bits, array indices, maths).

### Performance

Target: a steady **60 fps on a mid-range PC**, and the game must also run on the
**Compatibility renderer** (OpenGL), not only Forward+.

- Nothing in `_process` / `_physics_process` that allocates or searches: no
  `get_node`, `find_children`, `get_nodes_in_group`, `load`, new arrays/dictionaries or string
  formatting every frame. Cache references in `_ready`, keep lists up to date with
  signals, and update UI text only when the value changes.
- Repeated objects (trees, people, cars, litter, windows, props) use **MultiMesh** or at least
  share one `Mesh` and one `Material` resource. Never create a mesh or material per instance.
- Keep primitive meshes low-poly (set `radial_segments` / `rings` on `SphereMesh`,
  `CapsuleMesh`, `CylinderMesh`; the defaults are thousands of triangles each).
- Far objects simulate and animate at lower detail (fewer updates, no physics, LOD or
  visibility ranges). Avoid O(n²) loops over all citizens; use a spatial grid.
- Turn off `_process` (`set_process(false)`) on objects with nothing to do.
- Measure with the Godot profiler and the Monitors tab (draw calls, primitives, script time).

### Versions

The build is "<stage> <major.minor.patch>", set in `project.godot` (`config/release_stage`,
`config/version`) and shown in the HUD corner and the window title. Bump the minor for a new
feature round and the patch for a fix-only build; tag the commit `vX.Y.Z`; head the CHANGELOG
section of the release with the version. Stages in order: Pre-Alpha, Alpha, Beta.

### Before pushing

1. `git pull` right before you push; message the owning thread before changing its files.
2. Run the project headless with no errors and no warnings:
   `godot --headless --path . --debug --quit-after 600` and the same for
   `res://scenes/city_planning.tscn`. `--debug` makes Godot print the GDScript warnings
   (shadowed names, integer division, ...) that Eilam sees in the editor; without it they
   stay silent. They print as `ERROR: '<warning text>'` with no file name, so if one shows
   up, load the scripts one by one to find it. Read the output, not only the exit code: a
   script that fails to compile still exits 0, and the hand test can still print PASS. After adding a `class_name`, run
   `godot --headless --path . --import` once so the class is registered.
3. Run the tests: `godot --headless --path . res://tests/hand_test.tscn` must print
   `HAND TEST: PASS` (it holds buttons by the clock, so run it in real time) and
   `godot --headless --fixed-fps 60 --path . res://tests/cult_test.tscn` must print
   `CULT TEST: PASS` (exit code 0; `--fixed-fps` runs it in ten seconds, not minutes). Add a check there when you add a hand behaviour or change the core loop.
   `godot --headless --debug --fixed-fps 60 --resolution 1280x720 --path . res://tests/monkey_test.tscn -- --seed=1 --steps=3000`
   puts random hands on a half-played city: must print `MONKEY TEST: ... PASS` with no script errors
   above it. Run it with another seed after a change to input or menus, and with `--taken=6` for a
   city with every block won.
   `godot --headless --fixed-fps 60 --path . res://tests/seal_test.tscn` (the second district) must print `SEAL TEST: PASS`,
   `res://tests/shrine_test.tscn` the same way `SHRINE TEST: PASS`, `res://tests/along_test.tscn` `ALONG TEST: PASS`, and `res://tests/sill_test.tscn` `SILL TEST: PASS`.
   `godot --headless --fixed-fps 60 --path . res://tests/save_test.tscn` must print `SAVE TEST: PASS`
   (a city half played is saved, a new one takes it back, and every piece must be the same). A
   system with something new to keep adds it to its `to_save` and `from_save`.
   After a balance change, run the bot both ways and compare with the last CHANGELOG numbers:
   `godot --headless --path . res://tests/pace_sim.tscn -- --way=free --minutes=40` (and `--way=take`).
4. Test the feature you changed. For visual changes, take a screenshot
   (`godot --path . -- --shot=out.png` saves one after 120 frames) and share it.
5. Check that both renderers still start (`--rendering-method gl_compatibility`); for an
   Alpha, also that the web export loads (see The Alpha build).
6. Add an entry to `CHANGELOG.md`: date, what changed, how to try it.
7. Update this file when the structure changes (new system, new scene, new owner).
