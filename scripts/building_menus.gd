class_name BuildingMenus
extends Node
## What the tags over a building offer (HandTools draws them and reports the choice), and
## carrying it out. On one of yours: its rooms (opens the editor), one floor more, and at
## an office burying the file (opens a card, OfficeCards). On a neighbour of an open block:
## have it sign over next, or send a Rep to its door. On a closed block: aim the homes'
## pull at it, and on its office send the Fixer, or a Rep once he has opened it. Every tag
## says what it costs, or why it can't be had.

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
		_tag(&"sign", "Sign It Over Next", FREEDOM, _why_not_next(i),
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
		&"fixer": return breaches.send(building)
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
	var out: Array[Dictionary] = [_tag(&"win", "Stop Winning Them" if aimed else "Win This Block Over",
			FREEDOM, "" if aimed else pull.why_not(block),
			"pull %d, first asks %d" % [roundi(economy.points), roundi(pull.needed_for(block))])]
	if districts.is_key(i):
		if districts.is_key_open(i):
			out.append(_send_tag(i))
		else:
			out.append(_tag(&"fixer", "Send the Fixer", breaches.settings.line_color,
					breaches.why_not(building), "opens it for your Reps"))
	return out


func _send_tag(i: int) -> Dictionary:
	var why := campaigns.why_not(i)
	if why == "" and not campaigns.has_free_rep():
		why = "no free Rep: fit a Rep Center"
	return _tag(&"send", "Send a Rep", REP, why, "takes the office" if districts.is_key(i) else "twice as fast")


func _why_not_next(i: int) -> String:
	return "already next" if campaigns.next_in(districts.block_of(i)) == i else campaigns.why_not_sign(i)


func _why_not_floors(building: Node3D) -> String:
	if decrees.is_done(&"floors", building):
		return "as high as it goes"
	return "" if decrees.can_afford(&"floors", building) \
			else "needs " + decrees.price(&"floors", building)


## A tag that is greyed out with `why` when it can't be chosen, and shows `price` when it
## can; `effect` says what it does.
func _tag(id: StringName, label: String, color: Color, why: String, price: String,
		effect := "") -> Dictionary:
	var out := {"id": id, "label": label, "color": color, "note": why if why != "" else price,
			"enabled": why == ""}
	if effect != "":
		out.effect = effect
	return out
