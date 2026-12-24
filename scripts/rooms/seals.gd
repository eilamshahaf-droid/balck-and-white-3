class_name Seals
extends Node
## The floors City Hall sealed before you came, in a district that has them
## (StageProfile.sealed): one in every ordinary house and in every office but the headquarters,
## another one from house to house. Nothing can be built on a sealed floor and the house gets no
## new one above it (Decrees); the stairs go through. In a house you plan it can be opened once and for
## good, with papers that cost more each time, or by tearing the paper off, which everybody
## sees. The room behind it is yours then (Rooms).

## The seal of house `index` is off; with `torn` the hand did it, else it cost papers.
signal opened(index: int, seal: FloorSeal, torn: bool)
## All seals there are were put on.
signal sealed

const S: SealSettings = preload("res://data/seals.tres")
## A house that has one carries this (Decrees).
const MARK := &"sealed"

@export var districts: Districts
@export var faith: Faith

## The seals that are still on (building index).
var on: Dictionary[int, FloorSeal] = {}
## How many were opened with papers so far.
var filed := 0

var _kinds: RoomSettings = load("res://data/rooms.tres")


func _ready() -> void:
	if StageProfile.now().sealed:
		districts.layout_ready.connect(_seal_all)


## The seal on house `index`, or null.
func of(index: int) -> FloorSeal:
	return on.get(index)


## Paperwork the next one costs.
func price() -> float:
	return S.paper_first + S.paper_more * filed


## Why house `index` can't be opened with papers now; "" when it can.
func why_not_open(index: int) -> String:
	if not on.has(index) or not districts.plans(index):
		return "not your building"
	return "" if faith.belief_pool >= price() else "%d paperwork short" % ceili(price() - faith.belief_pool)


## Why the paper can't be torn off house `index` now; "" when it can.
func why_not_tear(index: int) -> String:
	if not on.has(index) or not districts.plans(index):
		return "not your building"
	return "they are watching" if faith.exposure >= S.tear_gate else ""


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
	districts.buildings[index].set_meta(MARK, true)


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
