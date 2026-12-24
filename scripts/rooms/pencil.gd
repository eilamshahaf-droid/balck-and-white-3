class_name Pencil
extends Node
## Rooms put down before there is money for them: they stand in the building as a drawing
## (BuildingLayout.drawings) and take their places, and are built by themselves, first to last,
## as soon as the first can be paid. One line for all your buildings. The player takes a
## drawing away for nothing, or moves it to the front. The rooms of a whole house that repeats
## another's plan (HousePlan) wait in the same line, but its builders never spend the last money.

## The line, or what it waits for, changed.
signal changed
## `drawing` of building `index` was paid for and is `piece` now.
signal built(index: int, piece: BuildingLayout.Piece, drawing: BuildingLayout.Piece)

## A room in the line and the building it is drawn in.
class Plan:
	var index: int
	var drawing: BuildingLayout.Piece
	var by_builders := false   # one room of a whole house

	func _init(i: int, d: BuildingLayout.Piece, whole := false) -> void:
		index = i
		drawing = d
		by_builders = whole


@export var rooms: Rooms
@export var districts: Districts
@export var economy: Economy
@export var treasury: Treasury
@export var faith: Faith

## Who waits, the next to be built first.
var line: Array[Plan] = []
## The player knows how: they have put a room down in pencil before.
var has_drawn := false

var _houses: Dictionary[int, int] = {}   # building the builders are at -> how many rooms it will have
var _rest := 0.0   # seconds until the next can be built


func _ready() -> void:
	districts.building_lost.connect(_on_building_lost)


func _physics_process(delta: float) -> void:
	_rest -= delta
	if _rest > 0.0 or line.is_empty():
		return
	if treasury.can_afford(price().x) and faith.belief_pool >= price().y:
		_rest = rooms.settings.pencil_gap
		_build(line[0])


## Why `kind` can't be pencilled in at `origin` of building `index`; "" when it can.
func why_not(index: int, kind: RoomKind, origin: Vector2i) -> String:
	var why := rooms.why_not_stand(index, kind, origin)
	return why_not_wait() if why == "" else why


## Why nothing more can wait in the line; "" when it can.
func why_not_wait() -> String:
	var most := rooms.settings.pencil_most
	return rooms.settings.pencil_full % most if line.filter(func(p: Plan) -> bool:
		return not p.by_builders).size() >= most else ""


## Pencil `kind` in at the end of the line; null when it can't be done.
func draw(index: int, kind: RoomKind, origin: Vector2i) -> BuildingLayout.Piece:
	if why_not(index, kind, origin) != "":
		return null
	var drawing := rooms.layout_of(index).draw_in(kind, origin)
	line.append(Plan.new(index, drawing))
	has_drawn = true
	_tell(index)
	return drawing


## The builders come to building `index`: all of `plan` waits at the end of the line.
func draw_house(index: int, plan: HousePlan) -> bool:
	var layout := rooms.layout_of(index)
	if plan == null or not layout.is_untouched() or not layout.drawings.is_empty():
		return false
	for room in plan.to_build():
		if rooms.why_not_stand(index, room.kind, room.origin) == "":
			line.append(Plan.new(index, layout.draw_in(room.kind, room.origin), true))
			_houses[index] = _houses.get(index, 0) + 1
	_tell(index)
	return _houses.has(index)


## Are there builders at building `index`, or on their way.
func has_builders(index: int) -> bool:
	return _houses.has(index)


## How many rooms the builders have put up in building `index`, and how many it will have.
func built_in(index: int) -> Vector2i:
	var left := line.filter(func(p: Plan) -> bool: return p.index == index and p.by_builders).size()
	return Vector2i(_houses[index] - left, _houses[index]) if has_builders(index) else Vector2i.ZERO


## The builders leave building `index` as it is.
func stop_builders(index: int) -> void:
	for plan: Plan in line.filter(func(p: Plan) -> bool: return p.index == index and p.by_builders):
		_drop(plan)
	_tell(index)


## Is the first in line a room of building `index` there is no money or paperwork for.
func is_short_for(index: int) -> bool:
	return not line.is_empty() and line[0].index == index and wait().share < 1.0


## Take `drawing` away: it cost nothing.
func rub_out(drawing: BuildingLayout.Piece) -> void:
	var place := place_of(drawing)
	if place < 0:
		return
	var plan := line[place]
	if plan.by_builders:
		_houses[plan.index] -= 1
	_drop(plan)
	_tell(plan.index)


## `drawing` is built next. False when it was already.
func put_first(drawing: BuildingLayout.Piece) -> bool:
	var place := place_of(drawing)
	if place <= 0:
		return false
	line.push_front(line.pop_at(place))
	_tell(line[0].index)
	return true


## Where in the line `drawing` is, from 0; -1 when it isn't.
func place_of(drawing: BuildingLayout.Piece) -> int:
	for k in line.size():
		if line[k].drawing == drawing:
			return k
	return -1


## The money and paperwork there must be for the first in line: its price, and what the builders
## leave you.
func price() -> Vector2:
	var kind := line[0].drawing.kind
	var cost := Vector2(rooms.money_of(kind), rooms.paperwork_of(kind))
	return cost + rooms.settings.builders_leave if line[0].by_builders else cost


## What the first in line still waits for.
func wait() -> Rooms.Wait:
	return rooms.wait_of(price().x, price().y, economy.money_rate, economy.paperwork_rate)


## "1st" for 0, and so on.
static func ordinal(place: int) -> String:
	var n := place + 1
	if n % 100 in [11, 12, 13]:
		return "%dth" % n
	return str(n) + ["th", "st", "nd", "rd"][n % 10 if n % 10 < 4 else 0]


func _build(plan: Plan) -> void:
	var drawing := plan.drawing
	_drop(plan)
	if rooms.place(plan.index, drawing.kind, drawing.origin):
		built.emit(plan.index, rooms.layout_of(plan.index).piece_at(drawing.cells()[0]), drawing)
	_tell(plan.index)


func _drop(plan: Plan) -> void:
	line.erase(plan)
	rooms.layout_of(plan.index).drawings.erase(plan.drawing)
	if plan.by_builders and not line.any(func(p: Plan) -> bool: return p.index == plan.index and p.by_builders):
		_houses.erase(plan.index)


func _tell(index: int) -> void:
	rooms.changed.emit(index)
	changed.emit()


func _on_building_lost(index: int) -> void:
	for k in range(line.size() - 1, -1, -1):
		if line[k].index == index:
			_drop(line[k])
	changed.emit()


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	var out: Array[Dictionary] = []
	for plan in line:
		out.append({"building": plan.index, "kind": plan.drawing.kind.id, "origin": plan.drawing.origin,
				"of": _houses[plan.index] if plan.by_builders else 0})   # of so many rooms in the house
	return {"line": out, "drawn": has_drawn}


## Back to a saved city, after Rooms.
func from_save(saved: Dictionary) -> void:
	has_drawn = saved.get("drawn", false)
	while not line.is_empty():
		_drop(line[-1])
	for room: Dictionary in saved.get("line", []):
		var kind := rooms.settings.kind(room.kind)
		if kind and rooms.why_not_stand(room.building, kind, room.origin) == "":
			var of: int = room.get("of", 0)
			line.append(Plan.new(room.building, rooms.layout_of(room.building).draw_in(kind, room.origin), of > 0))
			if of > 0:
				_houses[room.building] = of
	changed.emit()
