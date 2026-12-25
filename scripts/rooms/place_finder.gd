class_name PlaceFinder
extends RefCounted
## Where the room in the hand could go in the house on show, and where it goes from where the hand is.

var settings: DollhouseSettings
var rooms: Rooms
var economy: Economy
## Where the corner of the room in the hand would go with a click now, and the rooms it would
## take the place of.
var aim := Vector2i.ZERO
var leaving: Array[BuildingLayout.Piece] = []
## The places it could cover, and those it could take from other rooms (used as sets).
var open: Dictionary[Vector2i, bool] = {}
var swaps: Dictionary[Vector2i, bool] = {}
## The hand, in places from the house's bottom left corner.
var spot := Vector2.ZERO

var _on: DollhouseView
var _origins: Array[Vector2i] = []   # where its corner could go


func _init(on: DollhouseView) -> void:
	_on = on


## Look again for the places the room in the hand could go.
func find() -> void:
	open.clear()
	swaps.clear()
	_origins.clear()
	leaving = []
	if _on.ghost == null:
		return
	var layout := rooms.layout_of(_on.index)
	for y: int in layout.storeys():
		for x in layout.columns:
			if layout.fits(_on.ghost, Vector2i(x, y)):
				_origins.append(Vector2i(x, y))
				for c in _on.ghost.cells:
					open[Vector2i(x, y) + c] = true
	for origin in rooms.swaps(_on.index, _on.ghost):
		for c in _on.ghost.cells:
			swaps[origin + c] = true
	if _on.hover.x >= 0:
		take_aim()


## The pull of the house with `kind` in it; where it only goes in another's place, without that one, in the best of those places.
func points_with(kind: RoomKind) -> float:
	if not _origins.is_empty():
		return economy.plan(_on.index, kind).points
	var best := -INF
	for origin in rooms.swaps(_on.index, kind):
		best = maxf(best, economy.plan(_on.index, kind, rooms.layout_of(_on.index).touched(kind, origin)).points)
	return best if best > -INF else economy.plan(_on.index).points


## Where the room in the hand goes from here. It is held by its lowest place, which may not
## be in its corner; where it doesn't fit like that it goes to the nearest place it does fit
## that covers the hand, or else one place beside it. Well inside a room that stands here it
## would take that room's place instead, and that of as few others as can be.
func take_aim() -> void:
	leaving = []
	if _on.ghost == null:
		return
	var layout := rooms.layout_of(_on.index)
	aim = _on.hover - _on.ghost.cells[0]
	if _on.hover.y < 0 and _on.ghost.cellar:
		aim.y = mini(aim.y, -RoomPictures.box_of(_on.ghost).y)   # not through the street
	if _origins.has(aim) or _on.hover.y < 0 and not _on.ghost.cellar:   # that says why
		return
	var held := aim
	var on_room := layout.piece_at(_on.hover) != null
	var reach := settings.swap_edge if on_room else 1.0
	var least := INF
	for origin in _origins:
		if BuildingLayout.is_below(_on.ghost, origin) != (_on.hover.y < 0):
			continue
		var aside := INF
		for c in _on.ghost.cells:
			var corner := Vector2(origin + c)
			var off := (spot - spot.clamp(corner, corner + Vector2.ONE)).abs()
			aside = minf(aside, off.x + off.y)
		var far := aside * 100.0 + (origin - held).length()
		if aside <= reach and far < least:
			least = far
			aim = origin
	if least < INF or not on_room:
		return
	for origin in rooms.swaps(_on.index, _on.ghost):
		var there := layout.touched(_on.ghost, origin)
		var far := there.size() * 10.0 + (origin - held).length()
		if _on.ghost.cells.has(_on.hover - origin) and far < least:   # only the room under the hand itself
			least = far
			aim = origin
			leaving = there
	if leaving.is_empty():   # what stands here stays: say so
		leaving = layout.touched(_on.ghost, aim)
