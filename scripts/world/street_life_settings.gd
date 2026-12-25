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
## And what is written under a photograph of it.
@export var captions := PackedStringArray(["They painted their doors.", "Good coffee. No permit.", "They drew on it.",
	"Flags. For nothing.", "The band on the roof.", "It doesn't open. I tried."])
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
## Where a district has striped ones: so many stripes, each so high (metres).
@export var stripes := 3
@export var stripe := 0.36

@export_group("Cafe")
@export var tables := 2      # and the cup, its sign, has the place of one more
@export var table_gap := 3.1
## The middle of the row, metres out from the wall; and how far beside the door it begins.
@export var cafe_out := 2.2
@export var cafe_beside := 3.6
## It takes up so much of the pavement for each of them (along the wall, out from it).
@export var cafe_room := Vector2(2.9, 2.6)
@export var stool_out := 1.12     # from the middle of the table
@export var guests := 4
@export var guest_colors := PackedColorArray([Color("e2574c"), Color("2f62c4"), Color("f0b429"), Color("6a4fb3")])
@export var guest_speed := 2.6
## How far somebody who sits is under where he stands.
@export var guest_sinks := 0.42
@export var cafe_from := 21.0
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
@export var line_flies := 0.2     # and those until it has caught on the other wall
@export var line_color := Color("f4efe0")
## Flags and washing, by turns.
@export var flag_apart := 0.95
@export var cloth_apart := 2.1
@export var lines_from := 34.0
@export var lines_pitches := PackedFloat32Array([26.0, 34.0, 44.0])

@export_group("Band")
## Times life size at most (they are far up), and how much of the roof their record may take.
@export var band_size := 1.25
@export var band_room := 0.92
## Seconds until the song begins, from one player to the next, of a beat, and of the song. They stand still when it is over.
@export var band_waits := 0.8
@export var band_step := 0.857
@export var band_beat := 0.4286
@export var band_song := 7.2
## They play it again for whoever comes so near after so many seconds.
@export var band_near := 45.0
@export var band_rests := 120.0
@export var band_hop := 0.22
@export var band_from := 14.0
@export var band_pitches := PackedFloat32Array([34.0, 42.0, 52.0])

@export_group("Painted door")
@export var painted_size := Vector2(1.6, 3.2)
@export var painted_seconds := 2.2
@export var painted_tried := 1.3   # and then its handle is tried
@export var painted_out := 1.3   # its middle from the wall
@export var painted_from := 13.0
@export var painted_pitches := PackedFloat32Array([50.0, 60.0, 70.0])


func line(thing: int) -> String:
	var own := StageProfile.now().street_lines
	return lines[thing] if own.is_empty() else own[thing]


func caption(thing: int) -> String:
	var own := StageProfile.now().street_captions
	return captions[thing] if own.is_empty() else own[thing]


## The Secretary says something about `thing` so many seconds after it has begun: the painted door she tried first.
func says_after(thing: int) -> float:
	return painted_seconds + painted_tried if thing == StreetLife.Thing.DOOR else 0.0


func count() -> int:
	return lines.size()


func door_color(n: int) -> Color:
	return door_colors[n % door_colors.size()]


func guest_color(n: int) -> Color:
	return guest_colors[n % guest_colors.size()]
