class_name Wishes
extends Node
## What the neighbours of a closed block want before all of them sign. Once a few blocks are won
## every block still closed writes one wish on its petition, all at the same moment. Half of its
## houses sign as before; the others only when the wish is true, and a wish that was true for a
## moment is true for good. One block always wants a word with its office, which is the Fixer's;
## the others get what isn't there yet and can be had, the dearest for the smallest block. Pull
## asks who holds back (`holds_back`); a block that is won, either way, has no wish any more.

## Every closed block has written what it wants.
signal written
## What `block` wanted is there.
signal granted(block: int)

class Wish:
	var kind: WishKind
	var before := 0        # full houses when it was written
	var left := 1          # rooms or houses still missing
	var is_true := false


@export var districts: Districts
@export var rooms: Rooms
@export var breaches: Breaches
@export var plots: Plots

var settings: WishSettings = load("res://data/wishes.tres")

## block -> what it wants.
var all: Dictionary[int, Wish] = {}
var has_written := false

var _timer := 0.0


func _ready() -> void:
	districts.block_changed.connect(func(block: int, state: Districts.State) -> void:
		if state != Districts.State.CLOSED:
			all.erase(block))
	breaches.finished.connect(_on_finished)


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = settings.tick
	# Not on the signal: the block won last must have brought its room first (Rooms).
	if not has_written and districts.settled_count() >= settings.from_blocks:
		_write()
	for block in all:
		_count(all[block])
		if not all[block].is_true and _has_come_true(all[block]):
			_grant(block)


# --- What they want ---

## What `block` wants, or null.
func of(block: int) -> Wish:
	return all.get(block)


## The words for what `block` wants, as many as are still missing.
func says(block: int) -> WishKind:
	var kind := all[block].kind
	return kind.last if kind.last and all[block].left == 1 else kind


## So many houses of `block` sign without waiting for anything.
func anyway(block: int) -> int:
	return ceili(districts.block_members(block).size() * settings.anyway_share)


## Those who sign anyway have signed, and the others of `block` wait for their wish.
func holds_back(block: int) -> bool:
	return all.has(block) and not all[block].is_true and districts.joined_in(block) >= anyway(block)


## Its wish is true and only those who waited for it are left: they sign fast.
func is_glad(block: int) -> bool:
	return all.has(block) and all[block].is_true and districts.joined_in(block) >= anyway(block)


func _has_come_true(wish: Wish) -> bool:
	match wish.kind.sort:
		WishKind.Sort.ROOMS, WishKind.Sort.FULL_HOUSE: return wish.left <= 0
		WishKind.Sort.LAWN: return plots.all.any(func(plot: Plots.Plot) -> bool: return plot.kind != null)
	return false   # the Fixer says so


func _count(wish: Wish) -> void:
	match wish.kind.sort:
		WishKind.Sort.ROOMS: wish.left = missing(wish.kind)
		WishKind.Sort.FULL_HOUSE: wish.left = maxi(wish.before + wish.kind.count - _full_houses(), 0)


func _grant(block: int) -> void:
	all[block].is_true = true
	granted.emit(block)


func _on_finished(building: Node3D) -> void:
	var wish := of(districts.block_of(districts.index_of(building)))
	if wish and not wish.is_true and wish.kind.sort == WishKind.Sort.WORD:
		_grant(districts.block_of(districts.index_of(building)))


# --- Giving them out ---

func _write() -> void:
	has_written = true
	var blocks := range(districts.block_count()).filter(func(block: int) -> bool:
		return districts.state_of(block) == Districts.State.CLOSED and not districts.was_won(block))
	blocks.sort_custom(func(a: int, b: int) -> bool:
		return districts.block_members(a).size() < districts.block_members(b).size())
	for block: int in blocks:
		if not districts.has_plot(block) and breaches.bar_of(districts.buildings[districts.office_of(block)]) == 0.0:
			_give(block, _word())
			break
	var kinds := settings.kinds.filter(_can_be_given)
	kinds.sort_custom(func(a: WishKind, b: WishKind) -> bool: return price_of(a) > price_of(b))
	for block: int in blocks:
		if not all.has(block) and not kinds.is_empty():
			_give(block, kinds.pop_front())
	if not all.is_empty():
		written.emit()


func _give(block: int, kind: WishKind) -> void:
	var wish := Wish.new()
	wish.kind = kind
	wish.before = _full_houses()
	_count(wish)
	all[block] = wish


func _word() -> WishKind:
	return settings.kinds.filter(func(k: WishKind) -> bool: return k.sort == WishKind.Sort.WORD)[0]


## Is `kind` something the player hasn't got and could have.
func _can_be_given(kind: WishKind) -> bool:
	match kind.sort:
		WishKind.Sort.ROOMS:
			return not rooms.is_locked(rooms.settings.kind(kind.room)) and _open_rooms(kind.room) < kind.count
		WishKind.Sort.LAWN:
			return range(plots.all.size()).any(plots.is_open) \
					and plots.all.all(func(plot: Plots.Plot) -> bool: return plot.kind == null)
	return kind.sort == WishKind.Sort.FULL_HOUSE


# --- What it takes ---

## Rooms of kind `id` that are open in your houses.
func _open_rooms(id: StringName) -> int:
	var n := 0
	for index in rooms.layouts():
		if districts.plans(index):
			n += rooms.layout_of(index).pieces.filter(
					func(p: BuildingLayout.Piece) -> bool: return p.open and p.kind.id == id).size()
	return n


func _full_houses() -> int:
	return districts.planned_buildings().filter(func(b: Node3D) -> bool:
		return rooms.layout_of(districts.index_of(b)).free_cells() == 0).size()


## How many rooms of `kind` are still missing.
func missing(kind: WishKind) -> int:
	return maxi(kind.count - _open_rooms(kind.room), 0)


## Your house with the fewest empty places, but some, or -1.
func nearly_full() -> int:
	var houses := _unfilled()
	return houses[0] if not houses.is_empty() else -1


## Your houses with empty places, those with the fewest first.
func _unfilled() -> Array[int]:
	var free: Dictionary[int, int] = {}
	for building in districts.planned_buildings():
		var index := districts.index_of(building)
		var cells := rooms.layout_of(index).free_cells()
		if cells > 0:
			free[index] = cells
	var houses := free.keys()
	houses.sort_custom(func(a: int, b: int) -> bool: return free[a] < free[b])
	return houses


## About how much money `kind` takes from here.
func price_of(kind: WishKind) -> float:
	match kind.sort:
		WishKind.Sort.ROOMS:
			return missing(kind) * rooms.money_of(rooms.settings.kind(kind.room))
		WishKind.Sort.FULL_HOUSE:
			var houses := _unfilled().slice(0, kind.count)
			return houses.reduce(func(sum: int, i: int) -> int: return sum + rooms.layout_of(i).free_cells(), 0) \
					* settings.place_worth if houses.size() == kind.count else INF
		WishKind.Sort.LAWN:
			return plots.settings.prices[0]
	return 0.0


## Does a block still wait for something on a lawn.
func wants_lawn() -> bool:
	return all.keys().any(func(block: int) -> bool:
		return all[block].kind.sort == WishKind.Sort.LAWN and not all[block].is_true \
				and districts.state_of(block) == Districts.State.CLOSED)


## The plot where something for the lawn can go, or -1.
func open_lawn() -> int:
	for k in plots.all.size():
		if plots.is_open(k):
			return k
	return -1


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	var saved := {}
	for block in all:
		saved[block] = {"kind": all[block].kind.id, "before": all[block].before, "true": all[block].is_true}
	return {"written": has_written, "wishes": saved}


## Back to a saved city: after Districts. One filed before there were any writes them now.
func from_save(saved: Dictionary) -> void:
	has_written = saved.get("written", false)
	all.clear()
	var wishes: Dictionary = saved.get("wishes", {})
	for block: int in wishes:
		var was: Dictionary = wishes[block]
		if settings.kind(was.kind) == null:
			continue
		_give(block, settings.kind(was.kind))
		all[block].before = was.before
		_count(all[block])
		all[block].is_true = was["true"]
