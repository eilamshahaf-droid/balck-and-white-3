class_name AlikeSolver
extends RefCounted
## Can every place of a house be filled with rooms no two of which are alike? In a large house there may be no way
## at all, and nobody should be sent there (HouseRule). What was found out about one shape of house is kept.

var _known: Dictionary[String, bool] = {}
var _ways: Array[Array] = []   # place -> what could lie with its first place there, as [kind's bit, places' bits]
var _least := 0


## Is there a way to fill `layout` with rooms of `kinds`, each at most once, and `least` rooms or more. Those that
## `stay` have their places.
func can_fill(layout: BuildingLayout, kinds: Array[RoomKind], stay: Array[BuildingLayout.Piece], least: int) -> bool:
	var key := "%s %s %d %s %s" % [layout.columns, layout.stairs, layout.seal.row if layout.seal else -1,
			kinds.map(func(k: RoomKind) -> StringName: return k.id),
			stay.map(func(p: BuildingLayout.Piece) -> String: return "%s%s" % [p.kind.id, p.origin])]
	if not _known.has(key):
		_known[key] = _find(layout, kinds, stay, least)
	return _known[key]


func _find(layout: BuildingLayout, kinds: Array[RoomKind], stay: Array[BuildingLayout.Piece], least: int) -> bool:
	_least = least
	var free := 0
	for y in layout.rows:
		for x in layout.columns:
			if layout.is_place(Vector2i(x, y)):
				free |= _bit(layout, Vector2i(x, y))
	for piece in stay:
		free &= ~_bits(layout, piece.cells())
	_ways.clear()
	for place in layout.columns * layout.rows:
		_ways.append([])
	for k in kinds.size():
		for y in layout.rows:
			for x in layout.columns:
				var cells := kinds[k].cells_at(Vector2i(x, y))
				if cells.all(layout.is_place) and layout.stands_right(kinds[k], Vector2i(x, y)):
					var bits := _bits(layout, cells)
					if bits & free == bits:
						_ways[_first(bits)].append([1 << k, bits])
	return _fill(free, 0, stay.size())


## Fill the first free place in every way there is, and the rest after it.
func _fill(free: int, used: int, count: int) -> bool:
	if free == 0:
		return count >= _least
	for way: Array in _ways[_first(free)]:
		if used & way[0] == 0 and free & way[1] == way[1] and _fill(free & ~way[1], used | way[0], count + 1):
			return true
	return false


func _first(bits: int) -> int:
	var place := 0
	while bits & (1 << place) == 0:
		place += 1
	return place


func _bit(layout: BuildingLayout, cell: Vector2i) -> int:
	return 1 << (cell.y * layout.columns + cell.x)


func _bits(layout: BuildingLayout, cells: Array[Vector2i]) -> int:
	var out := 0
	for cell in cells:
		out |= _bit(layout, cell)
	return out
