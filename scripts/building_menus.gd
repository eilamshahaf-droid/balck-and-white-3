class_name BuildingMenus
extends Node
## What the tags over a building offer (HandTools draws them and reports the choice), and
## carrying it out. On one of yours, or one that asked you: its rooms (opens the editor) and one floor more. On a
## neighbour of an open block: have it join next (a Rep with nothing to do walks there by himself). On any house of a
## closed block: aim the homes' pull at it (the one it leaves waits), sign for the next house,
## and as the other way to the same end send the Fixer to its office, or a Rep once he has
## opened it. Where half of them have come over by themselves the first tag sends him to
## another office, and the one below sends him here anyway. Without a Fixer the office asks for one. Every tag says what it costs, or
## why it can't be had.

## The player asked to plan the rooms of `building`.
signal rooms_requested(building: Node3D)
## And to have a Secret Office, for a first Fixer.
signal hire_requested
## The last name of `block` waits: the player wants to say what becomes of it.
signal last_requested(block: int)
## The pen is to stay in the petitions.
signal pen_requested
## Or to hang something under the windows of `building`.
signal sills_requested(building: Node3D)

const D: DecreeSettings = preload("res://data/decrees.tres")
const UI: UiSettings = preload("res://data/ui.tres")
const PLAN := Color(0.6, 0.85, 1.0)
const WORK := Color(0.95, 0.7, 0.35)
const REP := Color(0.5, 0.75, 1.0)
const SILLS := Color(0.95, 0.6, 0.75)
const FREEDOM := Color(0.5, 0.9, 0.55)

@export var districts: Districts
@export var economy: Economy
@export var decrees: Decrees
@export var campaigns: Campaigns
@export var pull: Pull
@export var breaches: Breaches
@export var population: Population
@export var training: Training
@export var sills: Sills
@export var pen: Pen


## The tags for `building`; none on a free one.
func items(building: Node3D) -> Array[Dictionary]:
	var i := districts.index_of(building)
	if districts.plans(i):
		return _own_items(building, i)
	match districts.state_of(districts.block_of(i)):
		Districts.State.CLOSED: return _closed_items(i)
		Districts.State.FREE, Districts.State.LEFT: return []
	var out: Array[Dictionary] = [
		_tag(&"sign", "This One Next", FREEDOM, _why_not_next(i),
				"in %d s" % ceili(campaigns.seconds_for(i))),
	]
	return out if out.any(_can_be_had) else ([] as Array[Dictionary])


## Has a click on `building` anything to offer.
func offers(building: Node3D) -> bool:
	return items(building).any(_can_be_had)


## The one thing to be done at `building`, when it costs nothing: a click there does it, with no tag to ask again; &"" else.
func only_one(building: Node3D) -> StringName:
	var tags := items(building)
	return &"sign" if tags.size() == 1 and tags[0].id == &"sign" and _can_be_had(tags[0]) else &""


func _can_be_had(tag: Dictionary) -> bool:
	return tag.get("enabled", true)


## Carry out tag `id` on `building`. True when something was done.
func choose(id: StringName, building: Node3D) -> bool:
	var i := districts.index_of(building)
	var office := _closed_office(i)
	match id:
		&"floors": return decrees.issue(&"floors", building)
		&"rooms": rooms_requested.emit(building)
		&"hire": hire_requested.emit()
		&"sills": sills_requested.emit(building)
		&"pen": pen_requested.emit()
		&"last": last_requested.emit(districts.block_of(i))
		&"sign": return campaigns.put_first(i)
		&"send": return campaigns.send_all(districts.index_of(office))
		&"form": return pull.sign_ahead(districts.block_of(i)) or pull.fill_form(districts.block_of(i))
		&"win": return pull.aim(districts.block_of(i))
		&"fixer", &"fixer_here": return breaches.send(office)
		&"fixer_else": return breaches.send(breaches.other_than(office))
	return true


## The office of the closed block building `i` stands in, or null.
func _closed_office(i: int) -> Node3D:
	var block := districts.block_of(i)
	return districts.buildings[districts.office_of(block)] if districts.state_of(block) == Districts.State.CLOSED else null


## Seconds until tag `id` on `building` can be paid, when that is all it waits for; else INF.
func soon(id: StringName, building: Node3D) -> float:
	var sheets := Pull.S.form_paperwork
	var money := 0.0
	if id == &"floors" and not decrees.is_done(&"floors", building) and not decrees.is_sealed(building):
		sheets = decrees.cost(&"floors", building)
		money = decrees.money_cost(&"floors", building)
	elif id != &"form" or not pull.lacks_paper(districts.block_of(districts.index_of(building))):
		return INF
	return economy.rooms.wait_of(money, sheets, economy.money_rate, economy.paperwork_rate).seconds


func _own_items(building: Node3D, i: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = [_tag(&"rooms", "Rooms", PLAN, "", "%d residents" % economy.sum_of(i).residents)]
	if not districts.is_guest(i):
		out.append(_tag(&"floors", "+%d Floor" % D.floors_per_decree, WORK, _why_not_floors(building),
				decrees.price(&"floors", building)))
	if sills.is_open(i):
		out.append(_tag(&"sills", sills.settings.tag, SILLS, "", sills.settings.tag_note))
	return out


func _closed_items(i: int) -> Array[Dictionary]:
	var block := districts.block_of(i)
	var aimed := pull.targets.has(block)
	if pull.waits_last(block):
		var asks: Array[Dictionary] = [_tag(&"last", UI.strip_last, FREEDOM, "", UI.last_note)]
		if districts.is_key_open(districts.office_of(block)):
			asks.append(_send_tag(districts.office_of(block)))
		return asks
	var out: Array[Dictionary] = [_tag(&"win", UI.stop_words if aimed else "Win them over",
			FREEDOM, "" if aimed else pull.why_not(block), "{pull}" + pull.words(block),
			"" if aimed else _beside(block))]
	if aimed and Pull.S.form_on:   # on any house of the block, for the one that is next
		var next := pull.next_building(block)
		var ahead := pull.can_sign_ahead(block)
		out.push_front(_tag(&"form", Petition.sign_words(
				population.head_of(districts.buildings[next]), districts.is_key(next)),
				FREEDOM, "" if ahead else pull.why_not_form(block), "{paper} %d" % roundi(Pull.S.form_paperwork)))
		if pen.is_offered() and not pull.asks_last(block):
			out.append(_tag(&"pen", UI.pen_tag, FREEDOM, "", UI.pen_when % roundi(Economy.S.paperwork_cap)))
			out[-1].on = &"form"
	var office := _closed_office(i)
	var key := districts.index_of(office)
	if districts.is_key_open(key):
		out.append(_send_tag(key))
	elif breaches.has_fixer(office):   # he takes his orders there
		return out
	elif districts.joined_in(block) * 2 >= districts.block_members(block).size():
		out.append_array(_fixer_tags(office))
	else:
		var why := _why_no_fixer(office)
		if why == Breaches.NO_FIXER:
			out.append_array(_hire_tags(i))
			return out
		out.append(_tag(&"fixer", "Send the Fixer", breaches.settings.line_color, why,
				"then your Reps take the office" if i == key else "to the %s" % districts.key_name(key), _joining_too(block) if aimed else ""))
		if why != "" and training.progress_for(Resident.Rank.AGENT) > 0.0:
			out[-1].bar = training.progress_for(Resident.Rank.AGENT)
	return out


## What becomes of the blocks the homes pull at now when they turn to `block` too; when none
## has to wait, why one with an empty plot asks for less.
func _beside(block: int) -> String:
	if pull.why_not(block) != "":
		return ""
	if pull.targets.is_empty():
		return UI.lawn_tag if districts.has_plot(block) else ""
	var leaves := pull.leaves_for(block)
	if leaves < 0 and districts.has_plot(block):
		return UI.lawn_tag
	return _who_waits(leaves) if leaves >= 0 else UI.both_words % districts.block_name(pull.target)


## What happens to `block`, which the homes pull at now, when they turn to another.
func _who_waits(block: int) -> String:
	var joined := districts.joined_in(block)
	return UI.waits_words % districts.block_name(block) + ("" if joined == 0
			else UI.waits_stay % [joined, districts.block_members(block).size()])


## Why no Fixer can go to `building`; the first one may still be in training.
func _why_no_fixer(building: Node3D) -> String:
	var why := breaches.why_not(building)
	if why == Breaches.NO_FIXER and training.seconds_for(Resident.Rank.AGENT) > 0.0:
		var left := ceili(training.seconds_for(Resident.Rank.AGENT))
		@warning_ignore("integer_division")
		return "in training, %d:%02d" % [left / 60, left % 60]
	return why


## There is no Fixer yet: at an office the other way to win its block is to hire one. The houses
## don't speak of it.
func _hire_tags(i: int) -> Array[Dictionary]:
	if not districts.is_key(i):
		return []
	var secret := economy.rooms.settings.kind(&"secret")
	var out: Array[Dictionary] = [_tag(&"hire", UI.hire_words, breaches.settings.line_color,
			secret.locked_words if economy.rooms.is_locked(secret) else "",
			UI.hire_price % roundi(economy.rooms.money_of(secret)))]
	out[0].shape = secret   # the shape of the room that trains one
	return out


## The Fixer isn't what a block that comes over by itself waits for: another office first.
func _fixer_tags(building: Node3D) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var why := _why_no_fixer(building)
	if why == Breaches.NO_FIXER:
		return _hire_tags(districts.index_of(building))
	var other := breaches.other_than(building) if why == "" else null
	if other:
		out.append(_tag(&"fixer_else", "Send him to the\n%s" % districts.key_name(districts.index_of(other)),
				breaches.settings.line_color, "", UI.coming_over))
	var block := districts.block_of(districts.index_of(building))
	var says := "" if other else UI.coming_over
	if districts.was_won(block):
		says = UI.would_be_ours
	out.append(_tag(&"fixer_here", "Send him here anyway" if other else "Send the Fixer",
			breaches.settings.line_color, why, says, _joining_too(block) if pull.targets.has(block) else ""))
	out[-1].pale = true
	return out


## The neighbours sign there as well, and whoever is first has the block.
func _joining_too(block: int) -> String:
	var left := districts.block_members(block).size() - districts.joined_in(block)
	return UI.joining_too % [left, "" if left == 1 else "s"]


## The Reps who go to the office `i`, which the Fixer has opened.
func _send_tag(i: int) -> Dictionary:
	var why := campaigns.why_not(i)
	var free := campaigns.free_count()
	if why == "" and free == 0:
		why = "no free Rep: fit a Rep Center"
	var wanted := Campaigns.S.office_reps - campaigns.crew_sent(i)
	if wanted <= 0:
		why = UI.send_enough
	var joined := districts.joined_in(districts.block_of(i))
	var go := mini(free, wanted)
	var out := _tag(&"send", UI.send_words % go if go > 1 else "Send a Rep", REP, why, UI.send_free % free,
			"" if joined == 0 else UI.sign_again % joined)
	out.main = why == ""
	return out


func _why_not_next(i: int) -> String:
	return "already next" if campaigns.next_in(districts.block_of(i)) == i else campaigns.why_not_sign(i)


func _why_not_floors(building: Node3D) -> String:
	if decrees.is_done(&"floors", building):
		return "as high as it goes"
	if decrees.is_sealed(building):
		return UI.floors_sealed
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
