class_name FavourSettings
extends Resource
## The Fixer's first job is a gift (Favour): when he comes, what he does, his words, and how the
## hatch and the man in the cellar look.

## He comes with so many blocks won, so many seconds later.
@export var from_blocks := 2
@export var after_seconds := 7.0
## The slip points to him for so long, and to what he says at the end.
@export var urged_seconds := 45.0
@export var said_seconds := 14.0
## What he does takes so long, and fills so much of the office's bar.
@export var deed_seconds := 1.8
## On his way there from where the hand let go: metres a second, and at most so many seconds.
@export var walks_at := 16.0
@export var walks_most := 4.0
@export var steps := 11.0   # radians of his gait a second
@export_range(0.0, 1.0) var share := 0.25
@export var tick := 0.4

@export_group("His words")
@export var hatch_words: Array[String] = ["I know a man.", "It's me."]
@export var cellar_words: Array[String] = ["My first job is", "on the house."]
@export var cellar_foot := "Take him to an office"
@export var deed_words: Array[String] = ["One house signs.", "Nobody saw a thing."]
## The petition that wishes for a word, after a favour there.
@export_multiline var not_a_word := "That was a favour.\nWe mean properly."

@export_group("The tags")
@export var tag_point := 20.0
@export var tag_pad := 16.0
@export var tag_title := 20
@export var tag_text := 18
@export var tag_line := 26.0

@export_group("The hatch")
## Beside the headquarters' door, so far along the pavement, where so much room is free of other things.
@export var hatch_along := 4.5
@export var hatch_room := Vector3(5.0, 1.0, 2.0)
## He is drawn so high, in metres, but never lower or higher than so many pixels.
@export var man_metres := 4.0
@export var man_least := 112.0
@export var man_most := 260.0
## With the sound: the doors are open, and then his head comes up.
@export var opens_from := 0.06
@export var opens := 0.64
@export var rises_from := 1.0
@export var rises := 0.35
## How long he takes to duck, how far down he then is (in his heights), and from how near an inspector (metres).
@export var ducks := 0.2
@export var ducks_to := 0.7
@export var ducks_from := 14.0
## How far the doors fall back, in radians.
@export var falls_back := 2.5
@export var wood := Color("8a5a34")
@export var dark := Color("1b1310")
## Hanging from the hand, a glove so high: he swings back by so much for every pixel a second, at most so far (radians).
@export var glove: Texture2D = preload("res://assets/ui/glove.svg")
@export var glove_high := 96.0
@export var glove_edge := 2.0
## Meanwhile the desk lies down, in so many seconds.
@export var hushes := 0.25
@export var sway := 0.0007
@export var sway_most := 0.5

@export_group("In the cellar")
@export var man_waves: Texture2D = preload("res://assets/ui/cellar/man_waves.svg")
@export var man_chalks: Texture2D = preload("res://assets/ui/cellar/man_chalks.svg")
@export var man_stands: Texture2D = preload("res://assets/ui/cellar/man_stands.svg")
## Where he stands, in places along the row (his feet on its floor), and how high he is, in rows.
@export var stands_at := 3.5
@export var stands_aside := 2.6            # where a room is in that place
@export var chalks_at := 3.2
@export var ladder_at := 4.5
@export var man_high := 1.24
## The player's drawing for the cellar, rolled up: how large (of a place), how it leans, its colours.
@export var roll_size := Vector2(0.16, 1.1)
@export var roll_leans := 0.14
@export var roll_paper := Color("eef0ea")
@export var roll_pencil := Color("9aa3a8")
## While he waits the light falls only on him: how dark it is far from the hatch, and from there down.
@export var gloom := Color(0.04, 0.03, 0.03, 0.72)
@export var beam := Color(1.0, 0.9, 0.66, 0.34)
@export var beam_wide := Vector2(0.24, 0.62)   # at the hatch and on the floor, half of it, in places
## He writes the price, waits, walks and climbs.
@export var writes := 1.2
@export var waits := 0.5
@export var walks := 0.9
@export var climbs := 1.1
