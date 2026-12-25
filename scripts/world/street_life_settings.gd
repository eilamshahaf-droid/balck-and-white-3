class_name StreetLifeSettings
extends Resource
## What a freed block does to its street by itself (StreetLife, StreetDoors, StreetCafe, StreetChalk). Load it
## with `load()` or ask through the functions.

## What the Secretary says of each, in the order of StreetLife.Thing.
@export var lines := PackedStringArray([
	"They painted their doors. Nobody filled anything in.",
	"A cafe without a permit. The coffee is good, I'm told.",
	"Chalk, on a public road. I walked round it.",
])
## Seconds after the party for it, with nothing open and nobody speaking.
@export var after := 3.0
## With each the Secretary walks so many metres farther from the office.
@export var strays := 14.0
## How the camera looks at one it is taken to: metres away, and how steeply down.
@export var look_from := 40.0
@export var look_pitches := PackedFloat32Array([42.0, 50.0, 60.0])

@export_group("Doors")
@export var door_colors := PackedColorArray([
	Color("e2574c"), Color("2f9fb5"), Color("f0b429"), Color("6a4fb3"), Color("4fa35a"), Color("ef7fa8"),
	Color("f07f2e"), Color("2f62c4"),
])
## One after another, and so long after it swings open it is the new one.
@export var door_gap := 0.45
@export var door_dries := 0.5
## Painted, it has a frame so wide round it.
@export var frame := 0.6
@export var frame_color := Color("fbf6e6")

@export_group("Cafe")
@export var tables := 3
@export var table_gap := 3.1
## The middle of the row, metres out from the wall; and how far beside the door it begins.
@export var cafe_out := 2.2
@export var cafe_beside := 3.6
## It takes up so much of the pavement for each table (along the wall, out from it).
@export var cafe_room := Vector2(2.9, 2.6)
@export var table_high := 0.95
@export var table_wide := 1.5
@export var chair := Vector3(0.62, 0.62, 1.25)   # wide, seat high, back high
@export var chair_out := 1.15                     # from the middle of the table
@export var parasol_wide := 3.9
@export var parasol_high := 3.3
@export var parasol_colors := PackedColorArray([Color("1f9e8f"), Color("fffaf0")])
@export var table_color := Color("fffaf0")
@export var chair_color := Color("c98b4a")
@export var iron := Color("3b3f46")
@export var cup := Color("ffffff")
@export var guests := 4
@export var guest_colors := PackedColorArray([Color("e2574c"), Color("2f62c4"), Color("f0b429"), Color("6a4fb3")])
@export var guest_speed := 2.6
## How far somebody who sits is under where he stands.
@export var guest_sinks := 0.42
@export var board_words := "COFFEE"
@export var board_font: Font = preload("res://assets/fonts/Caveat-Bold.woff2")
@export var cafe_step := 0.22    # seconds between two things put down
@export var pop := 0.35

@export_group("Chalk")
## The size of a drawing and of the glove in widths of the road, at most so many metres, and from one to the next in sizes.
@export var chalk_size := 0.85
@export var glove_size := 1.05
@export var chalk_widest := 9.0
@export var chalk_step := 1.12
@export var chalk_from := 38.0
@export var chalk_pitches := PackedFloat32Array([54.0, 64.0, 74.0])
@export var chalk_most := 8
## They lie a little beside the middle of the road (of its width), by turns, and a little askew.
@export var chalk_aside := 0.08
@export var chalk_tilt := 14.0
@export var chalk_lift := 0.1
@export var chalk_seconds := 1.4
@export var chalk_gap := 0.5


func line(thing: int) -> String:
	return lines[thing]


func count() -> int:
	return lines.size()


func door_color(n: int) -> Color:
	return door_colors[n % door_colors.size()]


func guest_color(n: int) -> Color:
	return guest_colors[n % guest_colors.size()]
