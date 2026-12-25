class_name InspectorSettings
extends Resource
## Every number of the city's answer: exposure, the inspectors that walk out of key
## buildings on a timer, what they demand, and burying the file.

@export var tick := 0.5

@export_group("Exposure")
## Exposure an office building taken adds, once.
@export var take_exposure := 0.03
## Exposure that goes away when an inspector catches the Fixer: City Hall is satisfied
## for a while.
@export var satisfied_exposure := 0.12
## From so many blocks won on every throw of one of theirs is seen: what that adds, up to which exposure it still adds
## anything, how near somebody has to walk to be the one who says so (metres), and what he says.
@export var seen_from_blocks := 1
@export var seen_exposure := 0.05
@export var seen_until := 0.667
@export var seen_within := 18.0
@export var seen_note := "Somebody saw that"

@export_group("Sending inspectors")
## When they come and how many is the district's (StageProfile); exposure sends more at once,
## floor(exposure x per_exposure).
@export var per_exposure := 3.0
## Never more than so many on the streets: the next waits in his office until one is home. Where the
## exposure calls for more, they come every so many seconds.
@export var most_out := 3
@export var hurried_visit := 90.0

@export_group("The inspector")
@export var speed := 2.4
@export var mass := 3.0
## Seconds he lies where he landed before he gets up and walks again; every further throw
## of the same inspector makes it this much shorter (the hand's work is Sisyphean).
@export var stun_seconds := 4.0
@export_range(0.0, 1.0) var stun_shortens := 0.25
## Metres between two who stand at one door.
@export var stands_beside := 1.8
## Metres a second he must fall to be heard when he comes down.
@export var lands_from := 2.0
## Seconds after leaving his office that he gives up and goes home.
@export var patience_seconds := 150.0
## He has arrived this close to the door he is after.
@export var arrive_radius := 2.5
@export var coat_color := Color(0.45, 0.4, 0.3)
@export var skin_color := Color(0.9, 0.75, 0.6)
## Metres he rises while the hand is over him, and how long that takes.
@export var hover_lift := 0.35
@export var hover_seconds := 0.12
## With the hand over him he stands still for so long and leans back by so much (radians), and not again
## within so many seconds.
@export var look_up_seconds := 0.5
@export var look_up_lean := 0.35
@export var look_up_again := 5.0
## His hat flies off when he is thrown: this share of his speed and so much up (metres a
## second), and the seconds it takes to be back on his head when he gets up.
@export var hat_share := 0.75
@export var hat_up := 5.0
@export var hat_mass := 0.3
@export var hat_back := 0.35
## Asleep it is so far down over his eyes.
@export var hat_asleep := Vector3(0.0, -0.17, 0.12)
@export var hat_asleep_leans := 0.45

@export_group("What they learn")
## From so many blocks won on they come with a helmet, and from so many as neighbours.
@export var helmet_from := 2
@export var disguise_from := 4
## The first throw only dents the helmet: he lies there so long, and it leans and gives so much.
@export var dent_seconds := 0.5
@export var dent_lean := 0.3
@export var dent_squash := 0.8
@export var helmet_color := Color("fbf8f0")
@export var tie_color := Color("c2281f")
@export var lock_color := Color("dba23a")
@export var moustache_color := Color("2b2724")
@export var disguise_shirts: Array[Color] = [Color("58a9dc"), Color("6aa84f"), Color("e8833a"), Color("7d5fb2")]
## Under the hand, typed: neighbours write by hand.
@export var disguise_name := "Mr. Normal, neighbour"
## Clicked, his moustache slips so far (metres, radians) and hangs there so long; held so long, it falls.
@export var slips_to := Vector3(0.12, -0.26, 0.06)
@export var slips_lean := 0.8
@export var slips_seconds := 0.5
@export var mask_holds := 0.3
## A pink sheet falls out of his case every so many seconds of walking, of this size (metres),
## and lies there so long.
@export var sheet_every := 3.5
@export var sheet_size := Vector2(1.4, 1.9)
@export var sheet_stays := 14.0
@export var sheet_falls := 0.7

@export_group("His way")
## His way is red dots on the street: this wide, one every so many metres, this far over
## the ground.
@export var trail_dot := 0.7
@export var trail_step := 1.9
@export var trail_lift := 0.12
@export var trail_color := Color("b3261e")

@export_group("At the door")
## Seconds he then looks around at the door, paid or not (0: he leaves at once).
@export var inspect_seconds := 45.0

@export_group("By taxi")
## For each block it loses, from this one on, City Hall pays one taxi: the next man who was thrown so far that he wouldn't
## make it on foot takes it (Cabs). `-- --taxi=0` turns them off for a game.
@export var taxi_on := true
@export var taxi_from_blocks := 2
## Metres a second it drives, the seconds getting in or out takes, and those he still walks from the corner to the door. He
## has at least so many more before he gives up.
@export var taxi_speed := 17.0
## It is there after so many seconds, however far it stood (it drives faster then).
@export var taxi_comes := 8.0
@export var taxi_boards := 0.8
@export var taxi_walks := 8.0
@export var taxi_spare := 12.0
## Metres before its place at which one hears it stop: the sound stands still 0.8 seconds later, as it does.
@export var taxi_heard := 5.9
## It stops so far from the middle of the street to let him out, he waits for it so far from there, and it parks so far
## from others.
@export var taxi_lane := 1.8
@export var taxi_kerb := 2.6
@export var taxi_apart := 6.0
## He holds on to his hat on its roof: how it leans.
@export var taxi_hat_leans := 0.15
## What he says to it, on the slip, and when he gets out.
@export var taxi_calls := "Taxi!"
@export var taxi_line := "by taxi"
@export var taxi_news := "They've got a taxi now."   # the Secretary, the first time
@export var taxi_out: Array[String] = ["Keep the change.", "City Hall pays."]

@export_group("Burying the file")
## Paperwork each time, and the exposure it removes.
@export var bury_paperwork := 100.0
@export var bury_exposure := 0.25
## Every file has a small grave beside the headquarters: how high the stone is, how far apart
## they are, how far off the wall, how many there is place for (then the oldest get a flower),
## and the seconds one takes to come up.
@export var grave_height := 2.6
@export var grave_gap := 3.0
@export var grave_from_wall := 2.4
@export var grave_most := 8
@export var grave_rises := 0.5
@export var grave_stone := Color("e9e4d8")
@export var grave_earth := Color("8a5a34")
@export var grave_flower := Color("e8833a")
@export var grave_ink := Color("24201c")
@export var grave_words := "HERE LIES\nFORM\n%s"
@export var grave_forms: Array[String] = ["27-B", "12-R", "9-C", "88", "4-A", "31-F", "60-D", "1-Z"]

@export_group("Red tape")
## What an inspector who got in leaves on a room (Tapes): the seconds it holds, and those before
## the end in which its corners come loose. A home is worth so much a point beside what shops earn.
@export var tape_seconds := 120.0
@export var tape_loosens := 20.0
@export var tape_home_share := 0.001
## In metres: how wide a strip is, how far off the wall, how far over the room; the yellow line
## round the room under the hand; how far a corner hangs when it falls. Seconds a strip takes.
@export var tape_width := 1.7
## The least the cross takes of the front, in windows and floors: a room may be smaller than its door.
@export var tape_least := Vector2(2.6, 2.0)
@export var tape_off := 0.75
@export var tape_over := 0.3
@export var tape_edge := 0.28
@export var tape_droop := 0.5
@export var tape_rip := 0.16
@export var tape_print: Texture2D = preload("res://assets/ui/city_hall/tape.png")
@export var tape_dark := Color(0.09, 0.08, 0.14, 0.66)
@export var tape_hot := Color("ffe45c")
## The light that goes on behind it when it is off.
@export var tape_light := Color(1.0, 0.84, 0.35, 0.6)
@export var tape_light_seconds := 0.8
@export var tape_left := "Red tape"
@export var tape_shut_one := "%s taped shut"
@export var tape_shut_many := "%d rooms taped shut"
@export var tape_advice := "Pull it off the wall."
## So many times the slip says that.
@export var tape_advises := 2
@export var tape_complaint := "He tried. They filed a complaint."

@export_group("Texts")
@export var papers_within := 0.8   # seconds in which several men's papers are one note
@export var papers_note := "Papers in order: -%d paperwork"
@export var short_note := "Short of papers: -%d paperwork"
@export var gave_up_note := "Inspector gave up"
## After so many throws he goes home (0: never), and what he says then, none of it twice before all of it was heard.
@export var throws_home := 3
@export var home_words: Array[String] = ["I'll write that nobody was in.", "I'll write that it rained.",
	"Address not found. By me.", "I'll send a letter. To myself.", "It's five somewhere. Not here."]
## On a roof he sits down, says this, and after so many seconds climbs down over the door.
@export var roof_words := "I'll wait here."
@export var roof_rest := 0.3
@export var roof_seconds := 3.0
@export var roof_crosses := 0.6
@export var roof_climbs := 0.9
@export var shift_words := "My shift is over."
## Before he goes he sits this long, and then sticks a pink note to the street, of this size
## (metres), so far beside him and a little askew. So many notes and hats stay about.
@export var home_sits := 1.0
@export var closed_stamp := "CASE CLOSED"
@export var closed_words := "Sorry we\nmissed you"
@export var closed_size := Vector2(3.4, 2.5)
@export var closed_beside := 2.8
@export var closed_tilt := 0.12
@export var closed_most := 10
@export var closed_paper := Color("f0a39d")
@export var closed_red := Color("b3261e")
## On his card at the edge, for so many seconds before it slides off.
@export var closed_card := "case closed"
@export var closed_seconds := 1.6
## The line on City Hall's slips.
@export var form_gives_up := "He gives up on the way."
@export var form_wants := "{paper} takes %d of your %d"
## On the one paper of several men: what each takes, or in his own line; and who has been paid or looks round.
@export var men_take := "each takes {paper} %d of your %d"
@export var men_wants := "{paper} %d"
@export var men_looks := "looks around"
@export var men_gives_up := "gives up on the way"
@export var form_costs := "Nobody joins now."
@export var form_looks := "looks around"
## The one about all who pass for neighbours.
@export var neighbour_one := "One neighbour is a fake."
@export var neighbours := "%d neighbours are fakes."
@export var neighbour_line := "He loses pink paper."
@export var neighbours_line := "They lose pink paper."
