class_name AppealSettings
extends Resource
## City Hall's appeals (Appeals): when the clerk comes, how long he takes, what sends him home
## and what is left when he gets in; and how it all looks.

## So many blocks settled bring an appeal each, the first time they are reached.
@export var from_blocks := 3
@export var to_blocks := 5
## Seconds after the block is settled until the clerk steps out.
@export var after_seconds := 20.0
## He is at the door so many seconds after he stepped out, sooner never: he reads his papers.
@export var walk_seconds := 120.0
## He waits so long at the door, and then he is in.
@export var door_seconds := 30.0
## His office closes for the day so long after he stepped out.
@export var day_seconds := 240.0
@export var tick := 0.25
## The homes say no once they pull so much more than when he set out, and so long it is to be read.
@export var more_pull := 100.0
@export var said_seconds := 10.0
## City Hall leaves a block whose homes said no alone for so long.
@export var rest_seconds := 120.0
## All is quiet for so long before the house says it.
@export var breath_seconds := 0.5

@export_group("Answers")
@export var paperwork := 100.0
## A Rep talks to him for so long.
@export var talk_seconds := 10.0
## The Fixer's bar at an office City Hall took back.
@export_range(0.0, 1.0) var bar_left := 0.5

@export_group("Words")
@export var line := "This is not personal. There is a separate form for personal."
## Thrown so often he says why he stays.
@export var tired_after := 3
@export var tired_line := "I brought lunch."
## Under the name of the block.
@export var label_back := "GOES BACK IN "
## And once he will be too late: his office closes first.
@export var label_closes: Array[String] = ["HIS OFFICE CLOSES", "IN "]
## City Hall itself gave up before he got there: he says so for so long and puts his hat away. The
## camera goes there when it is no farther than this.
@export var never_mind := "Never mind. There's no office to bring it back to."
@export var never_seconds := 6.5
@export var never_packs := 1.6
@export var never_far := 90.0
## While he sleeps, and what his clock will say again.
@export var label_asleep := "HE IS ASLEEP "
@export var label_stops := "he stops at %s"
@export var label_late := "The clerk is too late."
@export var green := Color("bfe0c4")
## With that house out of sight City Hall's card turns over (NoSlip): seconds before, for the turn and as a photograph, which
## is so high with so much under it, and what the card says.
@export var no_waits := 0.45
@export var no_turns := 0.3
@export var no_stays := 2.0
@export var no_tall := 214.0
@export var no_foot := 34.0
@export var no_title := "Appeal"
@export var no_line := "withdrawn"
@export var said_words := "{pull} They said no."
@export var said_size := Vector2(180.0, 40.0)
## Under the bar, in its order: the pull of the people who are moving in, its striped part, and what is missing;
## in the planner only that they are.
@export var race_comes := "%d moving in"
@export var race_missing := "{pull} %d still missing"
@export var race_moving := "{person} moving in"
## The same on one line, under the strip or while a paper is open, and in the planner.
@export var label_fold := "taken back in %s"
@export var label_fold_closes := "his office closes in %s"
@export var card_missing := "{pull} %s still missing"
## The room in the hand changes nothing about it.
@export var card_still := "{pull} %d still missing"
@export var card_with := "%d, with %s too"
@export var race_bar := Vector2(196.0, 14.0)
@export var race_height := 44.0
@export var card_height := 92.0
@export var card_needs_height := 22.0
@export var label_rep: Array[String] = ["YOUR REP", "WILL ANSWER"]
@export var note_answered := "The clerk goes home"
## Over the clerk where he landed: so much later he is in.
@export var note_set_back := "+%d:%02d"
@export var set_back_least := 3.0
@export var note_lost := "City Hall has it back"
@export var cell_carry: Array[String] = ["carry", "him off"]
@export var cell_rep: Array[String] = ["post", "a Rep"]
@export var cell_rep_sent: Array[String] = ["a Rep", "is there"]
@export var cell_rep_coming: Array[String] = ["a Rep", "is coming"]
@export var cell_rep_none: Array[String] = ["no Rep free", "train one"]
@export var cell_pay: Array[String] = ["pay %d", "now"]
@export var cell_pay_later: Array[String] = ["pay %d,", "when he's here"]
@export var cell_pay_short: Array[String] = ["pay %d,", "you have %d"]
@export var cell_homes: Array[String] = ["%d of %d", "they answer"]
@export var cell_homes_short: Array[String] = ["%d of %d", "%d more home%s"]

@export_group("The ribbon")
## The red of City Hall's tape once the sun is on it.
@export var ribbon_color := Color("981f18")
@export var ribbon_width := 1.3
## How far it stands off the walls, and off the roof with what stands there.
@export var ribbon_off := 0.5
@export var ribbon_lift := 1.6
## It crosses at one corner of the roof, so far from its middle to its edge.
@export_range(0.0, 1.0) var ribbon_aside := 0.5
## The knot, flat, and its two ends.
@export var ribbon_knot := Vector3(1.9, 0.7, 1.9)
## His office closes first: the seconds in which it falls off.
@export var ribbon_falls := 0.8
@export var ribbon_end := Vector3(0.7, 0.2, 3.4)

@export_group("The clerk's way")
@export var step_color := Color("f6f0e0")
@export var step_size := Vector2(0.34, 0.72)
@export var step_apart := 1.5
@export var step_aside := 0.32
@export var arrow_size := 2.4
@export var paper_size := Vector3(0.5, 0.36, 0.04)

## The posts of the signs the neighbours hold.
@export var post_color := Color("d9bd8c")

@export_group("On the desk")
@export var label_size := Vector2(236.0, 58.0)
@export var label_string := 46.0
@export var paper_ink := Color("4a3018")
## Seconds his hand stays at his hat when he salutes (LastSeal).
@export var salutes := 1.7
@export var cream := Color("f8f0dc")
@export var cell := Vector2(130.0, 96.0)
@export var cell_gap := 6.0
@export var cell_icon := 34.0
@export var tag_inset := Vector2(48.0, 14.0)
@export var tag_head := 34.0
@export var tag_beside := 18.0


## Is `settled` one of the blocks City Hall appeals after.
func comes_after(settled: int) -> bool:
	return settled >= from_blocks and settled <= to_blocks
