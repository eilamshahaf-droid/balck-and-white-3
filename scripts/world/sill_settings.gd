class_name SillSettings
extends Resource
## Every number and word of what hangs under the windows (Sills, SillThings, SillView).

@export var kinds: Array[SillKind] = []

@export_group("On the wall")
## A thing hops into its place: it is up after so many seconds, down again, and still; so far up and out from the
## wall (metres), and as small as it sets off. In a sweep one follows the other no sooner than `gap`, so that each
## is heard.
@export var hop_up := 0.06
@export var hop_down := 0.15
@export var hop := 0.22
@export var hop_high := Vector2(0.7, 1.1)
@export var hop_small := 0.55
@export var hop_squash := 0.3
@export var gap := 0.05
## Under every window where something can hang are two brass nails: how large, so far to each side, under the
## edge and before the wall. They glint one after another when a thing is picked: so much larger, in so many seconds.
@export var nail := 0.17
@export var nail_at := Vector3(0.55, -0.2, 0.06)
@export var nail_color := Color("f2c14e")
@export var glint := 0.8
@export var glint_seconds := 0.35
@export var glint_spread := 0.4
## What a press would take off tips on one of them: degrees, and seconds.
@export var tip := 13.0
@export var tip_seconds := 0.1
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
@export var room := 1.38
@export var up := 0.02
## So many metres before the wall nothing stands in the way.
@export var clear := 14.0
## The glove on it: how high, and turned so far (degrees).
@export var glove_high := 118.0
@export var glove_turned := -28.0
@export var turns := 1.2   # seconds the lens takes
## A window is touched where the hand is on so much of its place (of the way to the next one, and
## of its floor).
@export var touch := Vector2(0.9, 0.86)
@export var hushes := 0.25
@export var rolls := 0.35   # the banner, seconds

@export_group("The things at the edge")
@export var card := Vector2(196.0, 116.0)
@export var card_gap := 16.0
@export var card_up := 22.0
@export var picture := 82.0
## The squares for those that count, from one to the next, and the heart once they are full.
@export var square := 8.0
@export var square_step := 11.5
@export var heart := 9.0
## In the glove is the thing it holds, until it presses: how large, and its middle from the fingertip.
@export var in_hand := 58.0
@export var in_hand_at := Vector2(40.0, 72.0)
@export var back_size := Vector2(110.0, 44.0)
@export var back := "Back"
## On the card, once, when one more hangs than count, and for so many seconds.
@export var full := "The rest is for love."
@export var full_seconds := 4.0
## The button on the tag of a house.
@export var tag := "Windows"
@export var tag_note := "flowers, cool air, cameras"
@export var tag_new := "new"


func kind(id: StringName) -> SillKind:
	for one in kinds:
		if one.id == id:
			return one
	return null


## What click number `n` of a sweep sounds like, counted from 0.
func click(n: int) -> StringName:
	return StringName("sill_on_%d" % (n + 1 if n < steps else step_again + (n - steps) % (steps - step_again + 1)))
