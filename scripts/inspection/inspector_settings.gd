class_name InspectorSettings
extends Resource
## Every number of the city's answer: exposure, the inspectors that walk out of key
## buildings on a timer, what they demand, and burying the file.

@export var tick := 0.5

@export_group("Exposure")
## Exposure each Rep at work on a building adds, per minute.
@export var work_exposure_per_minute := 0.03
## Exposure a building taken adds, once.
@export var take_exposure := 0.03
## Exposure that goes away when an inspector catches the Fixer: City Hall is satisfied
## for a while.
@export var satisfied_exposure := 0.12

@export_group("Sending inspectors")
## A clerk of City Hall on a timer: the first comes this many seconds in, then one every
## interval_seconds; exposure sends more at once (1 + floor(exposure x per_exposure)).
@export var first_seconds := 150.0
@export var interval_seconds := 120.0
@export var per_exposure := 3.0
## One who could not get all he asked for comes back to the same building this much later;
## 0 = he takes what there is and never returns.
@export var return_seconds := 0.0

@export_group("The inspector")
@export var speed := 2.4
@export var mass := 3.0
## Seconds he lies where he landed before he gets up and walks again; every further throw
## of the same inspector makes it this much shorter (the hand's work is Sisyphean).
@export var stun_seconds := 4.0
@export_range(0.0, 1.0) var stun_shortens := 0.25
## Seconds after leaving his office that he gives up and goes home.
@export var patience_seconds := 150.0
## He has arrived this close to the door he is after.
@export var arrive_radius := 2.5
@export var coat_color := Color(0.45, 0.4, 0.3)
@export var skin_color := Color(0.9, 0.75, 0.6)
## Metres he rises while the hand is over him, and how long that takes.
@export var hover_lift := 0.35
@export var hover_seconds := 0.12

## His way is red dots on the street: this wide, one every so many metres, this far over
## the ground.
@export var trail_dot := 0.7
@export var trail_step := 1.9
@export var trail_lift := 0.12
@export var trail_color := Color("b3261e")

@export_group("What he demands")
## Paperwork he takes at a building of yours: this much, and this much more for every
## building you hold; each Security level of the building divides it.
@export var demand_paperwork := 15.0
@export var demand_per_building := 1.0
@export var security_step := 0.5

@export_group("Burying the file")
## Paperwork the first time, how it grows each time, and the exposure it removes.
@export var bury_paperwork := 60.0
@export var bury_growth := 1.5
@export var bury_exposure := 0.25

@export_group("Texts")
@export var papers_note := "Papers in order: -%d paperwork"
@export var short_note := "Short of papers: -%d paperwork"
@export var short_return_note := "Short of papers: -%d paperwork. He'll be back"
@export var gave_up_note := "Inspector gave up"
@export var form_title := "FORM 27-B · AUDIT NOTICE"
@export var form_target := "Inspector on his way to"
@export var form_arrives := "Arrives in %s"
@export var form_gives_up := "Gives up in %s"
@export var form_delayed := "Delayed, off the street"
@export var form_wants := "Wants %d paperwork · you have %d"
@export var form_advice := "He takes it at the door. Or lift him off the street."
@export var good_color := Color(0.75, 0.9, 1.0)
@export var bad_color := Color(1.0, 0.4, 0.35)
