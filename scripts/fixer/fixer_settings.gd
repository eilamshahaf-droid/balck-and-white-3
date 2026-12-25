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
@export var quiet_seconds := 50.0

@export_group("Loud actions")
## Big cost, big progress, and an inspector is sent to the Fixer's door.
@export var loud_paperwork := 60.0
@export var loud_money := 60.0
@export var loud_exposure := 0.12
@export var loud_seconds := 30.0

@export_group("The envelope")
## A fourth action at every office, once the block whose office holds it (StageProfile.holds)
## is won: for much money and nothing else.
@export var envelope: FixerAction
@export var envelope_money := 600.0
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

@export_group("The neighbours let him in")
## All houses of a block together fill so much of his bar as they sign, where an order of his was done.
@export_range(0.0, 1.0) var names_fill := 0.333

@export_group("They have heard of him")
## So much more of what an order fills for every office you hold; not of the envelope.
@export var heard_share := 0.25
## Over his cards, and under it how many offices that is.
@export var heard_words := "They've heard of me."
@export var heard_office := "1 office"
@export var heard_offices := "%d offices"

@export_group("What he says")
## With every second job he starts he says something: the job's own joke, and once that was heard one of these.
@export var jokes: PackedStringArray = ["I was never here. Sign that.", "The lock was a formality.",
		"Their coffee is worse than ours.", "I left the light on. On purpose."]

@export_group("Look")
@export var line := "Nothing to see here."
@export var line_color := Color(0.75, 0.6, 1.0)
@export var caught_note := "Fixer sent back to the office"
## On the tag of an office he has left half open.
@export var left_note := "%d%% open, no Fixer there"
## The same, where the man from the cellar did something for nothing (Favour).
@export var favour_note := "%d%% open, as a favour"
@export var case_header := "OFFICE BUILDING"
@export var case_foreseen := "in %d seconds"
@export var case_doing := "%s, %d s"
@export var case_coming := "The Fixer is coming"
## On its yellow button.
## Over an office whose block came over while he was at an order there; what came back.
@export var back_note := "not charged: %s back"
## On his sign at the edge while he has none, over where he is.
@export var asks_words := "Any work for me?"
@export var case_orders := "Orders for the Fixer"
@export var card_opens := "Opens %d%%"
## The same with what it would be if nobody had heard of him, struck out, and then what it is.
@export var card_opens_more := "Opens {~%d} "
@export var card_opens_now := "%d%%"
@export var card_paperwork := "-%d{paper}"
## What the action does to the exposure: an open eye, or a closed one for nothing.
@export var card_exposure := "{eye} +%d%%"
@export var card_clean := "{shut_eye}"
@export var card_money := "-$%d"
@export var card_inspector := "one comes"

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


## Share of the key building's bar `a` fills when nobody has heard of him (else Breaches.progress).
func progress(a: FixerAction) -> float:
	var stage := StageProfile.now()
	if a == envelope:
		return stage.envelope_fills
	return stage.loud_fills if a.loud else stage.quiet_fills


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
