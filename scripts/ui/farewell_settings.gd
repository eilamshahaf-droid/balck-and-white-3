class_name FarewellSettings
extends Resource
## Tunable numbers and texts of the end of the district (`Farewell`): the last office gives up,
## and City Hall's certificate. Open data/farewell.tres in Godot and change values there.

@export_group("The last office gives up")
## Seconds after the last block was won.
@export var starts_after := 1.6
## While the player is in a house or has a paper open somebody waits at the door, for so many seconds at
## most.
@export var knock_words := "Somebody is at the door with keys."
@export var knocks_for := 20.0
## The camera: how steeply it may look and how far to the side of the front it may stand
## (degrees; the first pair from which nothing hides the front), how far away for the
## building's size.
@export var pitches: PackedFloat32Array = [24.0, 32.0, 40.0, 50.0]
@export var asides: PackedFloat32Array = [18.0, -18.0, 0.0, 36.0, -36.0, 52.0, -52.0]
@export var distance_share := 1.75
@export var least_distance := 30.0
## The lights: when the first floor goes dark, seconds for all of them, how dark, and how far
## the darkness stands off the wall (metres).
@export var lights_at := 2.0
@export var lights_take := 1.8
@export var dark := Color(0.07, 0.063, 0.19, 0.55)
@export var dark_clear := 0.35
## The light over his door when he comes out (metres), and how it looks.
@export var door := Vector2(2.0, 2.8)
@export var door_color := Color("ffe9a0")
@export var clerk_at := 4.0
## In a district full of seals the camera goes to the door first, in so many seconds (`LastSeal`).
@export var near_takes := 1.2
@export var keys_at := 5.0
@export var turns_at := 5.8
@export var turn_takes := 0.4
@export var keys_fly_at := 7.0
@export var keys_fly := 0.7
@export var ends_at := 8.4
## The keys in the air and on the street (pixels), and how far they drop.
@export var keys_size := Vector2(66, 40)
@export var keys_drop := 90.0
## Pixels the sign hangs under the roof; its size, tilt (degrees), and the edge round it.
@export var sign_string := 46.0
@export var sign_size := Vector2(350, 122)
@export var sign_tilt := -5.0
@export var sign_edge := 6.0
@export var sign_open: PackedStringArray = ["OPEN", "10:00 to 10:15"]
@export var sign_closed: PackedStringArray = ["BACK NEVER"]
@export var sign_open_font := 32
@export var sign_closed_font := 50
## The strip with the row of blocks: where, and how high a slot is.
@export var strip_at := Vector2(16, 14)
@export var row_tall := 20.0
@export var key_size := Vector2(48, 28)

@export_group("The clerk")
@export var suit := Color("8a8d92")
@export var skin := Color("e0b48c")
@export var case_color := Color("8a5a2e")
## His size beside an inspector's.
@export var clerk_scale := 1.7

@export_group("The certificate")
## What the city goes under.
@export var dim := Color(0.08, 0.06, 0.04, 0.28)
@export var sheet := Rect2(360, 52, 800, 660)
@export var sheet_tilt := -1.2
@export var paper := Color("fffaf0")
@export var paper_edge := Color("efe4c9")
@export var line_color := Color("8a6a2e")
@export var header := "CITY HALL · CERTIFICATE OF OCCUPANCY"
@export var form := "FORM 9-Z · ISSUED UNDER PROTEST"
@export var is_free := "is free!"
@export var is_yours := "is yours!"
@export var row_height := 26.0
@export var count_free := "%d free"
@export var count_taken := "%d taken"
@export var count_last := "1 gave up"
## The player's own line. A number that is 0 leaves it, with its sentence.
@export var played_housed := "%d people housed."
@export var played_one := "1 inspector thrown."
@export var played_more := "%d inspectors thrown."
@export var played_minutes := "%d minutes."
@export var signature := "God"
@export var signed := "On behalf of the applicant"
@export var freedom := "FREEDOM"
@export var control := "CONTROL"
## Seconds the sheet takes to land, and those until its seal and the card have followed.
@export var lands := 0.45
@export var steps := 0.3
## The seal's size beside the first drawing of it.
@export var seal_scale := 0.72
## The ending's own tune comes at least so many seconds after the last block's.
@export var tune_after := 4.0
@export var confetti := 90

@export_group("The photograph")
## Of the street with the most of what was done: its paper, tilt and white edge; how far off a thing may be to
## count; and after how many seconds it is taken again.
@export var photo := Rect2(1140, 150, 400, 330)
@export var photo_tilt := 3.0
@export var photo_edge := 14.0
@export var photo_reach := 75.0
## Seeing all of a thing counts as much as so many spots of others in the same picture; and the pen under it.
@export var photo_own := 12.0
@export var photo_font := 27
@export var photo_again := 5.0

@export_group("The stamps")
## In the order of Stamps.Stamp: the words, a line each, and what each is for.
@export var stamp_words: Array[String] = ["ALL\nFREE", "ALL\nOURS", "NOTHING\nTO\nDECLARE", "TWO\nAT\nONCE",
		"BEFORE\nLUNCH", "NO\nPIGEON\nHARMED"]
@export var stamp_notes: Array[String] = ["Six blocks came over by themselves.", "Six blocks taken, none freed.",
		"No inspector ever got a paper.", "Two blocks won in the same minute.", "Won in 25 minutes.",
		"Nothing you threw hit a pigeon."]
@export var stamp_size := 104.0
@export var stamp_gap := 12.0
## The middle of the row on the sheet, how crooked each is (degrees), and the font.
@export var stamps_at := 436.0
@export var stamp_tilts: Array[float] = [-3.0, 3.0, -4.0, -7.0, 5.0, -4.0]
@export var stamp_font := 16
@export var stamp_line := 18.0
## How much ink one from an earlier city has left.
@export var stamp_pale := 0.45
## Seconds between one thump and the next, and those one takes.
@export var stamp_every := 0.35
@export var stamp_falls := 0.14
## Under those on the sheet: how many there are to find still, with some, with none, and with all.
@export var stamps_to_find := "%s more to find."
@export var stamps_none := "Six stamps to find. Next time."
@export var stamps_all := "All six."
@export var stamps_line_font := 22
@export var stamps_line_under := 24.0
## On the title's row.
@export var stamps_have := "%d of %d stamps"
## TWO AT ONCE: seconds between the two. BEFORE LUNCH: seconds into the game.
@export var two_within := 60.0
@export var lunch_at := 1500.0
## NO PIGEON HARMED: how near something thrown has to come to one (metres), and for how many
## seconds after the throw.
@export var pigeon_reach := 0.9
@export var pigeon_seconds := 4.0

## Over one from an earlier city, by hand, and under the hand.
@export var stamp_before := "before"
@export var stamp_before_font := 28
@export var stamp_before_at := Vector2(4, 36)
@export var stamp_before_turn := -0.12
@export var stamp_before_note := "You have this one from an earlier city."

@export_group("The Secretary's card")
@export var card := Rect2(1010, 592, 440, 118)
@export var card_tilt := 2.0
@export var card_header := "THE SECRETARY"
## What the Secretary says, by the number of free blocks: from this many on.
@export var lines := {
	5: "“Nobody asked for permission today. I had nothing to write down.”",
	4: "“Four blocks are free. The other two are ours, but they wave back.”",
	3: "“Three blocks were free. A fourth would have made it a habit.”",
	1: "“The district has one office now. It is ours. Some people still smile at the window.”",
	0: "“The district has one office now. It is ours. The queue has been informed.”",
}
@export var buttons_top := 748.0
@export var next_district := "Next district"
@export var keep_playing := "Keep playing"
@export var new_game := "New game"
## The papers slide off to the left while the next district comes in from the right.
@export var slide_seconds := 0.6
@export var new_game_sure := "This city goes. Sure?"


func played_line(housed: int, thrown: int, minutes: int) -> String:
	var parts := PackedStringArray()
	if housed > 0:
		parts.append(played_housed % housed)
	if thrown > 0:
		parts.append(played_one if thrown == 1 else played_more % thrown)
	if minutes > 0:
		parts.append(played_minutes % minutes)
	return " ".join(parts)


func stamp_word(k: int) -> String:
	return stamp_words[k]


func stamp_note(k: int) -> String:
	return stamp_notes[k]


func stamp_tilt(k: int) -> float:
	return stamp_tilts[k % stamp_tilts.size()]


func line_for(free: int) -> String:
	var best := 0
	for from: int in lines:
		if from <= free:
			best = maxi(best, from)
	return lines[best]
