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
	## Seconds that City Hall's red tape still holds on it (Tapes), and what it doesn't bring meanwhile.
	var taped := 0.0
	var shut_off := 0.0
	## Somebody who lived here before you came, and stays.
	var tenant := false
	var greeted := false   # a tenant who asked you in, and said so
	## It stood behind City Hall's seal (Seals): nobody paid for it.
	var found := false
	## It came along in its house from the district before (Carried): it costs nothing here.
	var came := false

	func cells() -> Array[Vector2i]:
		return kind.cells_at(origin)

	## Does it work at all: open, and no tape on it.
	func runs() -> bool:
		return open and taped <= 0.0

	## A home that everybody has moved into: only then does it count for the pull.
	func is_full() -> bool:
		return moved_in >= 1.0


var columns := 0
var rows := 0
## Rows under the ground floor (-1 the upper one), without stairs, for the kinds that go there.
var cellar := 0
## The staircase: its column on every floor. Nothing fits over it.
var stairs := PackedInt32Array()
var pieces: Array[Piece] = []
## Rooms that are only pencilled in (Pencil): they take their places and do nothing yet.
var drawings: Array[Piece] = []
## Rooms of the last headquarters, in thinner pencil (Pencil.remember): they take no place, and go when one is taken.
var remembered: Array[Piece] = []
## Seconds the player has had this house open.
var looked_at := 0.0
## City Hall's seal on one floor, where nothing can be built, or null.
var seal: FloorSeal


## The piece covering `cell`, or null.
func piece_at(cell: Vector2i) -> Piece:
	for p in pieces:
		if p.cells().has(cell):
			return p
	return null


## The pencilled room covering `cell`, or null.
func drawing_at(cell: Vector2i) -> Piece:
	for p in drawings:
		if p.cells().has(cell):
			return p
	return null


## The room of the last headquarters drawn over `cell`, or null.
func remembered_at(cell: Vector2i) -> Piece:
	for p in remembered:
		if p.cells().has(cell):
			return p
	return null


## Has the player built nothing here yet.
func is_untouched() -> bool:
	return yours() == 0


## How many rooms the player put into it.
func yours() -> int:
	return pieces.reduce(func(sum: int, p: Piece) -> int: return sum + int(not (p.tenant or p.found)), 0)


## The rooms `kind` would lie on with its corner at `origin`.
func touched(kind: RoomKind, origin: Vector2i) -> Array[Piece]:
	var out: Array[Piece] = []
	for c in kind.cells:
		var piece := piece_at(origin + c)
		if piece and not out.has(piece):
			out.append(piece)
	return out


## Would `kind` go at `origin` if every room there were gone. A pencilled one stays.
func could_stand(kind: RoomKind, origin: Vector2i) -> bool:
	return kind.cells.all(func(c: Vector2i) -> bool: return is_place(origin + c) and drawing_at(origin + c) == null) \
			and stands_right(kind, origin)


## Would `kind` go somewhere here if what is only pencilled in were rubbed out.
func fits_but_for_pencil(kind: RoomKind) -> bool:
	for y: int in storeys():
		for x in columns:
			var origin := Vector2i(x, y)
			if stands_right(kind, origin) and kind.cells.all(func(c: Vector2i) -> bool:
					return is_place(origin + c) and piece_at(origin + c) == null):
				return true
	return false


## Are all of `kind`'s cells free with its corner at `origin`.
func has_space(kind: RoomKind, origin: Vector2i) -> bool:
	for c in kind.cells:
		if not is_free(origin + c):
			return false
	return true


## Is any of `kind` under the ground with its corner at `origin`.
static func is_below(kind: RoomKind, origin: Vector2i) -> bool:
	if origin.y >= 0:
		return false
	return kind.cells.any(func(c: Vector2i) -> bool: return origin.y + c.y < 0)


## The rows there are, from the lowest up.
func storeys() -> Array:
	return range(-cellar, rows)


## Does `kind` with its corner at `origin` stand where it must: on the ground, off it, or all of it in the cellar.
func stands_right(kind: RoomKind, origin: Vector2i) -> bool:
	if is_below(kind, origin):
		return kind.cellar and kind.cells.all(func(c: Vector2i) -> bool: return origin.y + c.y < 0)
	if kind.ground == RoomKind.Ground.ANY:
		return true
	var grounded := kind.cells.any(func(c: Vector2i) -> bool: return origin.y + c.y == 0)
	return grounded == (kind.ground == RoomKind.Ground.ON)


func fits(kind: RoomKind, origin: Vector2i) -> bool:
	return has_space(kind, origin) and stands_right(kind, origin)


## `cell` is inside the grid, off the stairs and has no room in it, nor one in pencil.
func is_free(cell: Vector2i) -> bool:
	return is_place(cell) and piece_at(cell) == null and drawing_at(cell) == null


## Is any place over the ground empty.
func has_free() -> bool:
	for y in rows:
		for x in columns:
			if is_free(Vector2i(x, y)):
				return true
	return false


## `cell` is inside the grid, off the stairs and not behind a seal.
func is_place(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= -cellar and cell.x < columns and cell.y < rows and not is_stairs(cell) \
			and not is_sealed(cell.y)


func is_sealed(row: int) -> bool:
	return seal != null and seal.row == row


func is_stairs(cell: Vector2i) -> bool:
	return cell.y >= 0 and cell.y < stairs.size() and stairs[cell.y] == cell.x


## One floor more: the top staircase goes on up.
func add_floor() -> void:
	rows += 1
	stairs.append(stairs[-1])


func add(kind: RoomKind, origin: Vector2i) -> Piece:
	var p := _piece(kind, origin)
	pieces.append(p)
	return p


## Pencil `kind` in with its corner at `origin`.
func draw_in(kind: RoomKind, origin: Vector2i) -> Piece:
	var p := _piece(kind, origin)
	drawings.append(p)
	return p


## `kind` stood with its corner at `origin` in the last headquarters.
func recall(kind: RoomKind, origin: Vector2i) -> Piece:
	var p := _piece(kind, origin)
	remembered.append(p)
	return p


func _piece(kind: RoomKind, origin: Vector2i) -> Piece:
	var p := Piece.new()
	p.kind = kind
	p.origin = origin
	return p


## An open room of kind `id` stands here.
func has_open(id: StringName) -> bool:
	for p in pieces:   # asked so often that a lambda is too dear
		if p.open and p.kind.id == id:
			return true
	return false


## A room of every kind in `ids` is open here.
func has_all(ids: Array[StringName]) -> bool:
	return ids.all(has_open)


## The share of its places over the ground with a room in them, or the drawing of one.
func filled() -> float:
	var used := 0
	var places := 0
	for y in rows:
		for x in columns:
			var cell := Vector2i(x, y)
			if is_place(cell):
				places += 1
				used += int(not is_free(cell))
	return used / maxf(places, 1.0)


## Cells over the ground with no room in them, but for a sealed floor: who lives there doesn't count.
func free_cells() -> int:
	var used := 0
	for p in pieces:
		used += 0 if is_below(p.kind, p.origin) else p.kind.cells.size()
	return columns * rows - stairs.size() - used - (columns - 1 if seal else 0)


## What a saved city keeps of this building's rooms (Saving); Training keeps its people.
func to_save() -> Dictionary:
	var rooms: Array[Dictionary] = []
	for p in pieces:
		rooms.append({"kind": p.kind.id, "origin": p.origin, "open": p.open, "closed_for": p.closed_for,
				"paid": p.paid, "paid_paperwork": p.paid_paperwork, "age": p.age,
				"moved_in": p.moved_in, "course_left": p.course_left, "tenant": p.tenant, "greeted": p.greeted, "found": p.found, "came": p.came, "taped": p.taped, "shut_off": p.shut_off})
	return {"columns": columns, "stairs": stairs, "rooms": rooms, "looked_at": looked_at}


## Back to a saved building. A kind the game no longer has, or a room that no longer fits,
## is left out: a plain flat takes its place.
func from_save(saved: Dictionary, settings: RoomSettings) -> void:
	columns = saved.columns
	stairs = saved.stairs
	rows = stairs.size()
	looked_at = saved.get("looked_at", 0.0)
	pieces.clear()
	drawings.clear()   # Pencil draws its own again
	remembered.clear()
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
		piece.tenant = room.get("tenant", false)
		piece.greeted = room.get("greeted", false)
		piece.found = room.get("found", false)
		piece.came = room.get("came", false)
		piece.taped = room.get("taped", 0.0)
		piece.shut_off = room.get("shut_off", 0.0)
