class_name StreetLifeSettings
extends Resource
## What a freed block does to its street by itself (StreetLife and the nodes that show it). Load it
## with `load()` or ask through the functions.

## What the Secretary says of each, in the order of StreetLife.Thing.
@export var lines := PackedStringArray([
	"They painted their doors. Nobody filled anything in.",
	"A cafe without a permit. The coffee is good, I'm told.",
	"Chalk, on a public road. I walked round it.",
	"Flags. I looked them up. They stand for nothing.",
	"A concert. I stayed for one song. Four.",
	"I tried to open it. Tell nobody.",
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

@export_group("Lines")
## So many at most, so far from each other, from wall to wall no shorter and no longer than this, and so high over the street
## (lower between low houses, but never lower than the second).
@export var lines_most := 6
@export var lines_apart := 3.6
@export var lines_within := 22.0   # of the one in the middle
@export var line_shortest := 7.0
@export var line_longest := 30.0
@export var line_high := 11.0
@export var line_low := 6.0
@export var line_sags := 0.07    # of its length
@export var line_gap := 0.45     # seconds between two
@export var line_color := Color("f4efe0")
## Flags and washing, by turns: a shape is an outline from the line (y 0) down.
@export var flag_size := Vector2(0.75, 1.0)
@export var flag_apart := 1.0
@export var flag_shape := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1)])
@export var flag_colors := PackedColorArray([Color("e2574c"), Color("fff6dc"), Color("2f9fb5"), Color("f0b429"), Color("ef7fa8"), Color("4fa35a")])
@export var cloth_size := Vector2(1.5, 1.7)
@export var cloth_apart := 1.9
@export var shirt_shape := PackedVector2Array([Vector2(0.28, 0), Vector2(0.72, 0), Vector2(1, 0.3), Vector2(0.86, 0.46),
		Vector2(0.75, 0.34), Vector2(0.75, 0.9), Vector2(0.25, 0.9), Vector2(0.25, 0.34), Vector2(0.14, 0.46), Vector2(0, 0.3)])
@export var trousers_shape := PackedVector2Array([Vector2(0.24, 0), Vector2(0.76, 0), Vector2(0.86, 1), Vector2(0.58, 1),
		Vector2(0.5, 0.36), Vector2(0.42, 1), Vector2(0.14, 1)])
@export var sheet_shape := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.8), Vector2(0, 0.8)])
@export var cloth_colors := PackedColorArray([Color("fffaf0"), Color("2f62c4"), Color("f0b429"), Color("e2574c"), Color("fffaf0"), Color("6a4fb3"), Color("7fc8d8")])
@export var lines_from := 34.0
@export var lines_pitches := PackedFloat32Array([26.0, 34.0, 44.0])

@export_group("Band")
@export var band_apart := 2.0
@export var band_size := 1.3     # times life size: they are far up
@export var band_edge := 2.4     # metres from the front of the roof
@export var band_step := 0.5     # seconds between two of them
@export var band_beat := 0.55    # seconds
@export var band_hop := 0.22
@export var guitar := Color("c9772e")
@export var horn := Color("f2b01e")
@export var dustbin := Color("8f9aa3")
@export var band_from := 14.0
@export var band_pitches := PackedFloat32Array([34.0, 42.0, 52.0])

@export_group("Painted door")
@export var painted_size := Vector2(1.45, 2.8)
@export var painted_frame := 0.16
@export var painted_out := 1.3   # its middle from the wall
@export var painted_color := Color("2f62c4")
@export var painted_frame_color := Color("fffaf0")
@export var painted_knob := Color("f5c33b")
@export var painted_from := 13.0
@export var painted_pitches := PackedFloat32Array([50.0, 60.0, 70.0])


func line(thing: int) -> String:
	return lines[thing]


func count() -> int:
	return lines.size()


func door_color(n: int) -> Color:
	return door_colors[n % door_colors.size()]


func guest_color(n: int) -> Color:
	return guest_colors[n % guest_colors.size()]
