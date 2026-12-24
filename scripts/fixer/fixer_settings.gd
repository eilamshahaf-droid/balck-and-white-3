class_name FixerSettings
extends Resource
## The Fixer at a key building (breaches.gd): what his quiet and loud actions cost and
## bring, when exposure stops him, and each key building's own actions. Load with
## load(), not preload(): `sets` is a typed array of a custom class.

@export var tick := 1.0

@export_group("Quiet actions")
## Slow, and nobody ever notices.
@export var quiet_paperwork := 15.0
@export var quiet_money := 30.0
@export var quiet_exposure := 0.0
## Share of the key building's bar one action fills.
@export_range(0.0, 1.0) var quiet_progress := 0.25
@export var quiet_seconds := 50.0

@export_group("Loud actions")
## Big cost, big progress, and an inspector is sent to the Fixer's door.
@export var loud_paperwork := 60.0
@export var loud_money := 60.0
@export var loud_exposure := 0.12
@export_range(0.0, 1.0) var loud_progress := 0.45
@export var loud_seconds := 30.0

@export_group("The envelope")
## A fourth action at every office, once the block whose office holds it (DistrictSettings.holds)
## is won: for much money and nothing else.
@export var envelope: FixerAction
@export var envelope_money := 600.0
@export_range(0.0, 1.0) var envelope_progress := 0.3
@export var envelope_seconds := 30.0

@export_group("Lying low")
## From this exposure on the Fixer starts nothing until it fades.
@export_range(0.0, 1.0) var gate_exposure := 0.7
## And why, in words.
@export var too_exposed := "too many eyes on him"
## Share of a key building's bar lost a minute while the Fixer is not there.
@export_range(0.0, 1.0) var left_fade_per_minute := 0.02
## Share of the bar lost when an inspector at the door finds no paperwork and the Fixer
## is sent back.
@export_range(0.0, 1.0) var caught_loss := 0.3

@export_group("Look")
@export var line := "Nothing to see here."
@export var line_color := Color(0.75, 0.6, 1.0)
@export var caught_note := "Fixer sent back to the office"
@export var left_note := "no Fixer"
@export var case_header := "OFFICE BUILDING"
@export var case_foreseen := "in %d seconds"
@export var case_doing := "%s, %d s"
@export var case_coming := "The Fixer is coming"
@export var case_waiting := "The Fixer waits for orders"
@export var case_here := "He waits for orders"
## On its yellow button: when the building is in sight, and when it isn't.
@export var case_orders := "Orders"
@export var case_show := "Show me"
## On the card of an office Reps are taking, when it isn't in sight.
@export var case_reps := "%s · REP AT WORK"
@export var loud_flag := "LOUD"
@export var card_opens := "Opens %d%%"
@export var card_paperwork := "-%d paperwork"
## What the action does to the exposure: an open eye, or a closed one for nothing.
@export var card_exposure := "{eye} +%d%%"
@export var card_clean := "{shut_eye}"
@export var card_money := "-$%d"
@export var card_inspector := "Brings an inspector here"

@export_group("Each key building's actions")
@export var sets: Array[FixerActionSet] = []


func paperwork(a: FixerAction) -> float:
	if a == envelope:
		return 0.0
	return loud_paperwork if a.loud else quiet_paperwork


func money(a: FixerAction) -> float:
	if a == envelope:
		return envelope_money
	return loud_money if a.loud else quiet_money


func exposure(a: FixerAction) -> float:
	if a == envelope:
		return 0.0
	return loud_exposure if a.loud else quiet_exposure


func progress(a: FixerAction) -> float:
	if a == envelope:
		return envelope_progress
	return loud_progress if a.loud else quiet_progress


func seconds(a: FixerAction) -> float:
	if a == envelope:
		return envelope_seconds
	return loud_seconds if a.loud else quiet_seconds


## The actions at the key building called `key`; the first set when none has its name.
func actions_for(key: String) -> Array[FixerAction]:
	for s in sets:
		if s.key == key:
			return s.actions
	return sets[0].actions if not sets.is_empty() else ([] as Array[FixerAction])
