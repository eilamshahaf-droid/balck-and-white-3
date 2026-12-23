class_name Pencil
extends Node
## Rooms put down before there is money for them: they stand in the building as a drawing
## (BuildingLayout.drawings) and take their places, and are built by themselves, first to last,
## as soon as the first can be paid. One line for all your buildings. The player takes a
## drawing away for nothing, or moves it to the front.

## The line, or what it waits for, changed.
signal changed
## `drawing` of building `index` was paid for and is `piece` now.
signal built(index: int, piece: BuildingLayout.Piece, drawing: BuildingLayout.Piece)

## A room in the line and the building it is drawn in.
class Plan:
	var index: int
	var drawing: BuildingLayout.Piece

	func _init(i: int, d: BuildingLayout.Piece) -> void:
		index = i
		drawing = d


@export var rooms: Rooms
@export var districts: Districts
@export var economy: Economy

## Who waits, the next to be built first.
var line: Array[Plan] = []

var _rest := 0.0   # seconds until the next can be built


func _ready() -> void:
	districts.building_lost.connect(_on_building_lost)


func _physics_process(delta: float) -> void:
	_rest -= delta
	if _rest > 0.0 or line.is_empty():
		return
	if not rooms.is_too_dear(line[0].drawing.kind):
		_rest = rooms.settings.pencil_gap
		_build(line[0])


## Why `kind` can't be pencilled in at `origin` of building `index`; "" when it can.
func why_not(index: int, kind: RoomKind, origin: Vector2i) -> String:
	var why := rooms.why_not_stand(index, kind, origin)
	return why_not_wait() if why == "" else why


## Why nothing more can wait in the line; "" when it can.
func why_not_wait() -> String:
	var most := rooms.settings.pencil_most
	return rooms.settings.pencil_full % most if line.size() >= most else ""


## Pencil `kind` in at the end of the line; null when it can't be done.
func draw(index: int, kind: RoomKind, origin: Vector2i) -> BuildingLayout.Piece:
	if why_not(index, kind, origin) != "":
		return null
	var drawing := rooms.layout_of(index).draw_in(kind, origin)
	line.append(Plan.new(index, drawing))
	_tell(index)
	return drawing


## Take `drawing` away: it cost nothing.
func rub_out(drawing: BuildingLayout.Piece) -> void:
	var place := place_of(drawing)
	if place < 0:
		return
	var index := line[place].index
	_drop(line[place])
	_tell(index)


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


## What the first in line still waits for.
func wait() -> Rooms.Wait:
	return rooms.wait_for(line[0].drawing.kind, economy.money_rate, economy.paperwork_rate)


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


func _tell(index: int) -> void:
	rooms.changed.emit(index)
	changed.emit()


func _on_building_lost(index: int) -> void:
	for k in range(line.size() - 1, -1, -1):
		if line[k].index == index:
			_drop(line[k])
	changed.emit()


## What a saved city keeps of this (Saving).
func to_save() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for plan in line:
		out.append({"building": plan.index, "kind": plan.drawing.kind.id, "origin": plan.drawing.origin})
	return out


## Back to a saved city, after Rooms.
func from_save(saved: Array) -> void:
	while not line.is_empty():
		_drop(line[-1])
	for room: Dictionary in saved:
		var kind := rooms.settings.kind(room.kind)
		if kind and why_not(room.building, kind, room.origin) == "":
			line.append(Plan.new(room.building, rooms.layout_of(room.building).draw_in(kind, room.origin)))
	changed.emit()
