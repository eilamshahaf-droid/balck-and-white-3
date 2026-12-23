class_name DollhouseView
extends Control
## The house in the room editor: one building of yours with its front off, a room in
## every opening (RoomPictures), the staircase climbing through it and its people as
## clothes pegs. A place with no room of its own is a plain flat, never a hole. A picked room
## hangs over it as tracing paper. Draws and says what is where; RoomEditor does the rest.

const U: UiSettings = preload("res://data/ui.tres")
const TEXT := 16

var settings: DollhouseSettings
var rooms: Rooms
var economy: Economy
var pictures: RoomPictures

## The building on show, or -1.
var index := -1
## The place under the hand, or (-1, -1).
var hover := Vector2i(-1, -1)
## The room in the hand, if any.
var ghost: RoomKind
## The hand is taking rooms out.
var taking_out := false

var _open := {}   # places the room in the hand could cover (used as a set)
var _note_box := StyleBoxFlat.new()

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_box.bg_color = U.yellow
	_note_box.shadow_color = settings.shadow
	_note_box.shadow_size = 3
	_note_box.shadow_offset = Vector2(2, 3)
	pictures.taken.connect(func(_id: StringName) -> void: queue_redraw())
	resized.connect(queue_redraw)


## Look again for the places the room in the hand could go.
func find_open() -> void:
	_open.clear()
	queue_redraw()
	if ghost == null:
		return
	var layout := rooms.layout_of(index)
	for y in layout.rows:
		for x in layout.columns:
			if layout.fits(ghost, Vector2i(x, y)):
				for c in ghost.cells:
					_open[Vector2i(x, y) + c] = true


## The place at screen point `at`, or (-1, -1).
func cell_at(at: Vector2) -> Vector2i:
	if index < 0:
		return Vector2i(-1, -1)
	var layout := rooms.layout_of(index)
	var house := _house()
	if not house.has_point(at):
		return Vector2i(-1, -1)
	var local := (at - house.position) / _bay()
	return Vector2i(mini(int(local.x), layout.columns - 1),
			layout.rows - 1 - mini(int(local.y), layout.rows - 1))


## Where the corner of the room in the hand is with the hand at `cell`: it is held by its
## lowest place, which may not be in its corner.
func origin_at(cell: Vector2i) -> Vector2i:
	return cell - ghost.cells[0]


## One place on the screen: as wide for its height as in the city.
func _bay() -> Vector2:
	var layout := rooms.layout_of(index)
	var shape := rooms.settings.bay_width / rooms.settings.floor_height
	var free := size - Vector2(settings.gutter, 0.0) - Vector2.ONE * settings.frame_width * 2.0
	var wide := minf(settings.bay_most, minf(free.x / layout.columns, free.y / layout.rows * shape))
	return Vector2(wide, wide / shape).floor()


## The openings of the house, standing in the middle of the view.
func _house() -> Rect2:
	var layout := rooms.layout_of(index)
	var bay := _bay()
	var area := bay * Vector2(layout.columns, layout.rows)
	return Rect2(((size - area) / 2.0).floor(), area)


func _rect(cell: Vector2i) -> Rect2:
	var bay := _bay()
	return Rect2(_house().position
			+ Vector2(cell.x, rooms.layout_of(index).rows - 1 - cell.y) * bay, bay)


func _draw() -> void:
	if index < 0 or not rooms.districts.is_yours(index):
		return
	var layout := rooms.layout_of(index)
	_draw_shell(layout)
	for y in layout.rows:
		for x in layout.columns:
			var cell := Vector2i(x, y)
			if layout.is_stairs(cell):
				_draw_stairs(_rect(cell), y)
			elif layout.piece_at(cell) == null:
				_draw_plain(cell)
			_outline(cell, [cell])
	for piece in layout.pieces:
		_draw_room(piece)
	if ghost:
		_dim_closed(layout)
	_draw_people(layout)
	for piece in layout.pieces:
		_draw_label(piece)
	if ghost:
		_draw_ghost(layout)
	elif hover.x >= 0:
		_draw_hover(layout)


# --- The house ---

func _draw_shell(layout: BuildingLayout) -> void:
	var house := _house()
	var card := house.grow(settings.slab_width / 2.0)
	var frame := card.grow(settings.frame_width)
	draw_rect(Rect2(frame.position + settings.shadow_offset, frame.size), settings.shadow)
	draw_rect(frame, settings.frame_dark)
	draw_rect(frame.grow(-2.0), settings.frame_light)
	draw_rect(card, settings.slab)
	var top := Rect2(frame.position - Vector2(settings.roof_eaves, settings.roof_height),
			Vector2(frame.size.x + settings.roof_eaves * 2.0, settings.roof_height))
	draw_rect(Rect2(top.position + settings.shadow_offset * 0.5, top.size), settings.shadow)
	draw_rect(top, settings.roof)
	draw_line(top.position, top.position + Vector2(top.size.x, 0.0), settings.roof.lightened(0.18), 2.0)
	for y in layout.rows:
		var at := Vector2(frame.position.x - settings.number_radius - 8.0,
				_rect(Vector2i(0, y)).get_center().y)
		draw_circle(at, settings.number_radius, U.ink)
		draw_circle(at, settings.number_radius - 1.5, settings.slab)
		_text_centred(_head, at, str(y + 1), U.ink)


func _draw_plain(cell: Vector2i) -> void:
	var r := _rect(cell)
	var picture := pictures.plain()
	draw_rect(r, settings.slab)
	var faint := Color(1.0, 1.0, 1.0, settings.plain_alpha)
	if picture == null:
		draw_rect(r, settings.plain_wall * faint)
		return
	# Every other one the other way round, so a row of them isn't a stamp.
	if (cell.x + cell.y) % 2 == 0:
		draw_texture_rect(picture, r, false, faint)
	else:
		draw_set_transform(Vector2(r.end.x, r.position.y), 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect(picture, Rect2(Vector2.ZERO, r.size), false, faint)
		draw_set_transform(Vector2.ZERO)


## One flight of the staircase, seen from the side: solid steps up to the next floor, the
## flight above going back the other way.
func _draw_stairs(r: Rect2, level: int) -> void:
	draw_rect(r, settings.stairs_wall)
	var steps := settings.stairs_steps
	var tread := r.size / steps
	var line := PackedVector2Array([Vector2(r.position.x, r.end.y)])
	for k in steps:
		var y := r.end.y - tread.y * (k + 1)
		line.append(Vector2(r.position.x + tread.x * k, y))
		line.append(Vector2(r.position.x + tread.x * (k + 1), y))
	var rail := PackedVector2Array([Vector2(r.position.x, r.end.y - tread.y * 3.0),
			Vector2(r.end.x - tread.x * 2.0, r.position.y + 2.0)])
	if level % 2 == 1:
		_mirror(line, r)
		_mirror(rail, r)
	var wood := line.duplicate()
	wood.append(Vector2(line[-1].x, r.end.y))
	draw_colored_polygon(wood, settings.stairs_wood)
	draw_polyline(line, settings.stairs_line, 1.5, true)
	draw_polyline(rail, settings.stairs_line, 2.5, true)


func _mirror(points: PackedVector2Array, r: Rect2) -> void:
	for k in points.size():
		points[k].x = r.position.x + r.end.x - points[k].x


func _draw_room(piece: BuildingLayout.Piece) -> void:
	var cells := piece.cells()
	var picture := pictures.picture(piece.kind)
	if picture:
		var box := RoomPictures.box_of(piece.kind)
		var r := _rect(piece.origin + Vector2i(0, box.y - 1))
		r.size *= Vector2(box)
		draw_texture_rect(picture, r, false)
	for cell in cells:
		if picture == null:
			draw_rect(_rect(cell), piece.kind.color)
		if not piece.open:
			draw_rect(_rect(cell), settings.closed_shade)
	for cell in cells:
		_outline(cell, cells)


## The white card on every side of `cell` where its room ends.
func _outline(cell: Vector2i, cells: Array[Vector2i]) -> void:
	var r := _rect(cell)
	var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end,
			Vector2(r.position.x, r.end.y)]
	# Up in the house is up on the screen: the side toward +y is the top edge.
	var sides: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
	for k in 4:
		if not cells.has(cell + sides[k]):
			var along := (corners[(k + 1) % 4] - corners[k]).normalized() * settings.slab_width / 2.0
			draw_line(corners[k] - along, corners[(k + 1) % 4] + along, settings.slab,
					settings.slab_width)


## Who lives in the homes and works in the rest, as clothes pegs, and dashed whoever is
## still missing.
func _draw_people(layout: BuildingLayout) -> void:
	for piece in layout.pieces:
		var seats := piece.kind.residents + piece.kind.workers
		var taken := piece.living + piece.working
		var cells := piece.cells()
		var first := 0
		for k in cells.size():
			var count := floori(float(seats) / cells.size()) + int(k < seats % cells.size())
			_draw_pegs(cells[k], count, clampi(taken - first, 0, count))
			first += count


func _draw_pegs(cell: Vector2i, count: int, there: int) -> void:
	var r := _rect(cell)
	var tall := r.size.y * settings.peg_height
	var wide := tall * settings.peg_width
	var seat := absi(hash(cell))
	for k in count:
		var x := r.position.x + r.size.x * (0.4 + 0.2 * (seat % 5) / 4.0) \
				+ (k - (count - 1) / 2.0) * tall * settings.peg_step
		var foot := Vector2(x, r.end.y - settings.slab_width - (seat + k) % 3)
		if k >= there:
			Ink.missing_peg(self, foot, tall, U.ink, settings.peg_dash)
			continue
		draw_set_transform(foot, 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, wide * 0.75, settings.shadow)
		draw_set_transform(Vector2.ZERO)
		var body := Rect2(foot - Vector2(wide / 2.0, tall * 0.68), Vector2(wide, tall * 0.68))
		draw_rect(body, settings.peg_body(seat + k))
		draw_rect(Rect2(body.position, Vector2(wide * 0.3, body.size.y)), Color(1, 1, 1, 0.16))
		draw_circle(foot - Vector2(0.0, tall * 0.8), wide * 0.6, settings.peg_head)


# --- Words ---

## The room's name, and how it is doing, in the corner of its widest floor.
func _draw_label(piece: BuildingLayout.Piece) -> void:
	var bay := _bay()
	if bay.y < settings.label_floor:
		return
	var best := Vector2i.ZERO
	var most := 0
	for c in piece.kind.cells:
		var bays := 1
		while piece.kind.cells.has(c - Vector2i(bays, 0)):
			bays += 1
		if bays > most or (bays == most and c.y > best.y):
			most = bays
			best = c
	var trouble := _trouble_of(piece)
	var lines: Array[String] = [piece.kind.title]
	if trouble != "" or bay.y >= settings.note_floor:
		lines.append(trouble if trouble != "" else _work_of(piece))
	var right := _rect(piece.origin + best)
	var room := most * bay.x - settings.slab_width * 2.0
	var wide := 0.0
	var shown: Array[String] = []
	for k in lines.size():
		var w := _wide(_head if k == 0 else _body, lines[k]) + 14.0
		if w > room and k > 0 and lines[k] == trouble:
			lines[k] = _short_trouble_of(piece)   # the note under the hand has the words
			w = _wide(_body, lines[k]) + 14.0
		if w > room:
			break
		wide = maxf(wide, w)
		shown.append(lines[k])
	if shown.is_empty():
		return
	var tag := Rect2(right.end.x - settings.slab_width / 2.0 - wide, right.position.y + settings.slab_width / 2.0,
			wide, shown.size() * 20.0 + 4.0)
	draw_rect(tag, settings.label_paper)
	for k in shown.size():
		var font := _head if k == 0 else _body
		draw_string(font, Vector2(tag.end.x - 7.0 - _wide(font, shown[k]), tag.position.y + 17.0 + k * 20.0),
				shown[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT,
				U.good if k > 0 and _helps(piece) else U.ink)


## What keeps `piece` from giving all it could; "" when nothing does.
func _trouble_of(piece: BuildingLayout.Piece) -> String:
	if not piece.open:
		return "Closed"
	if piece.lacking:
		if _helps(piece):
			return "%d → %d live here" % [economy.housed_by(piece.kind, true), piece.kind.residents]
		return "%d of %d: needs a %s" % [piece.living, piece.kind.residents,
				rooms.settings.kind(piece.kind.needs).title]
	if piece.working < piece.kind.workers:
		return "%d of %d workers" % [piece.working, piece.kind.workers]
	return ""


func _short_trouble_of(piece: BuildingLayout.Piece) -> String:
	if piece.kind.workers > 0 and piece.open:
		return "%d of %d" % [piece.working, piece.kind.workers]
	return "%d of %d" % [piece.living, piece.kind.residents] if piece.open else "Closed"


## Is the room in the hand what the home `piece` waits for.
func _helps(piece: BuildingLayout.Piece) -> bool:
	return ghost != null and piece.open and piece.lacking and ghost.id == piece.kind.needs


## What `piece` does now.
func _work_of(piece: BuildingLayout.Piece) -> String:
	if piece.kind.residents > 0 and not piece.is_full():
		return "Moving in: %d of %d" % [piece.living, piece.kind.residents]
	if piece.course_left > 0.0:
		return "Training: %d s" % ceili(piece.course_left)
	if piece.kind.workers > 0:
		return "%d of %d workers" % [piece.working, piece.kind.workers]
	return piece.kind.note


## The places the room in the hand can't take go dark, but for the rooms it helps.
func _dim_closed(layout: BuildingLayout) -> void:
	for y in layout.rows:
		for x in layout.columns:
			var cell := Vector2i(x, y)
			var piece := layout.piece_at(cell)
			if not _open.has(cell) and not (piece and _helps(piece)):
				draw_rect(_rect(cell), settings.closed_place)


## The room in the hand as tracing paper, green round the edge where it goes and red
## where it doesn't, with the reason beside it. The places that could take it stand out
## and the rest of the house is dimmed.
func _draw_ghost(layout: BuildingLayout) -> void:
	for cell: Vector2i in _open:
		draw_rect(_rect(cell).grow(-settings.slab_width / 2.0 - settings.open_width / 2.0), U.good,
				false, settings.open_width)
	if hover.x < 0:
		return
	var origin := origin_at(hover)
	var why := rooms.why_not(index, ghost, origin)
	var cells: Array[Vector2i] = []
	for c in ghost.cells:
		var cell := origin + c
		if Rect2i(0, 0, layout.columns, layout.rows).has_point(cell):
			cells.append(cell)
	for cell in cells:
		draw_rect(_rect(cell), settings.tracing)
	_trace(cells, U.good if why == "" else U.red)
	if why != "":
		_draw_note(_box(cells), ["%s: %s" % [ghost.title, why]])
	elif economy.warning_for(index, ghost) != "":
		_draw_note(_box(cells), [economy.warning_for(index, ghost)])


## What the hand is on: the room's name and work, or what taking it out gives back.
func _draw_hover(layout: BuildingLayout) -> void:
	var piece := layout.piece_at(hover)
	if piece == null:
		if layout.is_free(hover) and not taking_out:
			_draw_note(_rect(hover), ["Empty: %d people live here for now" % Economy.S.plain_per_place])
		return
	if taking_out:
		_draw_leaving(piece)
		return
	var kind := piece.kind
	var cells := piece.cells()
	_trace(cells, U.yellow)
	var lines: Array[String] = ["%s: %s" % [kind.title, kind.note]]
	if not piece.open:
		var why := rooms.why_not_reopen(piece)
		lines.append("Closed. Click to open it again" if why == "" else "Closed: %s to open it" % why)
	else:
		var trouble := _trouble_of(piece)
		if trouble != "":
			lines.append(trouble)
		elif kind.workers > 0 or piece.course_left > 0.0 or not piece.is_full() and kind.residents > 0:
			lines.append(_work_of(piece))
		var cost := economy.upkeep_of(index, piece.kind)
		if cost > 0.0 or kind.upkeep_paperwork > 0.0:
			lines.append("Costs %s, %s" % [PayScrap.money_a_second(-cost),
					PayScrap.paperwork_a_second(-kind.upkeep_paperwork)])
	_draw_note(_box(cells), lines)


## The room the hand would take out, with what comes back written in it.
func _draw_leaving(piece: BuildingLayout.Piece) -> void:
	var cells := piece.cells()
	_trace(cells, U.yellow)
	var r := _rect(hover)
	var lines: Array[String] = ["Gives all back" if rooms.is_fresh(piece) else "Gives half back",
			"$%d" % roundi(rooms.money_back(piece))]
	var paperwork := roundi(rooms.paperwork_back(piece))
	if paperwork > 0:
		lines[1] += " + %d" % paperwork
	var note := _note_rect(lines)
	note.position = (r.get_center() - note.size / 2.0).floor()
	_write_note(note, lines, paperwork > 0)


## Dashes round all the places in `cells` as one shape.
func _trace(cells: Array[Vector2i], edge: Color) -> void:
	for cell in cells:
		var r := _rect(cell)
		if not cells.has(cell + Vector2i(0, 1)):
			_dash(r.position, Vector2(r.end.x, r.position.y), edge)
		if not cells.has(cell + Vector2i(0, -1)):
			_dash(Vector2(r.position.x, r.end.y), r.end, edge)
		if not cells.has(cell + Vector2i(-1, 0)):
			_dash(r.position, Vector2(r.position.x, r.end.y), edge)
		if not cells.has(cell + Vector2i(1, 0)):
			_dash(Vector2(r.end.x, r.position.y), r.end, edge)


func _dash(from: Vector2, to: Vector2, color: Color) -> void:
	draw_dashed_line(from, to, color, settings.ghost_width, settings.ghost_dash)


## A yellow note under `about` (over it where there is no room), never on it.
func _draw_note(about: Rect2, lines: Array[String]) -> void:
	var note := _note_rect(lines)
	note.position = Vector2(about.get_center().x - note.size.x / 2.0, about.end.y + 8.0)
	if note.end.y > size.y:
		note.position.y = about.position.y - note.size.y - 8.0
	note.position.x = clampf(note.position.x, 0.0, maxf(size.x - note.size.x, 0.0))
	_write_note(note, lines)


func _note_rect(lines: Array[String]) -> Rect2:
	var wide := 0.0
	for line in lines:
		wide = maxf(wide, _wide(_body, line))
	return Rect2(Vector2.ZERO, Vector2(wide, lines.size() * settings.note_line) + settings.note_pad * 2.0)


## `lines` on `note`; the last one is an amount of paperwork when `sheets`.
func _write_note(note: Rect2, lines: Array[String], sheets := false) -> void:
	if sheets:
		note = note.grow_individual(0.0, 0.0, TEXT + 2.0, 0.0)
	draw_style_box(_note_box, note)
	for k in lines.size():
		draw_string(_body, note.position + settings.note_pad + Vector2(0.0, 16.0 + k * settings.note_line),
				lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, U.ink)
	if sheets:
		var line := lines.size() - 1
		UiIcon.draw_on(self, UiIcon.Kind.PAPERWORK, Rect2(note.position + settings.note_pad
				+ Vector2(_wide(_body, lines[line]) + 2.0, 2.0 + line * settings.note_line),
				Vector2.ONE * TEXT))


func _box(cells: Array[Vector2i]) -> Rect2:
	var out := _rect(cells[0])
	for cell in cells:
		out = out.merge(_rect(cell))
	return out


func _wide(font: Font, line: String) -> float:
	return font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT).x


func _text_centred(font: Font, at: Vector2, line: String, color: Color) -> void:
	draw_string(font, at + Vector2(-_wide(font, line) / 2.0, TEXT * 0.36), line,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, color)
