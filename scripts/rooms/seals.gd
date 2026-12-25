class_name Seals
extends Node
## The floors City Hall sealed before you came, in a district that has them
## (StageProfile.sealed): one in every ordinary house and in every office but the headquarters,
## another one from house to house. Nothing can be built on a sealed floor and the house gets no
## new one above it (Decrees); the stairs go through. In a house you plan it can be opened once and for
## good, with papers that cost more each time, or by tearing the paper off, which everybody
## sees. The room behind it is yours then (Rooms). When City Hall gives up they all fall.

## The seal of house `index` is off; with `torn` the hand did it, else it cost papers.
signal opened(index: int, seal: FloorSeal, torn: bool)
## All seals there are were put on.
signal sealed
## City Hall gave up, and the seal of house `index` fell, as number `turn` (0 the first).
signal fell(index: int, turn: int)
## And that was the last of them.
signal all_fell

const S: SealSettings = preload("res://data/seals.tres")
## A house that has one carries this, with the floor it is on (Decrees, StreetDoors).
const MARK := &"sealed"

@export var districts: Districts
@export var faith: Faith

## The seals that are still on (building index).
var on: Dictionary[int, FloorSeal] = {}
## How many were opened with papers so far.
var filed := 0

var _falling: Array[int] = []   # the houses whose seal is still to fall, the next one last
var _fallen := 0
var _next_falls := 0.0
var _rest_apart := 0.0   # between those nobody hears any more

var _kinds: RoomSettings = load("res://data/rooms.tres")


func _ready() -> void:
	set_process(false)
	if StageProfile.now().sealed:
		districts.layout_ready.connect(_seal_all)


func _process(delta: float) -> void:
	_next_falls -= delta
	if _next_falls > 0.0:
		return
	if _falling.is_empty():
		set_process(false)
		all_fell.emit()
		return
	var index: int = _falling.pop_back()
	if on.has(index):
		fell.emit(index, _fallen)   # first, so that the paper falls instead of being gone
		if districts.plans(index):
			_take_off(index, false)
		else:
			on.erase(index)
			districts.buildings[index].remove_meta(MARK)
		_fallen += 1
	var far := clampf(float(_fallen - S.falls_climb) / S.falls_heard, 0.0, 1.0)
	if _fallen == S.falls_climb + S.falls_heard:
		_rest_apart = minf(S.falls_rest / maxi(_falling.size(), 1), S.falls_apart_last)
	_next_falls += _rest_apart if _fallen >= S.falls_climb + S.falls_heard else lerpf(S.falls_apart, S.falls_apart_last, far)


## City Hall is gone, and so is the last seal (Farewell): what it sealed opens, down the street from its last
## office on, the first after so many seconds.
func let_fall(after: float) -> void:
	_falling.assign(on.keys())
	var from := districts.buildings[districts.left_office()].global_position
	_falling.sort_custom(func(a: int, b: int) -> bool:
		return districts.buildings[a].global_position.distance_squared_to(from) \
				> districts.buildings[b].global_position.distance_squared_to(from))
	_next_falls = after
	set_process(true)


## The seal on house `index`, or null.
func of(index: int) -> FloorSeal:
	return on.get(index)


## Paperwork the next one costs.
func price() -> float:
	return minf(S.paper_first + S.paper_more * filed, S.paper_most)


## Why house `index` can't be opened with papers now; "" when it can.
func why_not_open(index: int) -> String:
	if not on.has(index) or not districts.plans(index):
		return "not your building"
	return "" if faith.belief_pool >= price() else "%d paperwork short" % ceili(price() - faith.belief_pool)


## Why the paper can't be torn off house `index` now; "" when it can.
func why_not_tear(index: int) -> String:
	if not on.has(index) or not districts.plans(index):
		return "not your building"
	return S.watched if faith.exposure >= S.tear_gate else ""


## Open the floor of house `index` as it should be done. False when it can't be.
func open(index: int) -> bool:
	if why_not_open(index) != "":
		return false
	faith.spend(price(), &"seal")
	filed += 1
	_take_off(index, false)
	return true


## Tear the paper off house `index`. False when it can't be done.
func tear(index: int) -> bool:
	if why_not_tear(index) != "":
		return false
	faith.add_exposure(S.tear_exposure)
	_take_off(index, true)
	return true


func _take_off(index: int, torn: bool) -> void:
	var seal := on[index]
	on.erase(index)
	districts.buildings[index].remove_meta(MARK)
	opened.emit(index, seal, torn)


## Every house but the headquarters gets its seal, block by block and the nearest to its office
## first, as they sign over (Campaigns): each on another floor than the one before it.
func _seal_all() -> void:
	var turn := 0
	var last := -1
	for block in districts.block_count():
		var office := districts.office_of(block)
		var from := districts.buildings[office].global_position
		var houses := Array(districts.block_members(block))
		houses.sort_custom(func(a: int, b: int) -> bool:
			return districts.buildings[a].global_position.distance_squared_to(from) \
					< districts.buildings[b].global_position.distance_squared_to(from))
		var first := S.above_ground if office == districts.headquarters else 0
		for index: int in houses:
			if index == districts.headquarters:
				continue
			var stairs := districts.city.plan.buildings[index].stairs
			var row := turn % stairs.size()
			while row == last or first > 0 and row == 0:
				row = (row + 1) % stairs.size()
			last = row
			first -= 1
			turn += 1
			_put(index, _seal_for(index, row))
	sealed.emit()


## The seal on floor `row` of house `index`, with the largest of the rooms that fit there.
func _seal_for(index: int, row: int) -> FloorSeal:
	var plan := districts.city.plan.buildings[index]
	var best := S.behind_shop if row == 0 and not districts.is_office(index) else S.behind_home
	for id: StringName in [best, S.behind_small]:
		var kind := _kinds.kind(id)
		for sheet in FloorSeal.sheets(plan.columns, plan.stairs[row]):
			if sheet.y >= kind.cells.size():
				return FloorSeal.new(row, kind, Vector2i(sheet.x, row))
	return null


func _put(index: int, seal: FloorSeal) -> void:
	on[index] = seal
	districts.buildings[index].set_meta(MARK, seal.row)


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	var left := {}
	for index in on:
		left[index] = [on[index].kind.id, on[index].origin]
	return {"on": left, "filed": filed}


## Back to a saved city: before Rooms.
func from_save(saved: Dictionary) -> void:
	filed = saved.get("filed", 0)
	for index in on:
		districts.buildings[index].remove_meta(MARK)
	on.clear()
	var left: Dictionary = saved.get("on", {})
	for index: int in left:
		var origin: Vector2i = left[index][1]
		_put(index, FloorSeal.new(origin.y, _kinds.kind(left[index][0]), origin))
	sealed.emit()
	if districts.is_won():   # saved while they were falling
		let_fall(S.falls_after)
