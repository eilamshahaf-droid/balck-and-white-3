class_name Campaigns
extends Node
## Buildings that become yours. In an open block (your own, or a taken one) the buildings
## sign over one at a time, the nearest to its office first; the player can put another at
## the front ("Sign it over"). A Rep at the door halves the time, and a knock takes a part of it (Knocks). A closed block's office
## that the Fixer has opened is taken by the Reps at its door. The god's hand over
## that office doubles it. A Rep with nothing to do goes to the next house to sign over by himself and
## helps there until it has (`_help`); he counts as free. The hand sets Reps down at doors; the tag
## "Send a Rep" sends the nearest free one to an office.

## A Rep the hand set down at `building` has nothing to do there, and `why`.
signal mark_refused(building: Node3D, why: String)
## `building` signed over, or its office was taken.
signal taken(building: Node3D)
## `building` is next to sign over in its block.
signal next_changed(building: Node3D)

const S: CampaignSettings = preload("res://data/campaigns.tres")
const E: EconomySettings = preload("res://data/economy.tres")

@export var districts: Districts
@export var population: Population
@export var hand: GodHand
@export var plots: Plots
@export var inspectors: Inspectors

## The Reps who took the last office.
var last_crew := 0
## The office the hand is a little beside of: it helps that one, never the neighbour it is on (JoinOutline).
var beside: Node3D

var _done: Dictionary[int, float] = {}    # building -> how much of its bar is full, 0..1
var _next: Dictionary[int, int] = {}      # open block -> the building that signs now
var _crews: Dictionary[int, Array] = {}   # building -> the Reps (Citizens) sent to its door
var _helping := {}   # Reps (Citizens) who went to a house by themselves -> that house
var _help_in := 0.0   # seconds until the next one sets out
var _going_home := {}   # Reps (Citizens) with nothing to do where they were set down (a set)
var _timer := 0.0
var _told_stairs := false


func _ready() -> void:
	population.canvasser_set_down.connect(_on_canvasser_set_down)
	districts.block_changed.connect(_on_block_changed)


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or districts.headquarters < 0:
		return
	_timer = S.tick
	for index: int in _crews.keys():
		_crews[index] = _crews[index].filter(
				func(a: Variant) -> bool: return is_instance_valid(a) and (a as Citizen).on_errand)
		if _crews[index].is_empty():
			_crews.erase(index)
	_help_in -= S.tick
	if _help_in <= 0.0:
		_help_in = S.help_every
		_help()
	for block in districts.block_count():
		if districts.is_open(block):
			_sign(block)
	for index in districts.keys:
		if districts.is_key_open(index) and not districts.is_yours(index):
			_work(index)


## The building that signs over now in open block `block`, or -1 when all are yours.
func next_in(block: int) -> int:
	return _next.get(block, -1)


## Is building `index` signing over or being taken right now.
func is_at_work(index: int) -> bool:
	return speed_of(index) > 0.0


## How far building `index` is, 0..1.
func progress_of(index: int) -> float:
	return _done.get(index, 0.0)


## Seconds left at the speed there is now; INF while nothing happens.
func seconds_left(index: int) -> float:
	var speed := speed_of(index)
	return (1.0 - progress_of(index)) * seconds_for(index) / speed if speed > 0.0 else INF


## Seconds the whole of building `index` takes at speed 1.
func seconds_for(index: int) -> float:
	return S.seconds_for_office(districts.settled_count() - districts.freed_count()) if districts.is_key(index) \
			else S.seconds_per_place * districts.places_of(index)


## How fast the bar of building `index` fills now, 0 when it doesn't.
func speed_of(index: int) -> float:
	var speed := 0.0
	if districts.is_key(index):
		speed = mini(crew_at(index), S.office_reps) * plots.taking() * (E.attention if is_watched(index) else 1.0)
	elif next_in(districts.block_of(index)) == index and not inspectors.is_watching():   # nobody signs under his eyes
		speed = S.rep_speed if crew_at(index) > 0 else 1.0
	return speed * plots.haste()


## A share of what is left at building `index` is done at once.
func hurry(index: int, share: float) -> void:
	_done[index] = lerpf(progress_of(index), 1.0, share)


## The god's hand is over building `index`, or close beside it.
func is_watched(index: int) -> bool:
	return (beside if beside else hand.pointed_part) == districts.buildings[index]


## Building `index` is the next of its block to sign over.
func put_first(index: int) -> bool:
	var block := districts.block_of(index)
	if why_not_sign(index) != "" or next_in(block) == index:
		return false
	_next[block] = index
	next_changed.emit(districts.buildings[index])
	_help_in = 0.0
	return true


## Why building `index` can't sign over now; "" when it can.
func why_not_sign(index: int) -> String:
	if districts.is_yours(index):
		return "already yours"
	var block := districts.block_of(index)
	if districts.is_open(block):
		return ""
	if districts.state_of(block) == Districts.State.FREE:
		return "free: it needs nobody"
	return "a closed block: click its office building"


## Why a Rep has nothing to do at building `index`; "" when there is work.
func why_not(index: int) -> String:
	if index == districts.appealed:   # a word with the clerk
		return ""
	if districts.is_key(index) and not districts.is_yours(index) \
			and districts.state_of(districts.block_of(index)) == Districts.State.CLOSED:
		return "" if districts.is_key_open(index) else "locked: the Fixer opens it first"
	return why_not_sign(index)


## Send the nearest free Rep to building `index`. False when there is no work or no Rep.
func send(index: int) -> bool:
	if why_not(index) != "":
		return false
	var rep := _nearest_free(districts.buildings[index].global_position)
	if rep == null:
		return false
	_put_to_work(rep, index)
	return true


## Send as many Reps to the office `index` as can still share the work there. False when none goes.
func send_all(index: int) -> bool:
	var sent := false
	for k in S.office_reps - crew_sent(index):
		sent = send(index) or sent
	return sent


## Is there a Rep to send.
func has_free_rep() -> bool:
	return population.free_reps().any(_is_free)


func free_count() -> int:
	return population.free_reps().filter(_is_free).size()


## `r` is on his feet and at no door, on his way home from one, or helping by himself.
func _is_free(r: Resident) -> bool:
	return r.body.can_answer() or _going_home.has(r.body) or _helping.has(r.body) and r.body.on_errand


## Reps sent to building `index`, on the way or there.
func crew_sent(index: int) -> int:
	return (_crews.get(index, []) as Array).size()


## Reps at the door of building `index`.
func crew_at(index: int) -> int:
	var n := 0
	for a: Variant in _crews.get(index, []):
		n += int(is_instance_valid(a) and (a as Citizen).on_errand and (a as Citizen).errand_arrived)
	return n


## A Rep who helped at a house that isn't next any more is done there; and the nearest one with nothing
## to do walks to a house that signs over next and has nobody at its door.
func _help() -> void:
	for body: Variant in _helping.keys():
		var house: int = _helping[body]
		if not is_instance_valid(body) or not (_crews.get(house, []) as Array).has(body):
			_helping.erase(body)
		elif next_in(districts.block_of(house)) != house:
			_helping.erase(body)
			_crews[house].erase(body)
			(body as Citizen).end_errand()
	for block: int in _next:
		var index := _next[block]
		if crew_sent(index) > 0 or districts.is_yours(index):
			continue
		var idle := population.free_reps().filter(func(r: Resident) -> bool: return r.body.can_answer())
		var rep := _nearest_of(idle, districts.buildings[index].global_position)
		if rep:
			_put_to_work(rep, index)
			_helping[rep.body] = index
		return   # one at a time


## The next building of open block `block` signs over a little more.
func _sign(block: int) -> void:
	if not _next.has(block) or districts.is_yours(_next[block]):
		var index := _nearest_unsigned(block)
		if index < 0:
			_next.erase(block)
			return
		_next[block] = index
		next_changed.emit(districts.buildings[index])
	_work(_next[block])


func _work(index: int) -> void:
	var speed := speed_of(index)
	if speed <= 0.0:
		return
	_done[index] = progress_of(index) + speed * S.tick / seconds_for(index)
	if _done[index] < 1.0:
		return
	_done.erase(index)
	if districts.is_key(index) and not _told_stairs:
		_told_stairs = true
		Voice.say(_crews[index][0], S.stairs_line)
	last_crew = crew_sent(index)
	_send_home(index)
	districts.take(index)
	taken.emit(districts.buildings[index])


## The building of `block` nearest its office that is not yours, or -1.
func _nearest_unsigned(block: int) -> int:
	var from := districts.buildings[districts.office_of(block)].global_position
	var best := -1
	var best_d := INF
	for i in districts.block_members(block):
		var d := districts.buildings[i].global_position.distance_squared_to(from)
		if not districts.is_yours(i) and d < best_d:
			best_d = d
			best = i
	return best


## The whole block came over by itself, gave up or was lost: the Reps there go home.
func _on_block_changed(block: int, state: Districts.State) -> void:
	if state == Districts.State.CLOSED:   # lost again: nobody signs there any more
		if _next.has(block):
			_done.erase(_next[block])
			_send_home(_next[block])
			_next.erase(block)
	elif state == Districts.State.FREE or state == Districts.State.LEFT:
		_send_home(districts.office_of(block))
		_done.erase(districts.office_of(block))


## The Reps at building `index` are free again.
func release(index: int) -> void:
	_send_home(index)


func _send_home(index: int) -> void:
	for a: Variant in _crews.get(index, []):
		if is_instance_valid(a):
			(a as Citizen).end_errand()
	_crews.erase(index)


## The hand set a Rep down at `building`: he works at its door, and it signs over first. With
## nothing to do there he walks back to the headquarters.
func _on_canvasser_set_down(r: Resident, building: Node3D) -> void:
	var index := districts.index_of(building)
	var why := why_not(index)
	if why != "":
		mark_refused.emit(building, S.nothing_for_reps % (why.get_slice(": ", 1) if why.contains(": ") else why))
		if is_instance_valid(r.body):
			_walk_home(r.body)
	elif is_instance_valid(r.body):
		_put_to_work(r, index)


func _put_to_work(r: Resident, index: int) -> void:
	var building := districts.buildings[index]
	for other: int in _crews:
		_crews[other].erase(r.body)
	_going_home.erase(r.body)
	_helping.erase(r.body)
	# Lifted from this very door and set down again: the errand ended in the hand.
	r.body.send_on_errand(_spot_outside(building), building.global_position, INF, S.missionary_line)
	if not _crews.has(index):
		_crews[index] = []
	_crews[index].append(r.body)
	if not districts.is_key(index):
		put_first(index)


func _walk_home(rep: Citizen) -> void:
	var home := districts.start_building()
	rep.send_on_errand(_spot_outside(home), home.global_position, 0.0, "")
	_going_home[rep] = true
	rep.tree_exited.connect(func() -> void: _going_home.erase(rep), CONNECT_ONE_SHOT)


func _nearest_free(from: Vector3) -> Resident:
	return _nearest_of(population.free_reps().filter(_is_free), from)


func _nearest_of(reps: Array[Resident], from: Vector3) -> Resident:
	var best: Resident = null
	var best_d := INF
	for r in reps:
		var d := r.body.global_position.distance_squared_to(from)
		if d < best_d:
			best_d = d
			best = r
	return best


## The pavement in front of `building`, somewhere along the wall.
func _spot_outside(building: Node3D) -> Vector3:
	var half := BuildingBox.size_of(building).x / 2.0
	return BuildingBox.door_of(building, randf_range(-half, half) * 0.8)


## What a saved city keeps of this (Saving): the bars, who signs next, and which Reps are at
## which door.
func to_save() -> Dictionary:
	var crews := {}
	for index in _crews:
		crews[index] = _crews[index].filter(func(a: Variant) -> bool: return is_instance_valid(a)) \
				.map(func(a: Citizen) -> int: return a.resident.id)
	var helping := _helping.keys().filter(func(a: Variant) -> bool: return is_instance_valid(a)) \
			.map(func(a: Citizen) -> int: return a.resident.id)
	return {"done": _done, "next": _next, "crews": crews, "helping": helping, "told_stairs": _told_stairs}


## Back to a saved city: after Population, whose Reps stand where they stood.
func from_save(saved: Dictionary) -> void:
	_done.assign(saved.done)
	_told_stairs = saved.get("told_stairs", false)
	_next.assign(saved.next)
	for index: int in saved.crews:
		for id: int in saved.crews[index]:
			var rep := population.residents[id]
			if is_instance_valid(rep.body):
				_put_to_work(rep, index)
				if saved.get("helping", []).has(id):
					_helping[rep.body] = index
