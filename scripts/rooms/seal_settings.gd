class_name SealSettings
extends Resource
## The sealed floors of a district (StageProfile.sealed): what opening one costs, what stands behind
## it, and how paper and wax look in the planner and on the street.

@export_group("Opening one")
## Paperwork for the first floor opened with papers, so much more for each one after it, and no
## more than the last number: more can't be kept than EconomySettings.paperwork_cap.
@export var paper_first := 60.0
@export var paper_more := 30.0
@export var paper_most := 180.0
## What tearing the paper off adds to the exposure, and from where on they are watching.
@export_range(0.0, 1.0) var tear_exposure := 0.3
@export_range(0.0, 1.0) var tear_gate := 0.7

@export_group("When City Hall gives up")
## They all fall, one after the other down the street from the last office on: once the camera is
## there (seconds), the first of them so many apart, those after `falls_climb` and `falls_heard` so many.
@export var falls_after := 2.0
@export var falls_apart := 0.43
@export var falls_apart_last := 0.12
## So many of the first have a sound of their own, each higher; and so many more are heard.
@export var falls_climb := 6
@export var falls_heard := 12
## Those are far from the camera, so they are heard on the screen too: the first that falls and lands
## so loud (dB), each one after it so much quieter.
@export var falls_loud := -14.0
@export var lands_loud := -6.0
@export var falls_fade := 0.4
## All those after them come down within so many seconds: nobody hears them any more.
@export var falls_rest := 1.5
## How long one takes to the pavement; its landing begins to be heard so long before.
@export var fall_seconds := 0.6
@export var lands_before := 0.4
## What lies there afterwards (metres): a piece of the paper, one for so many metres of the front and no more than
## that; how far from the wall, how crooked (radians), and its wax.
@export var piece := Vector2(5.2, 1.5)
@export var piece_every := 7.5
@export var pieces_most := 3
@export var piece_from_wall := Vector2(1.2, 3.0)
@export var piece_turns := 0.5
@export var piece_wax := 0.62
@export var piece_color := Color("a98757")

@export_group("What is sealed")
## So many houses, the first to sign over, have it above the ground floor.
@export var above_ground := 2
## The room behind it on the ground floor of an ordinary building, on any other floor, and where
## that one has no place.
@export var behind_shop := &"stationery"
@export var behind_home := &"row_apartment"
@export var behind_small := &"small_apartment"

@export_group("On the street")
## The paper stands so far off the wall, in metres; it is a sheet for about so many metres.
@export var street_off := 0.55
@export var street_sheet := 5.0
@export var street_paper := Color("8c7a62")
@export var street_paper_dark := Color("7f6d56")
## The windows behind it: how much of a sheet and of the floor they are.
@export var street_window := Color("594b3a")
@export var street_window_size := Vector2(0.62, 0.56)
@export var street_seam := Color("4b3e2f")
## City Hall's wax in the middle of the front: how high, in floors, and how thick, in metres.
@export var street_wax_floors := 1.5
@export var street_wax_deep := 0.35
@export var wax := Color("701c1d")
@export var wax_dark := Color("571517")
@export var wax_light := Color("a9393b")

@export_group("In the planner")
## The paper is torn off once it was pulled so much of the floor's width; let go before that it
## falls back.
@export_range(0.0, 1.0) var tear_at := 0.4
@export var fall_back_seconds := 0.25
## How long the paper takes to go: torn off, and with papers, when the wax cracks first for so much
## of it.
@export var tear_seconds := 0.5   # as long as its sound
@export var open_seconds := 0.8
@export_range(0.0, 1.0) var crack_share := 0.35
## What it says under the hand, and on the slips.
@export var reason := "Sealed. Reason: see seal."
@export var open_words := "Open it"
@export var tear_words := "Tear it"
@export var watched := "They are watching."
@export var watched_until := "Under %d%% again."
@export var slip := Vector2(192.0, 43.0)
## In pixels: free at both ends of a slip's lines, from the house to the slips, between the two.
@export var slip_pad := 12.0
@export var slip_beside := 40.0
@export var slip_gap := 10.0
## The hole and the wax were drawn for a floor so high, in pixels.
@export var drawn_for := 84.0
## In a higher floor they grow no more than so.
@export var largest := 1.15
@export var wax_scale := 0.86
## In pixels: the label over the paper, the room's name over its lower edge, the number beside the glove.
@export var label_up := 25.0
@export var words_up := 9.0
@export var beside_glove := Vector2(34.0, 6.0)
## The wax: how far its halves part, how deep they fall, and how far it flies when the paper is torn.
@export var crack_wide := 7.0
@export var wax_falls := 170.0
@export var wax_flies := 260.0
@export var curl := 20.0
@export var puffs := 14
@export var sheet := 112.0
@export var old_tape := Vector2(46.0, 15.0)
@export var paper := Color("9a7245")
@export var paper_dark := Color("8a643a")
@export var fold_light := Color(0.725, 0.561, 0.361, 0.7)
@export var fold_dark := Color(0.478, 0.341, 0.188, 0.7)
@export var seam := Color(0.431, 0.298, 0.157, 0.6)
@export var edge := Color("5a3a20")
@export var torn_edge := Color("d8b98a")
@export var old_tape_color := Color(0.851, 0.773, 0.549, 0.85)
## The room behind it, under its dust.
@export var dusty := Color(0.8, 0.69, 0.53)
@export var dust := Color(0.93, 0.88, 0.76, 0.75)
@export var dashes := Color(0.941, 0.863, 0.722, 0.75)
@export var slip_paper := Color("efe0bd")
@export var slip_grey := Color("c9c2b6")
@export var slip_grey_edge := Color("8a8276")
@export var slip_grey_ink := Color("6b645b")
@export var wax_planner := Color("7d1a1c")
@export var wax_planner_dark := Color("6a1416")
@export var wax_planner_ring := Color("a23a3b")
@export var wax_planner_light := Color("c9595a")
