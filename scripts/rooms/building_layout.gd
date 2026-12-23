class_name BuildingLayout
extends RefCounted
## The rooms fitted into one building: a grid of bays (columns) and floors (rows, 0 is
## the ground floor) and the pieces placed on it. A cell with no piece is a plain flat.
## Pure data: Rooms owns one per building of yours, Economy says who lives and works where.

## One room on the grid.
class Piece:
	var kind: RoomKind
	var origin := Vector2i.ZERO
	## Closed for want of upkeep: it gives nothing until the player opens it again.
	var open := true
	## What it was closed for (Economy.MONEY or PAPERWORK).
	var closed_for := &""
	## The money and paperwork it cost, and the seconds it has stood.
	var paid := 0.0
	var paid_paperwork := 0.0
	var age := 0.0
	## A home: how far moving in has come (0 to 1), and who lives there now.
	var moved_in := 0.0
	var living := 0
	## A home whose needs are not met.
	var lacking := false
	## Who works here now, and how many of the level-2 jobs are filled.
	var working := 0
	var skilled := 0
	## A training room: seconds of its course still to go, and the units it keeps.
	var course_left := 0.0
	var units: Array[Resident] = []

	func cells() -> Array[Vector2i]:
		var out: Array[Vector2i] = []
		for c in kind.cells:
			out.append(origin + c)
		return out

	## A home that everybody has moved into: only then does it count for the pull.
	func is_full() -> bool:
		return moved_in >= 1.0


var columns := 0
var rows := 0
## The staircase: its column on every floor. Nothing fits over it.
var stairs := PackedInt32Array()
var pieces: Array[Piece] = []


## The piece covering `cell`, or null.
func piece_at(cell: Vector2i) -> Piece:
	for p in pieces:
		if p.cells().has(cell):
			return p
	return null


## Are all of `kind`'s cells free with its corner at `origin`.
func has_space(kind: RoomKind, origin: Vector2i) -> bool:
	for c in kind.cells:
		if not is_free(origin + c):
			return false
	return true


## Does `kind` with its corner at `origin` stand where it must: on the ground, or off it.
func stands_right(kind: RoomKind, origin: Vector2i) -> bool:
	if kind.ground == RoomKind.Ground.ANY:
		return true
	var grounded := kind.cells.any(func(c: Vector2i) -> bool: return origin.y + c.y == 0)
	return grounded == (kind.ground == RoomKind.Ground.ON)


func fits(kind: RoomKind, origin: Vector2i) -> bool:
	return has_space(kind, origin) and stands_right(kind, origin)


## `cell` is inside the grid, off the stairs and has no room in it.
func is_free(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < columns and cell.y < rows \
			and not is_stairs(cell) and piece_at(cell) == null


func is_stairs(cell: Vector2i) -> bool:
	return cell.y >= 0 and cell.y < stairs.size() and stairs[cell.y] == cell.x


## One floor more: the top staircase goes on up.
func add_floor() -> void:
	rows += 1
	stairs.append(stairs[-1])


func add(kind: RoomKind, origin: Vector2i) -> Piece:
	var p := Piece.new()
	p.kind = kind
	p.origin = origin
	pieces.append(p)
	return p


## An open room of kind `id` stands here.
func has_open(id: StringName) -> bool:
	return pieces.any(func(p: Piece) -> bool: return p.open and p.kind.id == id)


## A room of every kind in `ids` is open here.
func has_all(ids: Array[StringName]) -> bool:
	return ids.all(has_open)


## Cells with no room in them.
func free_cells() -> int:
	var used := 0
	for p in pieces:
		used += p.kind.cells.size()
	return columns * rows - stairs.size() - used


## What a saved city keeps of this building's rooms (Saving); Training keeps its people.
func to_save() -> Dictionary:
	var rooms: Array[Dictionary] = []
	for p in pieces:
		rooms.append({"kind": p.kind.id, "origin": p.origin, "open": p.open, "closed_for": p.closed_for,
				"paid": p.paid, "paid_paperwork": p.paid_paperwork, "age": p.age,
				"moved_in": p.moved_in, "course_left": p.course_left})
	return {"columns": columns, "stairs": stairs, "rooms": rooms}


## Back to a saved building. A kind the game no longer has, or a room that no longer fits,
## is left out: a plain flat takes its place.
func from_save(saved: Dictionary, settings: RoomSettings) -> void:
	columns = saved.columns
	stairs = saved.stairs
	rows = stairs.size()
	pieces.clear()
	for room: Dictionary in saved.rooms:
		var kind := settings.kind(room.kind)
		if kind == null or not has_space(kind, room.origin):
			continue
		var piece := add(kind, room.origin)
		piece.open = room.open
		piece.closed_for = room.closed_for
		piece.paid = room.paid
		piece.paid_paperwork = room.paid_paperwork
		piece.age = room.age
		piece.moved_in = room.moved_in
		piece.course_left = room.course_left
