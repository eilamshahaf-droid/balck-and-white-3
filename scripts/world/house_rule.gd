class_name HouseRule
extends RefCounted
## The wishes that ask for one house nobody has planned yet (WishKind.Rule): how near each of your houses comes to
## it, and the next thing to do in it, in words and with the rooms those are about. A wish that no arrangement of
## rooms in a house could grant (AlikeSolver) counts as never for that house.

const PENDING := 1        # the rooms are right, only people are missing
const CHANGE := 10        # one room to put in, take out or swap
const SEAL := 30          # City Hall's seal to open first
const NEVER := 1 << 20

## What to do next in one house, and which of its rooms that means.
class Todo:
	var words := ""
	var about: Array[BuildingLayout.Piece] = []

	func _init(p_words: String, p_about: Array[BuildingLayout.Piece] = []) -> void:
		words = p_words
		about = p_about


var _rooms: Rooms
var _settings: WishSettings
var _solver := AlikeSolver.new()


func _init(rooms: Rooms, settings: WishSettings) -> void:
	_rooms = rooms
	_settings = settings


## How far building `index` is from what `kind` asks for: 0 when it has it, NEVER when it can't.
func gap(kind: WishKind, index: int) -> int:
	var layout := _rooms.layout_of(index)
	var far := _gap(kind, index, layout)
	return far if far < NEVER or layout.seal == null else mini(_gap(kind, index, _unsealed(layout)) + SEAL, NEVER)


func _gap(kind: WishKind, index: int, layout: BuildingLayout) -> int:
	match kind.rule:
		WishKind.Rule.VIEW: return _view_gap(kind, index, layout)
		WishKind.Rule.QUIET: return _quiet_gap(index, layout)
		WishKind.Rule.SHOPS: return _shops_gap(index, layout)
	return _alike_gap(kind, index, layout)


## Your house that comes nearest to what `kind` asks for, of two the newer one; -1 when none can.
func nearest(kind: WishKind) -> int:
	var best := -1
	var least := NEVER
	for building in _rooms.districts.planned_buildings():
		var index := _rooms.districts.index_of(building)
		if _rooms.districts.is_gift(index):
			continue
		var far := gap(kind, index)
		if far < least or far == least and best >= 0 and _rooms.districts.number_of(index) > _rooms.districts.number_of(best):
			best = index
			least = far
	return best


## The next thing to do in building `index` for `kind`; without words when nothing is missing.
func todo(kind: WishKind, index: int) -> Todo:
	var far := gap(kind, index)
	if far == 0:
		return Todo.new("")
	if far >= NEVER:
		var other := nearest(kind)
		return Todo.new(_settings.todo_nowhere if other < 0 else _settings.todo_elsewhere % _rooms.districts.name_of(other))
	var layout := _rooms.layout_of(index)
	if _gap(kind, index, layout) >= NEVER:
		return Todo.new(_settings.todo_seal)
	match kind.rule:
		WishKind.Rule.VIEW: return _view_todo(kind, layout)
		WishKind.Rule.QUIET:
			var shops := _shops_in(layout)
			return _fill(layout) if shops.is_empty() else Todo.new(_settings.todo_take_out % shops[0].kind.title, [shops[0]])
		WishKind.Rule.SHOPS: return _shops_todo(layout)
	var twins := _twins(_rooms_of(layout))
	if not twins.is_empty():
		return Todo.new(_settings.todo_swap % twins[0].kind.title, twins)
	return _fill(layout) if layout.free_cells() > 0 else Todo.new(_settings.todo_one_more_kind)


## `layout` as it would be with its sealed floor open.
func _unsealed(layout: BuildingLayout) -> BuildingLayout:
	var open := BuildingLayout.new()
	open.columns = layout.columns
	open.rows = layout.rows
	open.stairs = layout.stairs
	open.pieces = layout.pieces
	return open


func _fill(layout: BuildingLayout) -> Todo:
	var free := layout.free_cells()
	return Todo.new(_settings.todo_fill_one if free == 1 else _settings.todo_fill % free)


# --- A flat with a view ---

func _view_gap(kind: WishKind, index: int, layout: BuildingLayout) -> int:
	var flat := _rooms.settings.kind(kind.room)
	var least := NEVER
	for piece in layout.pieces:
		if piece.kind == flat and _is_on_top(layout, piece):
			if piece.living > 0:
				return 0
			least = PENDING
	if least == PENDING or not _can_have(index, flat):
		return least
	var tall: int = flat.cells.map(func(cell: Vector2i) -> int: return cell.y).max() + 1
	for x in layout.columns:
		var origin := Vector2i(x, layout.rows - tall)
		if _could_make_way(index, layout, flat, origin):
			least = mini(least, CHANGE * (1 + layout.touched(flat, origin).size()))
	return least


func _view_todo(kind: WishKind, layout: BuildingLayout) -> Todo:
	var flats: Array[BuildingLayout.Piece] = layout.pieces.filter(func(p: BuildingLayout.Piece) -> bool: return p.kind.id == kind.room)
	var up: Array[BuildingLayout.Piece] = flats.filter(func(p: BuildingLayout.Piece) -> bool: return _is_on_top(layout, p))
	if not up.is_empty():
		return Todo.new(_settings.todo_move_in, up)
	return Todo.new(_settings.todo_add % _rooms.settings.kind(kind.room).title) if flats.is_empty() \
			else Todo.new(_settings.todo_move_up, flats)


func _is_on_top(layout: BuildingLayout, piece: BuildingLayout.Piece) -> bool:
	return piece.cells().any(func(cell: Vector2i) -> bool: return cell.y == layout.rows - 1)


# --- Somewhere quiet ---

func _quiet_gap(index: int, layout: BuildingLayout) -> int:
	var shops := _shops_in(layout)
	if shops.any(func(p: BuildingLayout.Piece) -> bool: return _rooms.why_not_leave(index, p) != ""):
		return NEVER
	return CHANGE * (shops.size() + ceili(layout.free_cells() / 2.0))


# --- Two shops, not the same ---

func _shops_gap(index: int, layout: BuildingLayout) -> int:
	var kinds := _kinds_of(_shops_in(layout))
	if kinds.size() >= 2:
		return 0 if _short_shops(layout).is_empty() else PENDING
	var least := NEVER
	for shop in _rooms.settings.kinds:
		if shop.sort != RoomKind.Sort.SHOP or kinds.has(shop) or not _can_have(index, shop):
			continue
		for x in layout.columns:
			var origin := Vector2i(x, 0)
			if _could_make_way(index, layout, shop, origin):
				var leaving := layout.touched(shop, origin)
				if kinds.is_empty() or _shops_in(layout).any(func(p: BuildingLayout.Piece) -> bool: return not leaving.has(p)):
					least = mini(least, CHANGE * (2 - kinds.size() + leaving.size()))
	return least


func _shops_todo(layout: BuildingLayout) -> Todo:
	var shops := _shops_in(layout)
	if _kinds_of(shops).size() < 2:
		return Todo.new(_settings.todo_two_shops) if shops.is_empty() else Todo.new(_settings.todo_shop) if shops.size() == 1 \
				else Todo.new(_settings.todo_swap % shops[0].kind.title, shops)
	var short := _short_shops(layout)[0]
	if not short.runs():
		return Todo.new(_settings.todo_open % short.kind.title, [short])
	var people := short.kind.seats() - short.working
	return Todo.new((_settings.todo_one_worker % short.kind.title) if people == 1
			else _settings.todo_workers % [short.kind.title, people], [short])


## The shops that keep two different ones from being open; none when two are.
func _short_shops(layout: BuildingLayout) -> Array[BuildingLayout.Piece]:
	var shops := _shops_in(layout)
	var short: Array[BuildingLayout.Piece] = shops.filter(func(p: BuildingLayout.Piece) -> bool:
		return not p.runs() or p.working < p.kind.seats())
	var is_open := _kinds_of(shops.filter(func(p: BuildingLayout.Piece) -> bool: return not short.has(p))).size() >= 2
	if is_open:
		short.clear()
	return short


# --- No two rooms alike ---

func _alike_gap(kind: WishKind, index: int, layout: BuildingLayout) -> int:
	var pieces := _rooms_of(layout)
	var kinds := _kinds_of(pieces).size()
	var steps := pieces.size() - kinds + maxi(ceili(layout.free_cells() / 2.0), kind.count - kinds)
	return CHANGE * steps if steps == 0 or _can_differ(kind, index, layout) else NEVER


## Is there any way to fill building `index` with rooms of as many kinds.
func _can_differ(kind: WishKind, index: int, layout: BuildingLayout) -> bool:
	var stay: Array[BuildingLayout.Piece] = layout.pieces.filter(func(p: BuildingLayout.Piece) -> bool: return p.tenant)
	var kinds: Array[RoomKind] = _rooms.settings.kinds.filter(func(k: RoomKind) -> bool:
		return _can_have(index, k) and not stay.any(func(p: BuildingLayout.Piece) -> bool: return p.kind == k))
	return _solver.can_fill(layout, kinds, stay, kind.count)


## The rooms of the first kind there is more than one of.
func _twins(pieces: Array[BuildingLayout.Piece]) -> Array[BuildingLayout.Piece]:
	for piece in pieces:
		var alike: Array[BuildingLayout.Piece] = pieces.filter(func(p: BuildingLayout.Piece) -> bool: return p.kind == piece.kind)
		if alike.size() > 1:
			return alike
	return []


# --- Its rooms ---

## Those over the ground.
func _rooms_of(layout: BuildingLayout) -> Array[BuildingLayout.Piece]:
	return layout.pieces.filter(func(p: BuildingLayout.Piece) -> bool: return not BuildingLayout.is_below(p.kind, p.origin))


func _shops_in(layout: BuildingLayout) -> Array[BuildingLayout.Piece]:
	return layout.pieces.filter(func(p: BuildingLayout.Piece) -> bool: return p.kind.sort == RoomKind.Sort.SHOP)


func _kinds_of(pieces: Array[BuildingLayout.Piece]) -> Array[RoomKind]:
	var out: Array[RoomKind] = []
	for piece in pieces:
		if not out.has(piece.kind):
			out.append(piece.kind)
	return out


func _can_have(index: int, kind: RoomKind) -> bool:
	return _rooms.offers(index, kind) and not _rooms.is_locked(kind)


## Could `kind` stand at `origin` once the rooms there are gone, and would they go; what is only pencilled in doesn't count.
func _could_make_way(index: int, layout: BuildingLayout, kind: RoomKind, origin: Vector2i) -> bool:
	return kind.cells_at(origin).all(layout.is_place) and layout.stands_right(kind, origin) \
			and layout.touched(kind, origin).all(func(p: BuildingLayout.Piece) -> bool: return _rooms.why_not_leave(index, p) == "")
