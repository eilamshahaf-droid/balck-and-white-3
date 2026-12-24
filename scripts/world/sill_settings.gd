class_name SillSettings
extends Resource
## Every number and word of what hangs under the windows (Sills, SillThings, SillView).

@export var kinds: Array[SillKind] = []

@export_group("On the wall")
## A thing hops into its place: seconds, from how far in front of the wall and over it, and how big it is as it
## sets off. In a sweep one follows the other no sooner than `gap`, so that each is heard.
@export var hop := 0.24
@export var hop_from := Vector2(1.1, 0.7)
@export var hop_small := 0.55
@export var hop_squash := 0.22
@export var gap := 0.05
## The red light on a camera.
@export var dot := Color("c8281e")
## It shines through the god's night.
@export var dot_night := Color("ff4a38")
## The eyes turn after an inspector so near the wall (metres), at most so far (degrees to a side, and down), in
## about so many seconds, round a point behind the tin.
@export var eyes_see := 26.0
@export var eyes_side := 62.0
@export var eyes_down := 38.0
@export var eyes_turn := 0.35
@export var eyes_round := Vector3(0.0, -0.55, 0.35)
## Seconds between two that the builders hang.
@export var builders_gap := 0.12
## Taken off it falls: seconds, metres, turns.
@export var fall := 0.42
@export var fall_down := 5.0
@export var fall_out := 1.6
@export var fall_turn := 0.35
## Each click of a sweep is a step higher than the last; from the top one it goes back to this one and climbs again.
@export var steps := 11
@export var step_again := 7

@export_group("The view")
## Looking down so steeply (degrees), through a lens this long (degrees), with so much room round the house, and
## so far over the middle of the screen (in screens).
@export var pitch := 8.0
@export var lens := 26.0
@export var room := 1.55
@export var up := 0.02
## So many metres before the wall nothing stands in the way.
@export var clear := 14.0
## The glove is so near the wall, metres.
@export var glove := 2.5
@export var turns := 1.2   # seconds the lens takes
## A window is touched where the hand is on so much of its place (of the way to the next one, and
## of its floor).
@export var touch := Vector2(0.9, 0.86)
@export var hushes := 0.25

@export_group("The things at the edge")
@export var card := Vector2(188.0, 118.0)
@export var card_gap := 16.0
@export var card_up := 26.0
@export var picture := 74.0
@export var done_size := Vector2(110.0, 46.0)
@export var done := "Done"
@export var full := ", the rest is for love"
@export var tag := "Under the windows"
@export var tag_note := "flowers, cool air, cameras"
@export var tag_new := "New: under the windows"


func kind(id: StringName) -> SillKind:
	for one in kinds:
		if one.id == id:
			return one
	return null


## What click number `n` of a sweep sounds like, counted from 0.
func click(n: int) -> StringName:
	return StringName("sill_on_%d" % (n + 1 if n < steps else step_again + (n - steps) % (steps - step_again + 1)))
