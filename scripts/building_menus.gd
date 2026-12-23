class_name BuildingMenus
extends Node
## What the tags over a building offer (HandTools draws them and reports the choice), and
## carrying it out. On one of yours: its rooms (opens the editor), one floor more, and at
## an office burying the file (opens a card, OfficeCards). On a neighbour of an open block:
## have it join next, or send a Rep to its door. On a closed block: aim the homes' pull at
## it, and on its office, as the other way to the same end, send the Fixer, or a Rep once he
## has opened it. Where half of them have come over by themselves the first tag sends him to
## another office, and the one below sends him here anyway. Every tag says what it costs, or
## why it can't be had.

## The player asked to plan the rooms of `building`.
signal rooms_requested(building: Node3D)
## The card for &"bury" was asked for: nothing is spent yet.
signal card_requested(id: StringName, building: Node3D)

const D: DecreeSettings = preload("res://data/decrees.tres")
const PLAN := Color(0.6, 0.85, 1.0)
const WORK := Color(0.95, 0.7, 0.35)
const REP := Color(0.5, 0.75, 1.0)
const FREEDOM := Color(0.5, 0.9, 0.55)

@export var districts: Districts
@export var economy: Economy
@export var decrees: Decrees
@export var inspectors: Inspectors
@export var campaigns: Campaigns
@export var pull: Pull
@export var breaches: Breaches


## The tags for `building`; none on a free one.
func items(building: Node3D) -> Array[Dictionary]:
	var i := districts.index_of(building)
	if districts.is_yours(i):
		return _own_items(building, i)
	match districts.state_of(districts.block_of(i)):
		Districts.State.CLOSED: return _closed_items(building, i)
		Districts.State.FREE: return []
	return [
		_tag(&"sign", "This One Next", FREEDOM, _why_not_next(i),
				"in %d s" % ceili(campaigns.seconds_for(i))),
		_send_tag(i),
	]


## Carry out tag `id` on `building`. True when something was done.
func choose(id: StringName, building: Node3D) -> bool:
	var i := districts.index_of(building)
	match id:
		&"floors": return decrees.issue(&"floors", building)
		&"rooms": rooms_requested.emit(building)
		&"bury": card_requested.emit(id, building)
		&"sign": return campaigns.put_first(i)
		&"send": return campaigns.send(i)
		&"win": return pull.aim(districts.block_of(i))
		&"fixer", &"fixer_here": return breaches.send(building)
		&"fixer_else": return breaches.send(breaches.other_than(building))
	return true


func _own_items(building: Node3D, i: int) -> Array[Dictionary]:
	var sum := economy.sum_of(i)
	var out: Array[Dictionary] = [
		_tag(&"rooms", "Rooms", PLAN, "", "%d residents" % sum.residents),
		_tag(&"floors", "+%d Floor" % D.floors_per_decree, WORK, _why_not_floors(building),
				decrees.price(&"floors", building)),
	]
	if districts.is_office(i):
		out.append(_tag(&"bury", "Bury the File", Color(0.7, 0.7, 0.78), inspectors.why_not_bury(),
				"%d paperwork" % roundi(inspectors.bury_cost()), "less exposure"))
	return out


func _closed_items(building: Node3D, i: int) -> Array[Dictionary]:
	var block := districts.block_of(i)
	var aimed := pull.target == block
	var out: Array[Dictionary] = [_tag(&"win", "Stop winning them" if aimed else "Win them over",
			FREEDOM, "" if aimed else pull.why_not(block), "{pull}" + pull.words(block))]
	if not districts.is_key(i):
		return out
	if not aimed:
		out[0].or_next = true
	if districts.is_key_open(i):
		out.append(_send_tag(i))
	elif districts.joined_in(block) * 2 >= districts.block_members(block).size():
		out.append_array(_fixer_tags(building))
	else:
		var why := breaches.why_not(building)
		out.append(_tag(&"fixer", "Send the Fixer", breaches.settings.line_color, why, "then Reps take it"))
		if why == Breaches.NO_FIXER:   # the shape of the room that trains one
			out[-1].shape = economy.rooms.settings.kind(&"secret")
	return out


## The Fixer isn't what a block that comes over by itself waits for: another office first.
func _fixer_tags(building: Node3D) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var why := breaches.why_not(building)
	var other := breaches.other_than(building) if why == "" else null
	if other:
		out.append(_tag(&"fixer_else", "Send him to the\n%s" % districts.key_name(districts.index_of(other)),
				breaches.settings.line_color, "", "They are already coming over"))
	out.append(_tag(&"fixer_here", "Send him here anyway" if other else "Send the Fixer",
			breaches.settings.line_color, why, "" if other else "They are already coming over"))
	out[-1].pale = true
	return out


func _send_tag(i: int) -> Dictionary:
	var why := campaigns.why_not(i)
	if why == "" and not campaigns.has_free_rep():
		why = "no free Rep: fit a Rep Center"
	var joined := districts.joined_in(districts.block_of(i))
	var does := "twice as fast"
	if districts.is_key(i):
		does = "takes the office" if joined == 0 else "The %d who joined will\nhave to sign over again" % joined
	return _tag(&"send", "Send a Rep", REP, why, does)


func _why_not_next(i: int) -> String:
	return "already next" if campaigns.next_in(districts.block_of(i)) == i else campaigns.why_not_sign(i)


func _why_not_floors(building: Node3D) -> String:
	if decrees.is_done(&"floors", building):
		return "as high as it goes"
	return "" if decrees.can_afford(&"floors", building) \
			else "needs " + decrees.price(&"floors", building)


## A tag that is paler, with `why`, when it can't be chosen, and shows `price` when it can;
## `effect` says what it does. Further keys: ActionTags.
func _tag(id: StringName, label: String, color: Color, why: String, price: String,
		effect := "") -> Dictionary:
	var out := {"id": id, "label": label, "color": color, "note": why if why != "" else price,
			"enabled": why == ""}
	if effect != "":
		out.effect = effect
	return out
