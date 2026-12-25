class_name EdictSettings
extends Resource
## The god's decrees for a block you took (Edicts, EdictShow, EdictCards): what each comes to the first, second and
## third time, how it stands on the street, and its cards. Load it with `load()` or ask through the functions.

@export_group("Words")
## Three for each decree, in the order of Edicts.Edict: what the card says the first, the second and every later time.
@export var titles := PackedStringArray([
	"Statue", "More statues", "Bigger statue",
	"Gold stamp", "Stamp the doors", "Stamp everything",
	"Queue here", "Longer queue", "Endless queue",
])
## And what the Secretary says once it stands.
@export var lines := PackedStringArray([
	"It's a good likeness. Of the glove.", "One of them is pointing at us.", "The pigeons have no respect. I took notes.",
	"Every sign approved. By whom? Oh.", "The doors as well.", "They stamped the pavement. It didn't object.",
	"They're queueing. I didn't have to ask.", "They asked what it's for. I said: later.", "It's a circle now. City Hall never managed that.",
])
## Under a photograph of it.
@export var captions := PackedStringArray(["A good likeness.", "Every sign approved.", "They're still queueing."])
@export var heading := "One decree for the %s. For the look of it."
@export var later := "Later"

@export_group("On the street")
## So long until the last of it stands, and the hop of each: so long, and so much of it up, too high.
@export var seconds := 2.0
@export var hop_seconds := 0.22
@export var word_seconds := 3.0      # the desk stays away while the Secretary says something about it
@export var hushes := 0.3
@export var hop := 1.18
## How far out from the walls the way round a block lies.
@export var out := 1.6
@export var look_from := 42.0
@export var look_statue := PackedFloat32Array([26.0, 28.0, 50.0])   # by its size
## The stamps to be seen are those of the doors so near the first one.
@export var look_doors := 22.0
@export var look_pitches := PackedFloat32Array([38.0, 46.0, 56.0])

@export_group("Statues")
@export var statue_high := PackedFloat32Array([4.9, 5.9, 16.8])
## How wide their feet are: they stand on a pavement.
@export var statue_foot := PackedFloat32Array([1.65, 1.85, 4.35])
@export var statue_apart := 13.0
@export var statues_most := 5
## One of them turns its finger after whoever looks, so fast.
@export var points_after := 1.2
@export var points_waits := 0.35     # seconds the camera has to be still first
@export var pigeons := 5
## Where they sit: on the fingertip, and on a ring of the cake (how far from its middle, how high).
@export var bird_top := Vector3(2.0, 16.65, -0.1)
@export var bird_ring := Vector2(1.9, 1.58)
## The last of them lands on the giant's head so long after it stands: there its fanfare has a bird sit down.
@export var bird_lands := 2.45
@export var bird_flies := 0.8
@export var bird_from := Vector3(9.0, 6.0, -4.0)

@export_group("Stamps")
@export var stamp_office := 1.9     # radius over the office's door, over the others',
@export var stamp_house := 1.25
@export var stamp_door := 0.36      # on a door,
@export var stamp_ground := 1.3     # before it,
@export var stamp_taxi := 0.62      # on a taxi's roof
@export var stamp_coat := 0.2       # and on an inspector's back
## How high over the street the middle of the one on a wall is.
@export var stamp_up := 5.4
@export var stamp_out := 0.55        # from the wall: its ribbon hangs before the ledges

@export_group("Queue")
## A pair of soles, how it is turned (somebody who walks along x), and how far to the next.
@export var feet_size := Vector2(0.75, 0.75)
@export var feet_turned := PI / 2.0
@export var feet_apart := 1.2
## How many metres of the way it takes the first and the second time; then all of it.
@export var queue_long := PackedFloat32Array([13.0, 34.0])
@export var queue_begins := 1.6      # beside the office's door
@export var queue_step := 2.4        # from post to post
@export var queue_person := 1.45     # from one to the next
@export var queue_free := 1.5        # nobody and no rope stands so near a door
@export var queue_turn := 5.0        # seconds until everybody moves up
@export var queue_walk := 0.7
@export var rope_out := 1.0          # on the street's side of the line
@export var sign_words := "QUEUE\nHERE"
@export var sign_font: Font
@export var sign_ink := Color(0.14, 0.12, 0.1)
@export var queue_colors := PackedColorArray([Color("e2574c"), Color("2f62c4"), Color("f0b429"), Color("4fa35a"), Color("8f8f9c"), Color("ef7fa8")])

@export_group("Ghost")
@export var ghost := Color(0.47, 0.32, 0.86)
@export var ghost_edge := 2.5        # pixels

@export_group("Cards")
@export var card := Vector2(188.0, 218.0)
@export var card_picture := Vector2(162.0, 128.0)
@export var card_gap := 14.0
@export var card_tilts := PackedFloat32Array([-4.0, 0.0, 4.0])
@export var card_rises := 16.0       # under the hand
@export var card_hangs := 12.0       # so much of it is under the screen's edge
@export var cards_left := 270.0
@export var later_from := 200.0      # to the right of the last card
@export var later_size := Vector2(112.0, 46.0)
@export var title_font := 24
@export var dot := 7.0
@export var fan := Vector2(150.0, 84.0)
@export var fan_gap := 18.0
@export var fan_card := Vector2(74.0, 86.0)
## They end before this share of the screen's width: what is said stands in the middle.
@export var fans_until := 0.4
@export var fan_rises := 12.0

@export_group("Pictures")
@export var picture := Vector2i(324, 256)
@export var picture_wall := Color("a7a3e6")
@export var picture_window := Color("5b9df0")
@export var picture_walk := Color("f2cf6b")
@export var picture_road := Color("3a4566")
@export var picture_ambient := 0.62
@export var picture_sun := 0.62
@export var picture_sun_from := Vector2(-50.0, 215.0)   # degrees: how high, from which side


func title(edict: int, level: int) -> String:
	return titles[edict * 3 + clampi(level, 1, 3) - 1]


func caption(edict: int) -> String:
	return captions[edict]


func line(edict: int, level: int) -> String:
	return lines[edict * 3 + level - 1] if level <= 3 else ""


func queue_color(n: int) -> Color:
	return queue_colors[n % queue_colors.size()]


## So far from it stands whoever looks at one: a statue is a small thing to look at, a queue a long one.
func away(edict: int, level: int) -> float:
	return look_statue[clampi(level, 1, 3) - 1] if edict == Edicts.Edict.STATUE else look_from
