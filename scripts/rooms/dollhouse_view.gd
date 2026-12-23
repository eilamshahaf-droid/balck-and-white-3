class_name DollhouseView
extends Control
## The house in the room editor: one building of yours with its front off, a room in
## every opening (RoomPictures), the staircase climbing through it and its people as
## clothes pegs. A place with no room of its own is bare walls and a floor, never a hole. A
## picked room hangs over it as tracing paper, at the nearest place it fits; one just placed
## has a tick, and the next waits until the hand has left it. Draws and says what is where; RoomEditor does the rest.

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

## Where the corner of the room in the hand would go with a click now, and the rooms it would
## take the place of.
var aim := Vector2i.ZERO
var leaving: Array[BuildingLayout.Piece] = []

var _spot := Vector2.ZERO   # the hand, in places from the house's bottom left corner
var _origins: Array[Vector2i] = []   # where the corner of the room in the hand could go
var _fresh: BuildingLayout.Piece   # the room just placed, while the hand is still on it
var _tick_left := 0.0
var _open := {}   # places the room in the hand could cover (used as a set)
var _swaps := {}   # and those it could take from other rooms
var _note_box := StyleBoxFlat.new()
var _shaking := 0.0   # 1 when a click was refused, back to 0: the reason shakes
var _waving := 0.0    # 1 when the tenants begin to wave, back to 0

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
	set_process(false)


func _process(delta: float) -> void:
	_tick_left -= delta
	if _tick_left <= 0.0:
		set_process(false)
		queue_redraw()


## `piece` was fitted in under the hand: tick it.
func tick(piece: BuildingLayout.Piece) -> void:
	_fresh = piece
	_tick_left = settings.placed_seconds
	set_process(true)
	queue_redraw()


## A click was refused: shake the note that says why.
func shake() -> void:
	create_tween().tween_method(func(left: float) -> void:
		_shaking = left
		queue_redraw(), 1.0, 0.0, settings.shake_seconds)


## The tenants who stay wave.
func wave() -> void:
	create_tween().tween_method(func(left: float) -> void:
		_waving = left
		queue_redraw(), 1.0, 0.0, settings.wave_seconds)


## The hand is at screen point `at` now; true when that changes what is shown.
func point_to(at: Vector2) -> bool:
	var before := hover
	var aimed := aim
	hover = cell_at(at)
	if hover.x >= 0:
		var house := _house()
		_spot = Vector2(at.x - house.position.x, house.end.y - at.y) / _bay()
		_take_aim()
	if hover == before and aim == aimed:
		return false
	if _fresh and not _fresh.cells().has(hover):
		_fresh = null
	queue_redraw()
	return true


## The hand has not left the room it has just placed: another click there does nothing.
func is_resting() -> bool:
	return _fresh != null


## Look again for the places the room in the hand could go.
func find_open() -> void:
	_open.clear()
	_swaps.clear()
	_origins.clear()
	leaving.clear()
	queue_redraw()
	if ghost == null:
		return
	var layout := rooms.layout_of(index)
	for y in layout.rows:
		for x in layout.columns:
			if layout.fits(ghost, Vector2i(x, y)):
				_origins.append(Vector2i(x, y))
				for c in ghost.cells:
					_open[Vector2i(x, y) + c] = true
	for origin in rooms.swaps(index, ghost):
		for c in ghost.cells:
			_swaps[origin + c] = true
	if hover.x >= 0:
		_take_aim()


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


## Where the room in the hand goes from here. It is held by its lowest place, which may not
## be in its corner; where it doesn't fit like that it goes to the nearest place it does fit
## that covers the hand, or else one place beside it. Well inside a room that stands here it
## would take that room's place instead, or one beside it, and that of as few as can be.
func _take_aim() -> void:
	leaving.clear()
	if ghost == null:
		return
	var layout := rooms.layout_of(index)
	aim = hover - ghost.cells[0]
	if _origins.has(aim):
		return
	var held := aim
	var on_room := layout.piece_at(hover) != null
	var reach := settings.swap_edge if on_room else 1.0
	var least := INF
	for origin in _origins:
		var aside := INF
		for c in ghost.cells:
			var corner := Vector2(origin + c)
			var off := (_spot - _spot.clamp(corner, corner + Vector2.ONE)).abs()
			aside = minf(aside, off.x + off.y)
		var far := aside * 100.0 + (origin - held).length()
		if aside <= reach and far < least:
			least = far
			aim = origin
	if least < INF or not on_room:
		return
	for origin in rooms.swaps(index, ghost):
		var aside := INF
		for c in ghost.cells:
			var off := (origin + c - hover).abs()
			aside = minf(aside, off.x + off.y)
		var there := layout.touched(ghost, origin)
		var far := aside * 100.0 + there.size() * 10.0 + (origin - held).length()
		if aside <= 1.0 and far < least:
			least = far
			aim = origin
			leaving = there
	if leaving.is_empty():   # what stands here stays: say so
		leaving = layout.touched(ghost, aim)


## One place on the screen, in the shape the rooms are furnished in.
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
				_draw_bare(cell)
			_outline(cell, [cell])
	for piece in layout.pieces:
		_draw_room(piece)
	if ghost:
		_dim_closed(layout)
	_draw_people(layout)
	for piece in layout.pieces:
		_draw_label(piece)
		_draw_missing(piece, layout)
	if _fresh == null and ghost:
		_draw_ghost(layout)
	elif _fresh == null and hover.x >= 0:
		_draw_hover(layout)
	if _fresh and _tick_left > 0.0:
		draw_texture_rect(settings.placed_texture, Rect2(_box(_fresh.cells()).get_center()
				- Vector2.ONE * settings.placed_size / 2.0, Vector2.ONE * settings.placed_size), false)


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


## A free place: a wall, its skirting and the floor.
func _draw_bare(cell: Vector2i) -> void:
	var r := _rect(cell)
	# Every second one from the other side, so they don't look like a pattern.
	if (cell.x + cell.y) % 2 == 1:
		r = Rect2(r.position, Vector2(-r.size.x, r.size.y))
	draw_texture_rect(settings.bare_picture(cell), r, false)


## One flight of the staircase, seen from the side: thin steps up to the next floor, the
## flight above going back the other way.
func _draw_stairs(r: Rect2, level: int) -> void:
	draw_rect(r, settings.stairs_wall)
	var steps := settings.stairs_steps
	var tread := r.size / steps
	var thick := r.size.y * settings.stairs_thick
	var line := PackedVector2Array([Vector2(r.position.x, r.end.y)])
	for k in steps:
		var y := r.end.y - tread.y * (k + 1)
		line.append(Vector2(r.position.x + tread.x * k, y))
		line.append(Vector2(r.position.x + tread.x * (k + 1), y))
	var rail := PackedVector2Array([Vector2(r.position.x + tread.x, r.end.y - tread.y * 6.0),
			Vector2(r.end.x - tread.x * 5.0, r.position.y + 2.0)])
	var wood := line.duplicate()
	wood.append(Vector2(r.end.x, r.position.y + thick))
	wood.append(Vector2(r.position.x + thick * r.size.x / r.size.y, r.end.y))
	if level % 2 == 1:
		_mirror(line, r)
		_mirror(rail, r)
		_mirror(wood, r)
	draw_colored_polygon(wood, settings.stairs_wood)
	draw_polyline(line, settings.stairs_line, 1.0, true)
	draw_polyline(rail, settings.stairs_line, 2.0, true)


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
		draw_texture_rect(picture, r, false, settings.worn if piece.tenant else Color.WHITE)
	for cell in cells:
		if picture == null:
			draw_rect(_rect(cell), piece.kind.color)
		if not piece.open:
			draw_rect(_rect(cell), settings.closed_shade)
	for cell in cells:
		_outline(cell, cells, settings.slab_width / 2.0 + settings.edge_width / 2.0, settings.edge_width,
				piece.kind.color)
	for cell in cells:
		_outline(cell, cells)


## A line on every side of `cell` where its room ends, `inside` pixels in: the white card
## between the rooms, when nothing else is said.
func _outline(cell: Vector2i, cells: Array[Vector2i], inside := 0.0, width := settings.slab_width,
		color := settings.slab) -> void:
	var r := _rect(cell)
	var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end,
			Vector2(r.position.x, r.end.y)]
	# Up in the house is up on the screen: the side toward +y is the top edge.
	var sides: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
	for k in 4:
		if cells.has(cell + sides[k]):
			continue
		var along := (corners[(k + 1) % 4] - corners[k]).normalized()
		var inward := along.orthogonal() * -inside
		# It stops at a corner of the room, and runs on where the room does.
		var before := 0.0 if cells.has(cell + sides[(k + 3) % 4]) else width / 2.0 - inside
		var after := 0.0 if cells.has(cell + sides[(k + 1) % 4]) else width / 2.0 - inside
		draw_line(corners[k] - along * before + inward, corners[(k + 1) % 4] + along * after + inward,
				color, width)


## Who lives in the homes and works in the rest, as clothes pegs, and dashed whoever is
## still missing.
func _draw_people(layout: BuildingLayout) -> void:
	for piece in layout.pieces:
		var seats := _seats_of(piece)
		var cells := piece.cells()
		var first := 0
		for k in cells.size():
			var count := floori(float(seats.size()) / cells.size()) + int(k < seats.size() % cells.size())
			_draw_pegs(cells[k], seats.slice(first, first + count), _waving if piece.tenant else 0.0)
			first += count
	_draw_first_people(layout)


## Who lives in the places with no room, but for those at work: on a crate, two in each.
func _draw_first_people(layout: BuildingLayout) -> void:
	var sum := economy.sum_of(index)
	var idle := maxi(sum.plain - sum.working, 0)
	for y in layout.rows:
		for x in layout.columns:
			var cell := Vector2i(x, y)
			if idle <= 0 or not layout.is_free(cell):
				continue
			var here := mini(idle, Economy.S.plain_per_place)
			idle -= here
			var seats: Array[Vector2i] = []
			for k in here:
				seats.append(Vector2i(1, 1))
			_draw_pegs(cell, seats)
			var r := _rect(cell)
			var crate := r.size * settings.crate
			var box := Rect2(Vector2(r.get_center().x - crate.x / 2.0, r.end.y - settings.slab_width - crate.y), crate)
			draw_rect(box, settings.crate_wood)
			draw_line(box.position + Vector2(0.0, crate.y / 2.0), Vector2(box.end.x, box.get_center().y), settings.crate_edge, 1.5)
			draw_rect(box, settings.crate_edge, false, 1.5)


## The people `piece` has room for: x is 1 when somebody is there, y is their level.
func _seats_of(piece: BuildingLayout.Piece) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k in piece.kind.residents:
		out.append(Vector2i(int(k < piece.living), piece.kind.level))
	for k in piece.kind.workers:
		out.append(Vector2i(int(k < piece.working - piece.skilled), 1))
	for k in piece.kind.skilled_workers:
		out.append(Vector2i(int(k < piece.skilled), 2))
	return out


func _draw_pegs(cell: Vector2i, seats: Array[Vector2i], waving := 0.0) -> void:
	var count := seats.size()
	var r := _rect(cell)
	var tall := r.size.y * settings.peg_height
	var wide := tall * settings.peg_width
	var seat := absi(hash(cell))
	# They stand closer together when there are many.
	var step := minf(tall * settings.peg_step, (r.size.x - wide * 1.6) / maxi(count - 1, 1))
	var aside := (0.2 * (seat % 5) / 4.0 - 0.1) * r.size.x if count < 3 else 0.0
	for k in count:
		var x := r.get_center().x + aside + (k - (count - 1) / 2.0) * step
		var foot := Vector2(x, r.end.y - settings.slab_width - (seat + k) % 3)
		var hat := seats[k].y > 1
		if seats[k].x == 0:
			Ink.missing_peg(self, foot, tall, U.ink, settings.peg_dash)
			if hat:
				_draw_hat(foot, tall, wide, U.ink, false)
			continue
		draw_set_transform(foot, 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, wide * 0.75, settings.shadow)
		draw_set_transform(Vector2.ZERO)
		var body := Rect2(foot - Vector2(wide / 2.0, tall * 0.68), Vector2(wide, tall * 0.68))
		draw_rect(body, settings.peg_body(seat + k))
		draw_rect(Rect2(body.position, Vector2(wide * 0.3, body.size.y)), Color(1, 1, 1, 0.16))
		draw_circle(foot - Vector2(0.0, tall * 0.8), wide * 0.6, settings.peg_head)
		if waving > 0.0:   # an arm up, going from side to side
			var shoulder := body.position + Vector2(wide * 0.9, wide * 0.35)
			var swing := sin(waving * TAU * settings.waves + k) * 0.5
			draw_line(shoulder, shoulder + Vector2(0.4 + swing, -1.0).normalized() * wide * 1.7,
					settings.peg_body(seat + k), maxf(wide * 0.34, 2.0))
		if hat:
			_draw_hat(foot, tall, wide, settings.peg_hat, true)


## The hat of somebody of level 2 standing at `foot`.
func _draw_hat(foot: Vector2, tall: float, wide: float, color: Color, filled: bool) -> void:
	var brim := foot - Vector2(0.0, tall * 0.8 + wide * 0.38)
	draw_line(brim - Vector2(wide * 0.85, 0.0), brim + Vector2(wide * 0.85, 0.0), color,
			maxf(wide * 0.18, 1.5))
	draw_rect(Rect2(brim - Vector2(wide * 0.45, wide * 0.7), Vector2(wide * 0.9, wide * 0.7)), color,
			filled, -1.0 if filled else 1.5)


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
	if trouble != "" and not (piece.open and piece.lacking and not _helps(piece)):
		lines.append(trouble)
	elif trouble == "" and bay.y >= settings.note_floor:
		lines.append(_work_of(piece))
	var right := _rect(piece.origin + best)
	var room := most * bay.x - settings.slab_width * 2.0
	var wide := 0.0
	var shown: Array[String] = []
	for k in lines.size():
		var w := _wide(_head if k == 0 else _body, lines[k]) + 14.0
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
		IconText.draw_back(self, Vector2(tag.end.x - 7.0, tag.position.y + 17.0 + k * 20.0), shown[k], font, TEXT,
				U.good if k > 0 and _helps(piece) else U.ink)


## What the home `piece` lacks, crossed out on a card in its corner: the same as on the roof.
func _draw_missing(piece: BuildingLayout.Piece, layout: BuildingLayout) -> void:
	if not piece.open or not piece.lacking or _helps(piece):
		return
	var box := RoomPictures.box_of(piece.kind)
	var top := piece.origin + Vector2i(0, box.y - 1)
	if not piece.cells().has(top):
		top = piece.cells()[-1]
	var at := _rect(top).position + Vector2(6.0, _rect(top).size.y * 0.3)
	for picture in RoomSigns.missing(piece.kind.needs, layout):
		var card := Rect2(at, settings.missing_card)
		draw_rect(card, U.picket_paper)
		draw_rect(card, U.ink, false, 1.5)
		UiIcon.draw_crossed(self, picture, card.grow(-5.0), U.picket_paper)
		at.x += card.size.x + 4.0


## What keeps `piece` from giving all it could; "" when nothing does.
func _trouble_of(piece: BuildingLayout.Piece) -> String:
	if not piece.open:
		return "Closed"
	if piece.lacking:
		if _helps(piece):
			return "%d → %d{person}" % [economy.housed_by(piece.kind, true), piece.kind.residents]
		return "%d of %d: needs %s" % [piece.living, piece.kind.residents, economy.needs_of(index, piece.kind)]
	return economy.workers_line(piece)


## Is the room in the hand the last thing the home `piece` waits for.
func _helps(piece: BuildingLayout.Piece) -> bool:
	if ghost == null or not piece.open or not piece.lacking:
		return false
	var layout := rooms.layout_of(index)
	return piece.kind.needs.all(func(id: StringName) -> bool: return id == ghost.id or layout.has_open(id))


## What `piece` does now.
func _work_of(piece: BuildingLayout.Piece) -> String:
	if piece.kind.residents > 0 and not piece.is_full():
		var whole := economy.points_of(piece)
		return "{pull}+%d of %d" % [roundi(whole * piece.living / economy.housed_by(piece.kind, piece.lacking)),
				roundi(whole)]
	if piece.course_left > 0.0:
		return "Training: %d s" % ceili(piece.course_left)
	if piece.kind.seats() > 0:
		return "%d of %d workers" % [piece.working, piece.kind.seats()]
	return RoomSigns.of(piece.kind, 0, 0, rooms.settings.kinds)


## The places the room in the hand can't take go dark, but for the rooms it helps or could
## take the place of.
func _dim_closed(layout: BuildingLayout) -> void:
	for y in layout.rows:
		for x in layout.columns:
			var cell := Vector2i(x, y)
			var piece := layout.piece_at(cell)
			if not _open.has(cell) and not _swaps.has(cell) and not (piece and _helps(piece)):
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
	var why := rooms.why_not(index, ghost, aim) if leaving.is_empty() \
			else rooms.why_not_swap(index, ghost, aim)
	if why == "":
		_lift(leaving)
	var cells: Array[Vector2i] = []
	for c in ghost.cells:
		var cell := aim + c
		if Rect2i(0, 0, layout.columns, layout.rows).has_point(cell):
			cells.append(cell)
	for cell in cells:
		draw_rect(_rect(cell), settings.tracing if leaving.is_empty() else settings.tracing_swap)
	_trace(cells, U.good if why == "" else U.red)
	if why != "":
		var about := _box(cells)
		about.position.x += sin(_shaking * TAU * 3.0) * _shaking * settings.shake_px
		var stays := leaving.any(func(p: BuildingLayout.Piece) -> bool: return p.tenant)
		_draw_note(about, [why if stays else "%s: %s" % [ghost.title, why]])
		return
	var lines: Array[String] = []
	if not leaving.is_empty():
		lines.append(_price_of_swap())
	var warning := economy.warning_for(index, ghost, leaving)
	if warning != "":
		lines.append(warning)
	if not lines.is_empty():
		_draw_note(_box(cells), lines)


## The rooms that would go stand out of the house a little.
func _lift(pieces: Array[BuildingLayout.Piece]) -> void:
	for piece in pieces:
		var cells := piece.cells()
		for cell in cells:
			draw_rect(_rect(cell), settings.lifted_from)
		draw_set_transform(-settings.lift)
		_draw_room(piece)
		_trace(cells, U.yellow)
		draw_set_transform(Vector2.ZERO)


## What is left to pay once the rooms that go have paid their share back.
func _price_of_swap() -> String:
	var backs := rooms.backs(leaving)
	var line := "$%d − $%d = $%d" % [roundi(ghost.money), roundi(backs.x), roundi(ghost.money - backs.x)]
	var sheets := roundi(rooms.paperwork_of(ghost) - backs.y)
	return line + " · %d{paper}" % sheets if sheets > 0 else line


## What the hand is on: the room's name and work, or what taking it out gives back.
func _draw_hover(layout: BuildingLayout) -> void:
	var piece := layout.piece_at(hover)
	if piece == null:
		if layout.is_free(hover) and not taking_out:
			_draw_note(_rect(hover), ["%d people live here" % Economy.S.plain_per_place])
		return
	if taking_out:
		_draw_leaving(piece)
		return
	var kind := piece.kind
	var cells := piece.cells()
	_trace(cells, U.yellow)
	var lines: Array[String] = ["%s. %s" % [kind.title, kind.note]]
	if not piece.open:
		var why := rooms.why_not_reopen(piece)
		lines.append("Closed. Click to open it again" if why == "" else "Closed: %s to open it" % why)
	else:
		var trouble := _trouble_of(piece)
		if trouble != "":
			lines.append(trouble)
		elif kind.seats() > 0 or piece.course_left > 0.0 or not piece.is_full() and kind.residents > 0:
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
	if piece.tenant:
		_draw_note(_box(cells), [rooms.settings.tenant_words])
		return
	var r := _rect(hover)
	var lines: Array[String] = ["Gives all back" if rooms.is_fresh(piece) else "Gives half back",
			"$%d" % roundi(rooms.money_back(piece))]
	var paperwork := roundi(rooms.paperwork_back(piece))
	if paperwork > 0:
		lines[1] += " and %d{paper}" % paperwork
	var note := _note_rect(lines)
	note.position = (r.get_center() - note.size / 2.0).floor()
	_write_note(note, lines)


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


func _write_note(note: Rect2, lines: Array[String]) -> void:
	draw_style_box(_note_box, note)
	for k in lines.size():
		IconText.draw(self, note.position + settings.note_pad + Vector2(0.0, 16.0 + k * settings.note_line),
				lines[k], _body, TEXT, U.ink)


func _box(cells: Array[Vector2i]) -> Rect2:
	var out := _rect(cells[0])
	for cell in cells:
		out = out.merge(_rect(cell))
	return out


func _wide(font: Font, line: String) -> float:
	return IconText.width(line, font, TEXT)


func _text_centred(font: Font, at: Vector2, line: String, color: Color) -> void:
	draw_string(font, at + Vector2(-_wide(font, line) / 2.0, TEXT * 0.36), line,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, color)
