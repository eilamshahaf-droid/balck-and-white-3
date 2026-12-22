class_name RoomEditor
extends CanvasLayer
## The room editor: the front of one building of yours as a grid of bays and floors, and
## a palette of rooms to fit into it. Pick a room, click a free place (rooms are never
## turned: each way round is its own kind in the palette). Opened from the building wheel
## ("Rooms"); the game goes on behind it unless the player paused it. Placeholder look:
## coloured blocks until the rooms have models.

const Sfx := preload("res://scripts/sfx.gd")
const PALETTE_WIDTH := 440.0
const ROW := 52.0
const MIN_ROW := 36.0
const MINI := 11.0
const MARGIN := 28.0
const TITLE_SIZE := 26
const TEXT_SIZE := 16
const SMALL_SIZE := 13
const REMOVE := -2
const NOTHING := -1
const POINTER: Array[Vector2] = [Vector2(0, 0), Vector2(0, 24), Vector2(6, 18), Vector2(11, 28),
		Vector2(15, 26), Vector2(10, 16), Vector2(18, 16)]

@export var rooms: Rooms
@export var menus: BuildingMenus
@export var districts: Districts
@export var followers: Followers
@export var treasury: Treasury
@export var faith: Faith

var _board := Control.new()
var _index := -1
var _picked := NOTHING   # index into the kinds, REMOVE, or NOTHING
var _hover := Vector2i(-1, -1)
var _pointer := Vector2.ZERO
var _shown: Array[RoomKind] = []   # the kinds on offer for this building, in palette order
var _font: Font = ThemeDB.fallback_font

@onready var _s: RoomSettings = rooms.settings


func _ready() -> void:
	layer = 4
	visible = false
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_STOP
	_board.draw.connect(_draw_board)
	_board.gui_input.connect(_on_gui_input)
	add_child(_board)
	menus.rooms_requested.connect(open)
	rooms.changed.connect(func(_i: int) -> void: _board.queue_redraw())
	followers.changed.connect(_board.queue_redraw)
	treasury.money_changed.connect(func(_money: float) -> void: _board.queue_redraw())
	districts.building_changed.connect(_on_building_changed)


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func open(building: Node3D) -> void:
	_index = districts.index_of(building)
	_shown.clear()
	for kind in _s.kinds:
		if rooms.offers(_index, kind):
			_shown.append(kind)
	_picked = NOTHING
	visible = true
	Sfx.ui(get_tree(), &"open")
	_pointer = _board.get_local_mouse_position()
	_board.queue_redraw()


func close() -> void:
	if visible:
		Sfx.ui(get_tree(), &"close")
	visible = false
	_index = -1



func is_open() -> bool:
	return visible


func _on_building_changed(index: int, yours: bool) -> void:
	if index == _index and not yours:
		close()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = _cell_at(event.position)
		_pointer = event.position
		_board.queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_click(event.position)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_picked = NOTHING
		_board.queue_redraw()


func _click(at: Vector2) -> void:
	if _close_rect().has_point(at):
		close()
		return
	for k in _shown.size():
		if _palette_rect(k).has_point(at):
			_picked = k
			Sfx.ui(get_tree(), &"click")
			return
	if _palette_rect(_shown.size()).has_point(at):
		_picked = REMOVE
		Sfx.ui(get_tree(), &"click")
		return
	var cell := _cell_at(at)
	if cell.x < 0:
		return
	if _picked == REMOVE:
		Sfx.ui(get_tree(), &"room_removed" if rooms.remove(_index, cell) else &"error")
	elif _picked >= 0 and not rooms.place(_index, _shown[_picked], cell):
		Sfx.ui(get_tree(), &"error")


# --- Layout ---

func _cell_size() -> float:
	var layout := rooms.layout_of(_index)
	var room := _board.size - Vector2(PALETTE_WIDTH + MARGIN * 3.0, 230.0)
	return minf(_s.cell_pixels, minf(room.x / layout.columns, room.y / layout.rows))


## The top-left corner of the grid on the screen.
func _grid_origin() -> Vector2:
	var layout := rooms.layout_of(_index)
	var cell := _cell_size()
	var free := _board.size.x - PALETTE_WIDTH - MARGIN * 2.0
	return Vector2((free - layout.columns * cell) / 2.0 + MARGIN,
			110.0 + (_board.size.y - 230.0 - layout.rows * cell) / 2.0)


func _cell_rect(cell: Vector2i) -> Rect2:
	var layout := rooms.layout_of(_index)
	var size := _cell_size()
	# Row 0 is the ground floor, at the bottom.
	return Rect2(_grid_origin() + Vector2(cell.x, layout.rows - 1 - cell.y) * size, Vector2(size, size))


func _cell_at(at: Vector2) -> Vector2i:
	if _index < 0:
		return Vector2i(-1, -1)
	var layout := rooms.layout_of(_index)
	var local := (at - _grid_origin()) / _cell_size()
	if local.x < 0.0 or local.y < 0.0 or local.x >= layout.columns or local.y >= layout.rows:
		return Vector2i(-1, -1)
	return Vector2i(floori(local.x), layout.rows - 1 - floori(local.y))


func _palette_rect(row: int) -> Rect2:
	var height := _row_height()
	return Rect2(_board.size.x - PALETTE_WIDTH - MARGIN, 108.0 + row * height, PALETTE_WIDTH,
			height - 4.0)


## A palette row: ROW high, smaller when the kinds on offer (and "Take a room out") would
## run off the screen.
func _row_height() -> float:
	return clampf((_board.size.y - 108.0 - MARGIN) / (_shown.size() + 1), MIN_ROW, ROW)


func _close_rect() -> Rect2:
	return Rect2(_board.size.x - 150.0 - MARGIN, 30.0, 150.0, 44.0)


# --- Drawing ---

func _draw_board() -> void:
	if _index < 0 or not districts.is_yours(_index):
		return
	var layout := rooms.layout_of(_index)
	_board.draw_rect(Rect2(Vector2.ZERO, _board.size), _s.backdrop_color)
	var title := "The Office" if rooms.is_office(_index) else "Building"
	_text(Vector2(MARGIN, 52.0), "%s: rooms  (%d bays, %d floors)" % [title, layout.columns, layout.rows],
			TITLE_SIZE, Color.WHITE)
	_text(Vector2(MARGIN, 80.0),
			"Pick a room and click a free place; the right button puts it down. An empty place is a plain flat; nothing goes over the stairs. Esc closes.",
			SMALL_SIZE, Color(1, 1, 1, 0.7))
	for y in layout.rows:
		for x in layout.columns:
			var rect := _cell_rect(Vector2i(x, y)).grow(-1.5)
			if layout.is_stairs(Vector2i(x, y)):
				_draw_stairs(rect, y)
			else:
				_board.draw_rect(rect, _s.flat_color)
	for piece in layout.pieces:
		var cells := piece.cells()
		var color := piece.kind.color if piece.open else piece.kind.color.darkened(1.0 - _s.closed_shade)
		for cell in cells:
			# No gap between its own cells: a room reads as one shape.
			_board.draw_rect(_cell_rect(cell), color)
		for cell in cells:
			_outline(cell, cells)
		_text(_cell_rect(piece.origin + piece.kind.cells[0]).position + Vector2(5.0, 17.0),
				piece.kind.title if piece.open else piece.kind.title + " (closed)", SMALL_SIZE,
				_s.grid_color if piece.open else Color.WHITE)
	_draw_ghost()
	_draw_palette()
	_draw_totals()
	_text(Vector2(_board.size.x - PALETTE_WIDTH - MARGIN, 92.0), "You have $%d and %d paperwork" % [
			floori(treasury.money), floori(faith.belief_pool)], TEXT_SIZE, Color(1.0, 0.85, 0.4))
	var button := _close_rect()
	_board.draw_rect(button, Color(1, 1, 1, 0.14))
	_text(button.position + Vector2(48.0, 29.0), "Close", TEXT_SIZE, Color.WHITE)
	_draw_pointer()


## One floor of the staircase: a flight going up, turning back on the next floor.
func _draw_stairs(rect: Rect2, level: int) -> void:
	_board.draw_rect(rect, _s.stairs_color)
	var steps := 5
	var rising_right := level % 2 == 0
	for k in steps:
		var x0 := rect.position.x + rect.size.x * k / steps
		var x1 := rect.position.x + rect.size.x * (k + 1) / steps
		var height := float(k + 1) / steps if rising_right else float(steps - k) / steps
		var y := rect.end.y - rect.size.y * height
		_board.draw_line(Vector2(x0, y), Vector2(x1, y), _s.stairs_line_color, 2.0)


## A dark line on every side of `cell` where its room ends, so two rooms of one kind
## side by side read as two.
func _outline(cell: Vector2i, cells: Array[Vector2i]) -> void:
	var r := _cell_rect(cell)
	var corners := [r.position, r.position + Vector2(r.size.x, 0.0), r.end, r.position + Vector2(0.0, r.size.y)]
	# Up on the grid is up on the screen: the side toward +y is the top edge.
	var sides := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
	for k in 4:
		if not cells.has(cell + sides[k]):
			_board.draw_line(corners[k], corners[(k + 1) % 4], _s.outline_color, _s.outline_width)


func _draw_ghost() -> void:
	if _hover.x < 0 or _picked == NOTHING:
		return
	if _picked == REMOVE:
		var piece := rooms.layout_of(_index).piece_at(_hover)
		if piece:
			for cell in piece.cells():
				_board.draw_rect(_cell_rect(cell).grow(-1.5), _s.bad_color)
			var stuck := rooms.why_not_remove(_index, _hover)
			if stuck != "":
				_text(_grid_origin() + Vector2(0.0, -12.0), stuck, TEXT_SIZE, _s.bad_color.lightened(0.3))
		return
	var kind := _shown[_picked]
	var why := rooms.why_not(_index, kind, _hover)
	var layout := rooms.layout_of(_index)
	for c in kind.cells:
		var cell := _hover + c
		if cell.x >= 0 and cell.y >= 0 and cell.x < layout.columns and cell.y < layout.rows \
				and not layout.is_stairs(cell):
			_board.draw_rect(_cell_rect(cell).grow(-1.5), _s.ok_color if why == "" else _s.bad_color)
	if why != "":
		_text(_grid_origin() + Vector2(0.0, -12.0), why, TEXT_SIZE, _s.bad_color.lightened(0.3))


func _draw_palette() -> void:
	for k in _shown.size():
		var kind := _shown[k]
		var rect := _palette_rect(k)
		_board.draw_rect(rect, Color(1, 1, 1, 0.22 if k == _picked else 0.08))
		var block := minf(MINI, (rect.size.y - 6.0) / 3.0)
		for c in kind.cells:
			var at := rect.position \
					+ Vector2(8.0 + c.x * block, rect.size.y - 3.0 - (c.y + 1) * block)
			_board.draw_rect(Rect2(at, Vector2(block - 1.0, block - 1.0)), kind.color)
		var money := rooms.money_of(_index, kind)
		var paperwork := rooms.paperwork_of(_index, kind)
		var price := "$%d" % roundi(money)
		if paperwork > 0.0:
			price += " + %d paperwork" % roundi(paperwork)
		_text(rect.position + Vector2(64.0, rect.size.y * 0.42), "%s   %s" % [kind.title, price],
				TEXT_SIZE, Color.WHITE)
		_text(rect.position + Vector2(64.0, rect.size.y * 0.82), kind.note, SMALL_SIZE,
				Color(1, 1, 1, 0.65))
	var remove := _palette_rect(_shown.size())
	_board.draw_rect(remove, Color(1, 0.4, 0.4, 0.3 if _picked == REMOVE else 0.12))
	_text(remove.position + Vector2(64.0, remove.size.y * 0.42), "Take a room out", TEXT_SIZE,
			Color.WHITE)
	_text(remove.position + Vector2(64.0, remove.size.y * 0.82), _refund_line(), SMALL_SIZE,
			Color(1, 1, 1, 0.65))


## What taking a room out pays back: the one under the hand, or the rule of this building.
func _refund_line() -> String:
	var piece := rooms.layout_of(_index).piece_at(_hover)
	if piece and _picked == REMOVE:
		return "gives back $%d and %d paperwork" % [roundi(rooms.money_back(_index, piece)),
				roundi(rooms.paperwork_back(_index, piece))]
	var part := "%d%% of its money back" % roundi(_s.refund_share * 100.0)
	return "its full price back (with upkeep: %s)" % part if _index == rooms.districts.headquarters \
			else part


func _draw_totals() -> void:
	var t := rooms.totals_of(_index)
	var line := "Room for %d followers (%d live here)" % [followers.room_of(_index), followers.count_of(_index)]
	if t.sellers > 0:
		line += "     Sellers %d of %d" % [followers.sellers_in(_index), t.sellers]
		if followers.sellers_possible(_index) < t.sellers:
			line += " (homes here for only %d: people work where they live)" % followers.sellers_possible(_index)
	if t.upkeep > 0.0:
		line += "     Upkeep $%d a minute" % roundi(t.upkeep)
	if t.clerks > 0:
		line += "     Clerks %d of %d" % [followers.clerks_in(_index), t.clerks]
		if followers.clerks_in(_index) < t.clerks:
			line += " (homes here for only %d: people work where they live)" % followers.clerks_in(_index)
	if t.impression > 0.0:
		line += "     Impression nearby +%d" % roundi(t.impression)
	if t.security > 0:
		line += "     Security %d" % t.security
	_text(Vector2(MARGIN, _board.size.y - 78.0), line, TEXT_SIZE, Color.WHITE)
	_text(Vector2(MARGIN, _board.size.y - 50.0),
			"The Committee: paperwork up to %d, money up to $%d, %d Reps at a time, %d desks" % [
			roundi(followers.paperwork_cap()), roundi(followers.money_cap()), followers.rep_cap(),
			followers.clerk_slots()], SMALL_SIZE, Color(1, 1, 1, 0.75))


## The game hides the system pointer (the hand stands in for it, and here the hand is
## behind this screen), so the editor draws its own, last, over everything.
func _draw_pointer() -> void:
	var arrow := PackedVector2Array()
	for p: Vector2 in POINTER:
		arrow.append(_pointer + p)
	_board.draw_colored_polygon(arrow, Color.WHITE)
	arrow.append(arrow[0])
	_board.draw_polyline(arrow, Color.BLACK, 2.0)


func _text(at: Vector2, line: String, size: int, color: Color) -> void:
	_board.draw_string(_font, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)
