class_name DraftPainter
extends RefCounted
## Draws the rooms that are only pencilled in on the house in the room editor (Pencil): the
## drawing on tracing paper, one pencil line round its whole shape, tape at its corners and a
## ticket with its place in the line. A room just paid for gets its colour from the floor up
## while tape and ticket drop off. DollhouseView writes the names on the wood.

const U: UiSettings = preload("res://data/ui.tres")
const TICKET_FONT := 17

var settings: DollhouseSettings
var pencil: Pencil
var drawings: PencilPictures
## The drawing whose ticket is under the hand, or null.
var hot: BuildingLayout.Piece

var _on: CanvasItem
var _place: Callable   # a place -> where its picture is
var _slot: Callable    # a place -> the same with the edge of the floor under it
var _number: Font
var _rising := {}      # a room just built -> [its drawing, its ticket, how far, 0 to 1]


func _init(on: CanvasItem, place: Callable, slot: Callable, number: Font) -> void:
	_on = on
	_place = place
	_slot = slot
	_number = number


## The drawings themselves: on the walls, under the names.
func draw_pictures(layout: BuildingLayout) -> void:
	for drawing in layout.drawings:
		_draw_picture(drawing, 0.0)


## What lies over them.
func draw_tickets(layout: BuildingLayout) -> void:
	for piece: BuildingLayout.Piece in _rising:
		if layout.pieces.has(piece):
			_draw_rising(_rising[piece])
	for drawing in layout.drawings:
		_draw_edge(drawing)
		_draw_tapes(drawing, 0.0)
	for drawing in layout.drawings:
		var place := pencil.place_of(drawing)
		if place < 0:   # only shown, not in the line (HousePlan)
			continue
		_draw_ticket(ticket_rect(drawing), _words(drawing, place), drawing == hot and place > 0, 0.0)


## Its ticket alone, on the room in the hand.
func draw_ghost_ticket(ghost: BuildingLayout.Piece) -> void:
	_draw_ticket(ticket_rect(ghost), Pencil.ordinal(pencil.line.size()), false, 0.0)


## `drawing` is the room `piece` now: the colour comes. `ticket` is what its ticket said.
func rise(piece: BuildingLayout.Piece, drawing: BuildingLayout.Piece) -> void:
	_rising[piece] = [drawing, Pencil.ordinal(0), 0.0]
	var up := func(far: float) -> void:
		_rising[piece][2] = far
		_on.queue_redraw()
	var tween := (_on as Node).create_tween()
	tween.tween_method(up, 0.0, 1.0, settings.rise_seconds)
	tween.tween_callback(func() -> void:
		_rising.erase(piece)
		_on.queue_redraw())


func is_rising(piece: BuildingLayout.Piece) -> bool:
	return _rising.has(piece)


## The drawing of `layout` whose ticket is at screen point `at`, or null.
func ticket_at(layout: BuildingLayout, at: Vector2) -> BuildingLayout.Piece:
	for drawing in layout.drawings:
		var r := ticket_rect(drawing)
		var least := (Vector2.ONE * settings.ticket_reach - r.size).max(Vector2.ZERO) / 2.0
		if r.grow_individual(least.x, least.y, least.x, least.y).has_point(at):
			return drawing
	return null


func ticket_rect(drawing: BuildingLayout.Piece) -> Rect2:
	var corner: Rect2 = _place.call(drawing.origin + _top_places(drawing.kind)[0])
	return Rect2(corner.position + Vector2(minf(settings.ticket_at.x, corner.size.x * 0.25), settings.ticket_at.y),
			settings.ticket_size)


## What the ticket says; with the hand on one, where every room would be after the click. While
## the ticket of a room just paid is still falling it is the first, and the rest wait.
func _words(drawing: BuildingLayout.Piece, place: int) -> String:
	if _rising.values().any(func(state: Array) -> bool: return state[2] < settings.rise_ticket):
		return Pencil.ordinal(place + 1)
	var to := pencil.place_of(hot) if hot else 0
	if drawing == hot and place > 0:
		return "%s → %s" % [Pencil.ordinal(place), Pencil.ordinal(0)]
	return Pencil.ordinal(place + 1 if place < to else place)


## The first and the last place of the highest floor of `kind`.
static func _top_places(kind: RoomKind) -> Array[Vector2i]:
	var first := kind.cells[0]
	var last := first
	for c in kind.cells:
		if c.y > first.y or c.y == first.y and c.x < first.x:
			first = c
		if c.y > last.y or c.y == last.y and c.x > last.x:
			last = c
	return [first, last]


## The part of the drawing over `risen` (0 the floor, 1 the ceiling) of the whole room.
func _draw_picture(drawing: BuildingLayout.Piece, risen: float) -> void:
	var picture := drawings.picture(drawing.kind)
	var box := RoomPictures.box_of(drawing.kind)
	for c in drawing.kind.cells:
		var r: Rect2 = _place.call(drawing.origin + c)
		var left := 1.0 - clampf(risen * box.y - c.y, 0.0, 1.0)   # of this floor
		if left <= 0.0:
			continue
		r.size.y *= left
		if picture == null:
			_on.draw_rect(r, settings.tracing_paper)
			continue
		var part := picture.get_size() / Vector2(box)
		_on.draw_texture_rect_region(picture, r, Rect2(part * Vector2(c.x, box.y - 1 - c.y), part * Vector2(1.0, left)))


## One line of pencil round the whole room, whatever its shape.
func _draw_edge(drawing: BuildingLayout.Piece) -> void:
	var cells := drawing.cells()
	var wide := settings.pencil_edge
	for cell in cells:
		var r: Rect2 = _slot.call(cell)
		var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		var sides: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
		for k in 4:
			if not cells.has(cell + sides[k]):
				var along := (corners[(k + 1) % 4] - corners[k]).normalized() * wide / 2.0
				_on.draw_line(corners[k] - along, corners[(k + 1) % 4] + along, settings.pencil_line, wide)


## Tape over the top corners; `fallen` pixels down on its way off.
func _draw_tapes(drawing: BuildingLayout.Piece, fallen: float) -> void:
	var ends := _top_places(drawing.kind)
	var left: Rect2 = _slot.call(drawing.origin + ends[0])
	var right: Rect2 = _slot.call(drawing.origin + ends[1])
	var inset := settings.draft_tape_inset
	_draw_tape(left.position + inset + Vector2(0.0, fallen), -settings.draft_tape_degrees, fallen)
	if ends[0] != ends[1]:
		_draw_tape(Vector2(right.end.x - inset.x, right.position.y + inset.y + fallen), settings.draft_tape_degrees, fallen)


func _draw_tape(at: Vector2, degrees: float, fallen: float) -> void:
	_on.draw_set_transform(at, deg_to_rad(degrees + fallen))
	_on.draw_rect(Rect2(-settings.draft_tape / 2.0, settings.draft_tape),
			Color(settings.draft_tape_color, settings.draft_tape_color.a * (1.0 - fallen / settings.rise_drop)))
	_on.draw_set_transform(Vector2.ZERO)


func _draw_ticket(r: Rect2, words: String, is_hot: bool, fallen: float) -> void:
	var wide := _number.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TICKET_FONT).x
	var paper := Rect2(-r.size / 2.0, r.size)
	paper = paper.grow_individual(0.0, 0.0, maxf(wide + 18.0 - r.size.x, 0.0), 0.0)
	var seen := 1.0 - fallen / settings.rise_drop
	_on.draw_set_transform(r.get_center() + Vector2(0.0, fallen), deg_to_rad(settings.ticket_degrees + fallen * 0.5))
	_on.draw_rect(Rect2(paper.position + Vector2(1.5, 2.5), paper.size), Color(settings.shadow, settings.shadow.a * seen))
	_on.draw_rect(paper, Color(U.yellow if is_hot else Color.WHITE, seen))
	if is_hot:
		_on.draw_rect(paper, U.ink, false, 1.5)
	_on.draw_string(_number, Vector2(paper.get_center().x - wide / 2.0, TICKET_FONT * 0.36), words,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, TICKET_FONT, Color(U.ink, seen))
	_on.draw_set_transform(Vector2.ZERO)


func _draw_rising(state: Array) -> void:
	var drawing: BuildingLayout.Piece = state[0]
	var far: float = state[2]
	_draw_picture(drawing, far)
	var fallen := far * far * settings.rise_drop
	_draw_tapes(drawing, fallen)
	if far < settings.rise_ticket:
		var gone := far / settings.rise_ticket
		_draw_ticket(ticket_rect(drawing), state[1], false, gone * gone * settings.rise_drop)
