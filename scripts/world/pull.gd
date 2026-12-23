class_name Pull
extends Node
## Winning a block over without taking it: every full home adds points, and all of them
## are aimed at one closed block the player chose, next to yours or to a free one. Its
## buildings come over one at a time, the nearest to your headquarters first and the office
## last, each asking for more points than the one before. Nobody dares while an inspector is
## looking around at a building of yours. When all have come the block is free.

## The block the homes pull at changed (-1: none).
signal target_changed(block: int)

const S: PullSettings = preload("res://data/pull.tres")

@export var districts: Districts
@export var economy: Economy
@export var inspectors: Inspectors
@export var breaches: Breaches

## The closed block the homes pull at, or -1.
var target := -1

var _order: Array[int] = []   # the target's buildings, the next one to join first
var _done: Dictionary[int, float] = {}   # building -> how far it has come over, 0..1
var _timer := 0.0


func _ready() -> void:
	districts.block_changed.connect(_on_block_changed)
	breaches.changed.connect(_on_fixer_moved)


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or target < 0:
		return
	_timer = S.tick
	if not is_pulling() or inspectors.is_watching():
		return
	var index := next_building()
	_done[index] = minf(progress_of(index) + S.tick / join_seconds(), 1.0)
	if _done[index] < 1.0:
		return
	_done.erase(index)
	districts.join(index)


## Why `block` can't be won over now; "" when it can.
func why_not(block: int) -> String:
	match districts.state_of(block):
		Districts.State.FREE: return "free already"
		Districts.State.OPEN, Districts.State.TAKEN: return "already yours"
	if not districts.borders_open(block):
		return "too far: win a block next to it first"
	var office := districts.office_of(block)
	if breaches.has_fixer(districts.buildings[office]):
		return "the Fixer is at work here"
	if districts.is_key_open(office):
		return "its office is open: take it"
	return ""


## Aim the homes at `block`; the same again stops.
func aim(block: int) -> bool:
	if target == block:
		_set_target(-1)
		return true
	if why_not(block) != "":
		return false
	_set_target(block)
	return true


## The building of the target that comes over next, or -1.
func next_building() -> int:
	if target < 0:
		return -1
	for i in _order:
		if not districts.is_joined(i):
			return i
	return -1


## The buildings of `block` in the order they come over.
func order_of(block: int) -> Array[int]:
	var from := districts.start_building().global_position
	var office := districts.office_of(block)
	var far := func(i: int) -> float:
		return INF if i == office else districts.buildings[i].global_position.distance_squared_to(from)
	var out: Array[int] = []
	out.assign(districts.block_members(block))
	out.sort_custom(func(a: int, b: int) -> bool: return far.call(a) < far.call(b))
	return out


## Points one building more asks in any block now.
func price() -> float:
	return S.price + S.price_step * districts.freed_count()


## Points the last building of the target asks: what the whole block takes.
func whole_price() -> float:
	return price() * _order.size()


## The nearest price in the target the pull hasn't reached, 0 when it is enough for all.
func next_price() -> float:
	var next := price() * maxi(floori(economy.points / price()) + 1, districts.joined_in(target) + 1)
	return next if next <= whole_price() else 0.0


## Points the next building of `block` asks.
func needed_for(block: int) -> float:
	return price() * (districts.joined_in(block) + 1)


## Are there points enough for the target's next building.
func is_pulling() -> bool:
	return target >= 0 and economy.points >= needed_for(target)


## How far building `index` has come over, 0..1.
func progress_of(index: int) -> float:
	return _done.get(index, 0.0)


## Seconds a building of the target takes at the pull there is now.
func join_seconds() -> float:
	var whole := whole_price()
	return lerpf(S.seconds, S.fastest_seconds, clampf(economy.points / whole - 1.0, 0.0, 1.0))


func _set_target(block: int) -> void:
	target = block
	_order.clear()
	if block >= 0:
		_order = order_of(block)
	target_changed.emit(target)


func _on_block_changed(block: int, _state: Districts.State) -> void:
	if block == target:
		_set_target(-1)


## The Fixer went to work on the block the homes pull at: the player chose the other way.
func _on_fixer_moved(building: Node3D) -> void:
	if target >= 0 and breaches.has_fixer(building) \
			and districts.block_of(districts.index_of(building)) == target:
		_set_target(-1)


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"target": target, "done": _done}


## Back to a saved city: after Districts and Breaches, which would call the pull off.
func from_save(saved: Dictionary) -> void:
	_set_target(saved.target)
	_done.assign(saved.done)
