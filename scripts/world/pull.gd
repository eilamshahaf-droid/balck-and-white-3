class_name Pull
extends Node
## Winning a block over without taking it: every full home adds points, and all of them
## are aimed at one closed block the player chose, next to yours or to a free one. Its
## buildings come over one at a time, the nearest to your headquarters first and the office
## last, each asking for more points than the one before; for paperwork the god fills in the
## form for the next one, and it comes at once (`fill_form`). Nobody dares while an inspector
## is looking around at a building of yours. When all have come the block is free. The Fixer
## may be at work on the same block meanwhile: whichever way is done first wins it.

## The block the homes pull at changed (-1: none).
signal target_changed(block: int)

const S: PullSettings = preload("res://data/pull.tres")
const UI: UiSettings = preload("res://data/ui.tres")

@export var districts: Districts
@export var economy: Economy
@export var inspectors: Inspectors
@export var faith: Faith

## The closed block the homes pull at, or -1.
var target := -1

var _order: Array[int] = []   # the target's buildings, the next one to join first
var _done: Dictionary[int, float] = {}   # building -> how far it has come over, 0..1
var _form := false   # the next one's form is being filled in
var _timer := 0.0


func _ready() -> void:
	districts.block_changed.connect(_on_block_changed)


func _physics_process(delta: float) -> void:
	if _form:
		_go_on(delta / S.form_seconds)
		return
	_timer -= delta
	if _timer > 0.0 or target < 0:
		return
	_timer = S.tick
	if not is_pulling() or inspectors.is_watching():
		return
	_go_on(S.tick / join_seconds())


## The next building comes over by `share` more; when that is all of it, it joins.
func _go_on(share: float) -> void:
	var index := next_building()
	_done[index] = minf(progress_of(index) + share, 1.0)
	if _done[index] < 1.0:
		return
	_done.erase(index)
	_form = false
	districts.join(index)


## Why the form for the next building can't be filled in now; "" when it can.
func why_not_form() -> String:
	return "needs %d paperwork" % roundi(S.form_paperwork) if lacks_paper() else _why_not_sign()


## Only the paperwork is missing for it.
func lacks_paper() -> bool:
	return _why_not_sign() == "" and faith.belief_pool < S.form_paperwork


func _why_not_sign() -> String:
	if not is_pulling():
		return "not enough pull yet"
	if inspectors.is_watching():
		return "an inspector is watching"
	if _form:
		return "signing already"
	return ""


## Fill in the form for the next building: it joins as soon as it is written.
func fill_form() -> bool:
	if not S.form_on or why_not_form() != "" or not faith.spend(S.form_paperwork, &"form"):
		return false
	_form = true
	return true


## The glove is writing.
func is_signing() -> bool:
	return _form


## Why `block` can't be won over now; "" when it can.
func why_not(block: int) -> String:
	match districts.state_of(block):
		Districts.State.FREE: return "free already"
		Districts.State.OPEN, Districts.State.TAKEN: return "already yours"
		Districts.State.LEFT: return "nobody runs it any more"
	if districts.is_partly_yours(block):
		return "only its office is missing: send the Fixer"
	if not districts.borders_open(block):
		return "too far: win a block beside it first"
	return ""


## Aim the homes at `block`; the same again stops.
func aim(block: int) -> bool:
	if _form:
		_go_on(1.0)   # it is paid for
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


## How much of the target has come over, 0..1.
func won_share() -> float:
	if target < 0:
		return 0.0
	var next := next_building()
	return (districts.joined_in(target) + (progress_of(next) if next >= 0 else 0.0)) / _order.size()


## What the pull there is would bring in the end, 0..1.
func reached_share() -> float:
	return clampf(economy.points / whole_price(), 0.0, 1.0) if target >= 0 else 0.0


## The pull against what the next building of `block` asks, in words: "20 of 40", and with
## enough of it "120, next 40" and a tick.
func words(block: int) -> String:
	var there := [roundi(economy.points), roundi(needed_for(block))]
	return (UI.pull_short if economy.points < needed_for(block) else UI.pull_enough_next) % there


## Are there points enough for the target's next building.
func is_pulling() -> bool:
	return target >= 0 and economy.points >= needed_for(target)


## How far building `index` has come over, 0..1.
func progress_of(index: int) -> float:
	return _done.get(index, 0.0)


## Seconds a building of the target takes now.
func join_seconds() -> float:
	var share := economy.points / whole_price()
	var seconds := lerpf(S.seconds, S.fastest_seconds, clampf(share - 1.0, 0.0, 1.0))
	return seconds / S.enough_speed if share >= 1.0 else seconds


func _set_target(block: int) -> void:
	target = block
	_order.clear()
	if block >= 0:
		_order = order_of(block)
	target_changed.emit(target)


func _on_block_changed(block: int, _state: Districts.State) -> void:
	for i in districts.block_members(block):
		_done.erase(i)
	if block == target:
		_form = false
		_set_target(-1)


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"target": target, "done": _done, "form": _form}


## Back to a saved city: after Districts, whose blocks would call the pull off.
func from_save(saved: Dictionary) -> void:
	_set_target(saved.target)
	_done.assign(saved.done)
	_form = saved.get("form", false)
