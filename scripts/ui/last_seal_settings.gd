class_name LastSealSettings
extends Resource
## Tunable numbers and words of the second district's end (`LastSeal`): the last official seals himself in, and
## the hand pulls the paper out. Open data/last_seal.tres in Godot and change values there.

@export_group("The camera")
## At the door: how far away, how high it looks (metres), how steeply and how far from the side (degrees).
@export var near := 8.5
@export var near_high := 1.9
## It looks so far to the right of the door, where the paper comes out.
@export var near_aside := 1.1
@export var near_pitch := 15.0
## The glove beside its usual size, there.
@export var glove := 0.7
## Where in it the paper is held, from the fingertip (0) to the wrist (1).
@export var fist := 0.4
## How wide the camera sees there (degrees), and how much of the street before the door it leaves out (all but so
## many metres): people pass close by it.
@export var near_sees := 48.0
@export var near_shows := 4.0
@export var near_asides: PackedFloat32Array = [0.0, 14.0, -14.0, 28.0, -28.0]
## When the floors of the district fall open: how far away and how steeply.
@export var far := 52.0
@export var far_pitches: PackedFloat32Array = [26.0, 34.0, 42.0]
## And it goes on moving back meanwhile: how far away in the end, how steeply it looks then, in so many seconds.
@export var farthest := 135.0
@export var farthest_pitch := 46.0
@export var moves_back := 7.0

@export_group("The door")
## In metres: the door in its frame, its glass (from the door's foot), how thick the wood is.
@export var door := Vector2(2.3, 3.3)
@export var glass := Rect2(0.32, 1.25, 1.66, 1.75)
@export var thick := 0.14
@export var frame_wide := 0.2
@export var wood := Color("5e2f1a")
@export var wood_dark := Color("44210f")
@export var brass := Color("e0b04a")
@export var shadow := Color("8b7447")
@export var paper := Color("b98d58")
@export var paper_edge := Color("6d4a26")
@export var ink := Color("4a3018")
@export var words := "SEALED"
## The paper across the glass (metres), and the wax at its end.
@export var strip_high := 0.55
@export var strip_at := 1.62
@export var wax := 0.36
## The window beside it: its middle from the door's (metres), and its size.
@export var window_at := Vector2(-3.1, 2.0)
@export var window := Vector2(1.5, 1.7)
@export var window_glass := Color("4a68a8")
@export var open_angle := 1.9
@export var opens := 0.6
@export var shuts := 0.35
@export var shutters_open := 0.35
## How far it jumps at a knock (metres), and how far it bends when the wax sticks (radians).
@export var jumps := 0.05
@export var bends := 0.16

@export_group("He comes and goes")
## Beside an inspector, and how far before the door he stands (metres).
@export var clerk_scale := 1.42
@export var stands := 1.1
## Seconds: out of the door, a look to each side, the look at the roll, back in; and how far he turns.
@export var steps_out := 0.55
@export var looks := 0.45
@export var looks_at_roll := 1.0
@export var steps_in := 0.6
@export var turns := 0.6
@export var bows := 0.22
## From the shut door to his paper, how long that takes to cross the glass, and when the end sticks out.
@export var paper_after := 0.5
@export var paper_takes := 1.3
@export var end_after := 0.9
## The wax touches the glass so long after its sound begins.
@export var stamp_after := 0.07
@export var salute := 0.18
@export var thanks_after := 0.7
@export var leaves_after := 2.9
## He is round the corner so many seconds after he set off.
@export var gone_after := 3.0

@export_group("He knocks")
## Seconds from the wax to the first knock (two with nothing in them), and from the last rap of one to the next.
@export var silence := 2.43
@export var between := 1.5
@export var again := 5.0
## When the raps of each knock are heard.
@export var raps: Array[PackedFloat32Array] = [PackedFloat32Array([0.0, 0.27, 0.53]),
		PackedFloat32Array([0.0, 0.19, 0.38]), PackedFloat32Array([0.0, 0.44, 0.98])]
## The glove is there so many seconds after the paper.
@export var glove_comes := 0.35
## It goes after so many seconds with the mouse at rest, and comes back once that moves.
@export var glove_rests := 1.0
## Nobody touched the paper for so many seconds: he takes the window.
@export var patience := 20.0
@export var window_opens := 0.1
## How far he leans forward as he comes through it (radians).
@export var dives := 1.35
@export var case_lands := 1.15
@export var shoes_land := 2.0
@export var secretary := "He's sealed himself in."
## What he says when he is out; whoever plays the district again hears the next one.
@export var thanks: Array[String] = ["Thank you. That was the last one.", "I brought lunch.",
	"This is not personal. There is a separate form for personal."]

@export_group("The paper")
## In pixels: what sticks out, what more there is, and how much farther the hand must pull for the wax.
@export var end_out := 74.0
@export var end_in_crack := 15.0   # of what sticks out so much is straight
@export var paper_long := 390.0
@export var wax_holds := 80.0
@export var end_wide := 52.0
## The hand is near it, and has it, from so many pixels away.
@export var near_px := 90.0
@export var takes_px := 34.0
## A press that moved no farther was a click, which pulls it out in so many seconds; no two tears are heard closer than the other.
@export var click_px := 8.0
@export var by_itself := 0.95
@export var tears_apart := 0.04
@export var tears := 12
## The seal in the hand: its paper, above and below the finger, and the wax beside its drawing in the planner.
@export var held_up := 46.0
@export var held_down := 150.0
@export var wax_drawn := 1.25
@export var falls := 700.0

@export_group("They all fall")
## Seconds from letting go to the first, from the last to the certificate, and for all of them at most.
@export var first_after := 1.3
@export var last_after := 0.0
@export var all_at_most := 16.0


func raps_of(knock: int) -> PackedFloat32Array:
	return raps[mini(knock, raps.size() - 1)]


## What he says when he was let out `times` times before.
func thanks_for(times: int) -> String:
	return thanks[times % thanks.size()]
