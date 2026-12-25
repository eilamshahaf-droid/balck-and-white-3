class_name Sills
extends Node
## What hangs under the front windows of your houses (Eilam's own idea): flower boxes, air conditioners and
## cameras, one under each window over the ground floor, hung with a sweep of the hand (SillView). Each adds a
## little to its house, ten of a kind at most count.
## Taking one off gives all its money back, and hanging another there costs only the difference. Where they come with the first block no front has any of the
## city's own window things (`CityProps.strip`), so houses come bare; where they come later yours lose those then. One City Hall takes back loses them. A house that
## repeats a plan gets that house's things too, last of all (`follow`). Only where the district has them, from so many blocks on (`StageProfile.sills_from`). SillThings shows them.

## `kind` hangs under `window` (its number in its floor, the floor) of house `index` now, or doesn't any more (null).
signal turned(index: int, window: Vector2i, kind: SillKind)
## Everything on house `index` is new at once.
signal reset(index: int)

const BuildingVisual := preload("res://scripts/building_visual.gd")

@export var districts: Districts
@export var treasury: Treasury
@export var city_props: CityProps
@export var decrees: Decrees
@export var pencil: Pencil

var settings: SillSettings = load("res://data/sills.tres")
## Did the player ever look there.
var is_known := false
## Did they read that no more than ten count.
var knows_most := false
## The builders are hanging it, not the hand.
var is_by_builders := false

var _fronts: Dictionary[int, Array] = {}        # building index -> what front() says
var _houses: Dictionary[int, Dictionary] = {}   # building index -> window -> SillKind
var _to_come: Dictionary[int, Dictionary] = {}  # the same for what the builders will hang
var _rest := 0.0   # seconds until their next one


func _ready() -> void:
	districts.building_lost.connect(_drop)
	decrees.roof_moved.connect(func(building: Node3D, drop: float) -> void: _on_grown(districts.index_of(building), drop))
	pencil.house_drawn.connect(func(index: int, plan: HousePlan) -> void: follow(index, plan.hung))
	pencil.stopped.connect(func(index: int) -> void: _to_come.erase(index))
	set_physics_process(false)
	var from := StageProfile.now().sills_from
	if from == 0:
		return
	await city_props.dressed
	if from == 1:   # else nobody can tell whose they are
		for building in districts.buildings:
			city_props.strip(building)
		return
	districts.block_changed.connect(func(_block: int, _state: Districts.State) -> void: _clear_yours())
	districts.building_changed.connect(func(_index: int, _yours: bool) -> void: _clear_yours())
	districts.house_asked.connect(func(_index: int) -> void: _clear_yours())
	_clear_yours()


## What the city hung on your houses goes once there are places for yours.
func _clear_yours() -> void:
	for building in districts.planned_buildings():
		if is_open(districts.index_of(building)) and not city_props.is_stripped(building):
			city_props.strip(building)


## Can things be hung on house `index`: from so many blocks won on, when there is money for what is only pretty.
func is_open(index: int) -> bool:
	return _is_time() and districts.plans(index) and not districts.is_gift(index)


func _is_time() -> bool:
	var from := StageProfile.now().sills_from
	return from > 0 and districts.won_count() >= from


## The windows on the front of house `index`, floor by floor; the ground floor is an empty row.
func front(index: int) -> Array[Array]:
	if not _fronts.has(index):
		var building := districts.buildings[index]
		var size := BuildingBox.size_of(building)
		var rows: Array[Array] = [[]]
		for f in range(1, BuildingVisual.floors_of(size)):
			rows.append(BuildingVisual.windows(size, building.get_meta(BuildingVisual.SEED, hash(building.position)),
					building.get_meta(&"surface", &"") == &"glass", f))
		_fronts[index] = rows
	return _fronts[index]


## Is there such a window (its number in its floor, the floor), and no paper over it.
func has_place(index: int, window: Vector2i) -> bool:
	var rows := front(index)
	if window.y < 1 or window.y >= rows.size() or window.x < 0 or window.x >= rows[window.y].size():
		return false
	var one: BuildingVisual.Pane = rows[window.y][window.x]
	var building := districts.buildings[index]
	return not city_props.is_covered(building, building.to_global(one.at + Vector3.UP * one.size.y * 0.6))


## Where something hangs under `window`, as its house sees it, facing out along +z.
func place(index: int, window: Vector2i) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), (front(index)[window.y][window.x] as BuildingVisual.Pane).at)


## What hangs there, or null.
func kind_at(index: int, window: Vector2i) -> SillKind:
	return _houses.get(index, {}).get(window)


func windows_of(index: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	out.assign(_houses.get(index, {}).keys())
	return out


func count(index: int, kind: SillKind) -> int:
	return _houses.get(index, {}).values().count(kind)


## What the things of `kind` on house `index` come to, as a share.
func share(index: int, kind: SillKind) -> float:
	return mini(count(index, kind), kind.most) * kind.adds


## The same by its id: &"flowers" for the pull of its homes, &"air" for what its shops earn, &"cameras" for what an
## inspector there takes less.
func share_of(index: int, id: StringName) -> float:
	return share(index, settings.kind(id)) if _houses.has(index) else 0.0


## What `kind` costs under `window`, less what comes back for what hangs there.
func price_of(index: int, window: Vector2i, kind: SillKind) -> float:
	var there := kind_at(index, window)
	return kind.price - (there.price if there else 0.0)


func hang(index: int, window: Vector2i, kind: SillKind) -> bool:
	if not is_open(index) or not has_place(index, window) or kind_at(index, window) == kind:
		return false
	var price := price_of(index, window, kind)
	if price > 0.0 and not treasury.spend_money(price):
		return false
	if price < 0.0:
		treasury.add_money(-price)
	if not _houses.has(index):
		_houses[index] = {}
	_houses[index][window] = kind
	turned.emit(index, window, kind)
	return true


func take_off(index: int, window: Vector2i) -> bool:
	var there := kind_at(index, window)
	if there == null:
		return false
	_houses[index].erase(window)
	treasury.add_money(there.price)
	turned.emit(index, window, null)
	return true


# --- What the builders bring ---

## What hangs on house `from` and would find its window on house `index`.
func fitting(index: int, from: int) -> Dictionary[Vector2i, SillKind]:
	var out: Dictionary[Vector2i, SillKind] = {}
	if is_open(index):
		for window in windows_of(from):
			if has_place(index, window) and kind_at(index, window) == null:
				out[window] = kind_at(from, window)
	return out


static func price_of_all(hung: Dictionary[Vector2i, SillKind]) -> float:
	return hung.values().reduce(func(sum: float, kind: SillKind) -> float: return sum + kind.price, 0.0)


## The builders hang all of `hung` on house `index`, once its rooms stand.
func follow(index: int, hung: Dictionary[Vector2i, SillKind]) -> void:
	if not hung.is_empty():
		_to_come[index] = hung.duplicate()
		set_physics_process(true)


func _physics_process(delta: float) -> void:
	_rest -= delta
	if _rest > 0.0:
		return
	_rest = settings.builders_gap
	if _to_come.is_empty():
		set_physics_process(false)
		return
	for index in _to_come:
		if not pencil.has_builders(index):
			_bring(index)
			return


## The next one for house `index`, floor by floor, with money no room in the line needs.
func _bring(index: int) -> void:
	var windows: Array = _to_come[index].keys()
	windows.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y > b.y or a.y == b.y and a.x < b.x)
	var window: Vector2i = windows[0]
	var kind: SillKind = _to_come[index][window]
	var kept := 0.0 if pencil.line.is_empty() else pencil.price().x
	if kind_at(index, window) == null and has_place(index, window) and is_open(index):
		if not treasury.can_afford(kind.price + kept):
			return
		is_by_builders = true
		hang(index, window, kind)
		is_by_builders = false
	_to_come[index].erase(window)
	if _to_come[index].is_empty():
		_to_come.erase(index)


## A floor more may have other windows: what finds none any more comes back as money.
func _on_grown(index: int, drop: float) -> void:
	_fronts.erase(index)
	if not is_zero_approx(drop) or not _houses.has(index):
		return
	for window in windows_of(index):
		if not has_place(index, window):
			treasury.add_money(_houses[index][window].price)
			_houses[index].erase(window)
	reset.emit(index)


func _drop(index: int) -> void:
	_to_come.erase(index)
	if _houses.erase(index):
		reset.emit(index)


# --- Saving ---

func to_save() -> Dictionary:
	return {"known": is_known, "most": knows_most, "houses": _in_words(_houses), "to_come": _in_words(_to_come)}


func from_save(saved: Dictionary) -> void:
	is_known = saved.get("known", false)
	knows_most = saved.get("most", false)
	_houses = _from_words(saved.get("houses", {}))
	_to_come = _from_words(saved.get("to_come", {}))
	set_physics_process(not _to_come.is_empty())
	for index in _houses:
		reset.emit(index)


static func _in_words(houses: Dictionary[int, Dictionary]) -> Dictionary:
	var out := {}
	for index in houses:
		out[index] = {}
		for window: Vector2i in houses[index]:
			out[index][window] = houses[index][window].id
	return out


func _from_words(houses: Dictionary) -> Dictionary[int, Dictionary]:
	var out: Dictionary[int, Dictionary] = {}
	for index: int in houses:
		out[index] = {}
		for window: Vector2i in houses[index]:
			out[index][window] = settings.kind(houses[index][window])
	return out
