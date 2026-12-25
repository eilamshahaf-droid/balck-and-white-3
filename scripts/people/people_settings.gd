class_name PeopleSettings
extends Resource
## Every tunable number for the city's residents: who they are, how they move.
## Open data/people.tres in Godot and change values in the Inspector.

@export_group("Population")
## Every home (a building) gets at least this many residents; each record stands for a
## group of like people. A building is yours once most of them believe, so this and the
## family size set how many conversions a building takes. The total is that or
## resident_count, whichever is more.
@export var min_residents_per_home := 1
@export var resident_count := 200
## One resident in this many walks the streets at a time (at least one from
## every lived-in home); the rest are indoors. Each body on the street costs
## frame time, so this is the knob for slower computers.
@export var residents_per_body := 25
## Seconds between one person going indoors and another coming out (out of view).
@export var swap_interval := 0.5
@export var family_size_min := 1
@export var family_size_max := 3
## Buildings taller than this are glass office towers: people work there but don't live
## there. None in the Slums (its towers are housing), so every building has residents to
## win over; a later stage's profile brings office towers back.
@export var office_height := 1000.0

@export_group("Walking")
## How far (in metres) people wander from their home corner.
@export var home_range := 90.0
@export var walk_speed_min := 2.0
@export var walk_speed_max := 4.0
## People spread across the street instead of walking one line.
@export var lane_spread := 3.0
@export var notice_pause_min := 1.0
@export var notice_pause_max := 2.0
## Seconds between the lines somebody at work repeats.
@export var errand_line_min := 4.0
@export var errand_line_max := 7.0
## Chance to actually speak each time; with several followers at one building most stay quiet.
@export_range(0.0, 1.0) var errand_line_chance := 0.35

@export_group("Set down by the hand")
## Somebody set down on a building, or this close to its walls, is taken to mean it.
@export var set_down_reach := 3.0

@export_group("The Secretary")
## Drawn this many times larger, so the crowd can pick them out.
@export var priest_scale := 1.5

@export_group("Yawning")
## He stretches so much of his height, for so long.
@export var yawn_seconds := 1.4
@export var yawn_stretch := 0.22

@export_group("Falling")
@export var gravity := 20.0
@export var hard_landing_speed := 14.0
@export var tumble_min_speed := 3.0
@export var get_up_time := 0.6
## Impact speed below which a person the hand lets go of without throwing lands on their feet.
@export var set_down_max_impact := 16.0
## A Rep or a Fixer let go of by a hand slower than this (metres a second) is set down, not thrown.
@export var set_down_speed := 12.0

@export_group("Names")
@export var first_names: PackedStringArray = []
@export var last_names: PackedStringArray = []
## How the ones who were in a house before you are spoken to.
@export var addresses := PackedStringArray(["Mr.", "Mrs."])

@export_group("On their tape in the planner")
@export var no_work := "Looking for work."
@export var no_room := "Waiting for a room."
@export var not_moving := "Not moving."
@export var came_with_it := "Came with the house."
@export var lights_candles := "Lights the candles."
## Of a Rep, the Fixer or the Secretary.
@export var of_yours := "Your %s."
@export var name_font := 22
@export var line_font := 17
@export var name_pad := Vector2(10, 6)
## Pixels over the head, and how wide at least somebody can be pointed at.
@export var name_over := 6.0
@export var name_reach := 20.0

@export_group("Debug card")
## With B on, the card shows whoever stands within this many metres of the cursor.
@export var card_pick_radius := 4.0
## Seconds between redraws of the lines to family, home and work.
@export var card_refresh := 0.1


## The names somebody gets by a number of his own (accessors, see UnitSettings).
func first_name(n: int) -> String:
	return first_names[absi(n) % first_names.size()]


func last_name(n: int) -> String:
	return last_names[absi(n) % last_names.size()]


func address(n: int) -> String:
	return addresses[absi(n) % addresses.size()]
