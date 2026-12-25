class_name KnockSettings
extends Resource
## Tunables for the knock at a house that is joining (knocks.gd, props/window_answers.gd). Open
## data/knock.tres in Godot and change values in the Inspector.

## Once for each house, so much of the time still left is gone.
@export_range(0.0, 1.0) var spares := 0.2
## What they call down; the voices of each are in data/sounds.tres, in the same order (called_by_1, ...).
@export var lines: Array[String] = [
	"Coming!", "Who is it? Oh. You.", "It's open. It's always been open.",
	"One moment, I'm signing.", "We heard you the first time.", "Nobody's home. Fine.",
	"Already packed!", "Wipe your feet. Your hand. Whatever.", "Is it a form?",
	"Not today. Oh, you! Today.", "Mind the paint!", "Upstairs is coming as well.",
	"The bell works too, you know.",
]

@export_group("Words on the desk")
## The house that joins next, before a knock and for a while after it: what it took off.
@export var button := "{hand} Knock. %s"
@export var spared := "knock: -%d s"
@export var spared_shows := 3.0
## On the tag of a house just put first.
@export var tag := "{hand} Knock: %d s"

@export_group("The glove")
## It raps twice in so many seconds, and bends so far (radians).
@export var rap_seconds := 0.42
@export var rap_angle := 0.3

@export_group("The window")
## Seconds after the first rap in which it goes up, and in which somebody calls; and so long they look out.
@export var opens_after := 0.42
@export var calls_after := 0.95
## Whoever is knocked at within so many seconds after that opens too, but says nothing.
@export var one_at_a_time := 2.5
@export var stays := 3.2
## How fast it opens and shuts (seconds).
@export var moves := 0.2
## A window that is so many metres high, larger from so many metres away on, at most so many times, and never more
## than this share of the wall. How wide it is for its height, how far up the wall (0..1), and off its edges.
@export var high := 1.9
@export var distance := 45.0
@export var largest := 4.0
@export var wall_share := 0.4
@export var shape := 0.8
@export var up := 0.66
@export var from_edge := 0.5
@export var light := Color("f0a03c")
@export var glow := 0.15
@export var frame := Color("6b3f26")
@export var shirts := PackedColorArray([Color("4f8fbf"), Color("c9573f"), Color("6fa35b"), Color("d9a441"), Color("8a6bb0")])
## Whoever looks out is so many windows tall and leans out so far (radians).
@export var tall := 2.0
@export var leans := 0.7
## How often whoever looks out waves, and how far (radians).
@export var waves := 2.5
@export var wave_angle := 0.5


func shirt(k: int) -> Color:
	return shirts[posmod(k, shirts.size())]
