class_name DraftPainter
extends RefCounted
## Draws the rooms that are only pencilled in on the house in the room editor (Pencil): the
## drawing on tracing paper, one pencil line round its whole shape, tape at its corners and a
## ticket with the sum it is built at; under the hand what a click does and the eraser. A room just paid for gets its colour from the floor up
## while tape and ticket drop off. What is only remembered (Pencil.remembered) is thinner and has no tape. DollhouseView
## writes the names on the wood.

const U: UiSettings = preload("res://data/ui.tres")
const TICKET_FONT := 17
const TICKET_LINE := 19.0
const WAITS := 25.0   # the two bars of a pause beside the words

var settings: DollhouseSettings
var pencil: Pencil
var drawings: PencilPictures
## The drawing under the hand, or null, and whether it is on its eraser.
var hot: BuildingLayout.Piece
var on_eraser := false
## The man in the cellar waits (CellarGuest): the drawings there are put by.
var is_cellar_rolled := false

var _on: CanvasItem
var _place: Callable   # a place -> where its picture is
var _slot: Callable    # a place -> the same with the edge of the floor under it
var _number: Font
var _head: Font
var _rising := {}      # a room just built -> [its drawing, how far, 0 to 1]


func _init(on: CanvasItem, place: Callable, slot: Callable, number: Font, head: Font) -> void:
	_on = on
	_place = place
	_slot = slot
	_number = number
	_head = head


## The drawings themselves: on the walls, under the names.
func draw_pictures(layout: BuildingLayout) -> void:
	for old in _in_sight(layout.remembered):
		_draw_picture(old, 0.0)
		for cell in old.cells():
			_on.draw_rect(_place.call(cell), settings.thin_paper)
	for drawing in _in_sight(layout.drawings):
		_draw_picture(drawing, 0.0)


## What lies over them.
func draw_tickets(layout: BuildingLayout) -> void:
	for piece: BuildingLayout.Piece in _rising:
		if layout.pieces.has(piece):
			_draw_rising(_rising[piece])
	for old in _in_sight(layout.remembered):
		_draw_edge(old, settings.thin_edge)
		_draw_ticket(old, _sum(Pencil.Plan.new(-1, old)), false, 0.0)
		_draw_eraser(old)
		_write_in_cellar(old)
	for drawing in _in_sight(layout.drawings):
		_draw_edge(drawing, settings.pencil_edge)
		_draw_tapes(drawing, 0.0)
		_write_in_cellar(drawing)
	for drawing in _in_sight(layout.drawings):
		var place := pencil.place_of(drawing)
		if place < 0:   # only shown, not in the line (HousePlan)
			continue
		var seconds := pencil.waits_for_hand(pencil.line[place])
		if seconds == 0:
			_draw_ticket(drawing, _words(pencil.line[place]), pencil.line[place] == pencil.next() and not pencil.is_asking(pencil.line[place]), 0.0)
		_draw_eraser(drawing)
		if seconds > 0:   # that alone: its price is there
			_draw_waiting(drawing, pencil.waiting_words(settings.ticket_waits, settings.ticket_soon, seconds))


## Its name where the chalk had it, which it covers: no wood runs under the rooms down there.
func _write_in_cellar(drawing: BuildingLayout.Piece) -> void:
	if drawing.origin.y >= 0:
		return
	var row := pencil.rooms.settings.cellar_words[drawing.kind.id]
	var room: Rect2 = _place.call(drawing.origin + Vector2i(row.x, row.y))
	room.size.x *= row.z
	var wide := _head.get_string_size(drawing.kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FloorStrips.TEXT).x
	var strip := Rect2(minf(room.get_center().x - wide / 2.0, room.end.x - wide - FloorStrips.PAD) - FloorStrips.PAD,
			room.end.y - settings.strip_height, wide + FloorStrips.PAD * 2.0, settings.strip_height)
	_on.draw_rect(strip, settings.pencil_wood)
	_on.draw_string(_head, Vector2(strip.position.x + FloorStrips.PAD, strip.get_center().y + FloorStrips.TEXT * 0.36),
			drawing.kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FloorStrips.TEXT, settings.pencil_name)


## All of `drawings` but those in the cellar while they stand rolled up.
func _in_sight(all: Array[BuildingLayout.Piece]) -> Array[BuildingLayout.Piece]:
	return all.filter(func(drawing: BuildingLayout.Piece) -> bool: return drawing.origin.y >= 0) if is_cellar_rolled else all


## Its ticket alone, on the room in the hand.
func draw_ghost_ticket(ghost: BuildingLayout.Piece) -> void:
	_draw_ticket(ghost, _sum(Pencil.Plan.new(-1, ghost)), false, 0.0)


## `drawing` is the room `piece` now: the colour comes.
func rise(piece: BuildingLayout.Piece, drawing: BuildingLayout.Piece) -> void:
	_rising[piece] = [drawing, 0.0]
	var up := func(far: float) -> void:
		_rising[piece][1] = far
		_on.queue_redraw()
	var tween := (_on as Node).create_tween()
	tween.tween_method(up, 0.0, 1.0, settings.rise_seconds)
	tween.tween_callback(func() -> void:
		_rising.erase(piece)
		_on.queue_redraw())


func is_rising(piece: BuildingLayout.Piece) -> bool:
	return _rising.has(piece)


## The hand is over `drawing` (or null) at screen point `at`; true when that changes something.
func point_to(drawing: BuildingLayout.Piece, at: Vector2) -> bool:
	var before := hot
	var rubbing := on_eraser
	hot = drawing
	on_eraser = false
	if hot:
		on_eraser = is_eraser(hot, at)
	return hot != before or on_eraser != rubbing


## Is the eraser of `drawing` at `at`.
func is_eraser(drawing: BuildingLayout.Piece, at: Vector2) -> bool:
	var r := _eraser_rect(drawing)
	var least := (Vector2.ONE * settings.eraser_reach - r.size).max(Vector2.ZERO) / 2.0
	return r.grow_individual(least.x, least.y, least.x, least.y).has_point(at)


## The eraser lies in the upper right corner of every drawing, larger in the one under the hand.
func _eraser_rect(drawing: BuildingLayout.Piece) -> Rect2:
	var corner: Rect2 = _place.call(drawing.origin + top_places(drawing.kind)[1])
	var wide := minf(settings.eraser_wide if drawing == hot else settings.eraser_small, corner.size.x * settings.eraser_share)
	return Rect2(Vector2(corner.end.x - settings.eraser_inset.x - wide, corner.position.y + settings.eraser_inset.y),
			Vector2(wide, wide * settings.eraser.get_height() / settings.eraser.get_width()))


func _draw_eraser(drawing: BuildingLayout.Piece) -> void:
	var r := _eraser_rect(drawing)
	if on_eraser and drawing == hot:
		_on.draw_rect(r.grow(5.0), U.yellow)
		_on.draw_rect(r.grow(5.0), U.ink, false, 1.5)
	_on.draw_texture_rect(settings.eraser, r, false)


func ticket_rect(drawing: BuildingLayout.Piece) -> Rect2:
	var corner: Rect2 = _place.call(drawing.origin + top_places(drawing.kind)[0])
	var left := minf(settings.ticket_at.x, corner.size.x * 0.25)
	if top_places(drawing.kind)[0] == top_places(drawing.kind)[1]:
		left = 2.0   # beside the eraser in a room of one place
	return Rect2(corner.position + Vector2(left, settings.ticket_at.y),
			settings.ticket_size)


## What the ticket says: its price, and on the next one how much of it is there, under "next" in a small room.
func _words(plan: Pencil.Plan) -> String:
	if pencil.is_asking(plan):
		return pencil.rooms.settings.pencil_still % (StageProfile.now().blocks_to_win - pencil.districts.settled_count())
	var eraser := _eraser_rect(plan.drawing).size.x + settings.eraser_inset.x * 2.0
	if plan != pencil.next():
		var after := settings.ticket_then % _sum(plan)
		return after if _has_room(plan.drawing, after, eraser) else _sum(plan)
	var so_far := settings.ticket_next_sum % pencil.sum_on_ticket(plan)
	return so_far if _has_room(plan.drawing, so_far, eraser) else so_far.replace(", ", "\n")


## A strip of tape along the lower edge of `drawing`, over the wood with the names, with the lines of `words`.
func _draw_waiting(drawing: BuildingLayout.Piece, words: String) -> void:
	var lines := words.split("\n")
	var wide := 0.0
	for line in lines:
		wide = maxf(wide, IconText.width(line, _number, TICKET_FONT))
	var r: Rect2 = _place.call(drawing.origin)
	for cell in drawing.cells():
		if cell.y == drawing.origin.y:
			r = r.merge(_place.call(cell))
	var tape := Rect2(Vector2.ZERO, Vector2(wide + 16.0 + WAITS, TICKET_LINE * lines.size() + 6.0))
	tape.position = Vector2(r.get_center().x - tape.size.x / 2.0, r.end.y - tape.size.y - 2.0)
	Ink.paper(_on, tape, U.tape_color)
	for k in 2:   # held up
		_on.draw_rect(Rect2(tape.position.x + 10.0 + k * 8.0, tape.get_center().y - 8.0, 5.0, 16.0), U.ink)
	for k in lines.size():
		IconText.draw(_on, tape.position + Vector2(8.0 + WAITS, 3.0 + TICKET_LINE * (k + 0.5) + TICKET_FONT * 0.36), lines[k], _number, TICKET_FONT, U.ink)


## Would a click on the one under the hand, which is only remembered, have it built.
func is_taking() -> bool:
	return hot != null and not on_eraser and pencil.is_old(hot)


## Would a click on the one under the hand put it first.
func is_choosing() -> bool:
	return hot != null and not on_eraser and pencil.place_of(hot) >= 0 \
			and (pencil.next().drawing != hot or pencil.is_asking(pencil.next()))


func _sum(plan: Pencil.Plan) -> String:
	var cost := pencil.price(plan)
	return "%d{paper}" % roundi(cost.y) if pencil.wait(plan).for_paper else "$%d" % roundi(cost.x)


## Does a ticket with `words` leave `free` pixels of the room beside it.
func _has_room(drawing: BuildingLayout.Piece, words: String, free: float) -> bool:
	var last: Rect2 = _place.call(drawing.origin + top_places(drawing.kind)[1])
	return ticket_rect(drawing).position.x + _ticket_wide(words) <= last.end.x - free


func _ticket_wide(words: String) -> float:
	return maxf(IconText.width(words, _number, TICKET_FONT) + 14.0, settings.ticket_size.x)


## The first and the last place of the highest floor of `kind`.
static func top_places(kind: RoomKind) -> Array[Vector2i]:
	var first := kind.cells[0]
	var last := first
	for c in kind.cells:
		if c.y > first.y or c.y == first.y and c.x < first.x:
			first = c
		if c.y > last.y or c.y == last.y and c.x > last.x:
			last = c
	return [first, last]


## How much of the top of a picture of the shape `part` doesn't show in the place `r`: in the cellar
## the ceiling is lower, and what stands in a room is as large as anywhere.
static func lowered(r: Rect2, part: Vector2) -> float:
	var low := 1.0 - r.size.y * part.x / (part.y * r.size.x)
	return low if low > 0.05 else 0.0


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
		var low := lowered(_place.call(drawing.origin + c), part)
		_on.draw_texture_rect_region(picture, r, Rect2(part * Vector2(c.x, box.y - 1 - c.y + low), part * Vector2(1.0, left * (1.0 - low))))


## One line of pencil round the whole room, whatever its shape.
func _draw_edge(drawing: BuildingLayout.Piece, wide: float) -> void:
	var cells := drawing.cells()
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
	var ends := top_places(drawing.kind)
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


## Yellow on the one that `is_next`.
func _draw_ticket(drawing: BuildingLayout.Piece, words: String, is_next: bool, fallen: float) -> void:
	var r := ticket_rect(drawing)
	var lines := words.split("\n")
	var paper := Rect2(-r.size / 2.0, Vector2(_ticket_wide(lines[-1]), r.size.y + TICKET_LINE * (lines.size() - 1)))
	var seen := 1.0 - fallen / settings.rise_drop
	_on.draw_set_transform(r.get_center() + Vector2(0.0, fallen), deg_to_rad(settings.ticket_degrees + fallen * 0.5))
	_on.draw_rect(Rect2(paper.position + Vector2(1.5, 2.5), paper.size), Color(settings.shadow, settings.shadow.a * seen))
	_on.draw_rect(paper, Color(U.yellow if is_next else Color.WHITE, seen))
	if is_next:
		_on.draw_rect(paper, U.ink, false, 1.5)
	for k in lines.size():
		var x := paper.get_center().x - IconText.width(lines[k], _number, TICKET_FONT) / 2.0 if k > 0 or lines.size() == 1 else paper.position.x + 7.0
		IconText.draw(_on, Vector2(x, TICKET_FONT * 0.36 + TICKET_LINE * k), lines[k], _number, TICKET_FONT, Color(U.ink, seen))
	_on.draw_set_transform(Vector2.ZERO)


func _draw_rising(state: Array) -> void:
	var drawing: BuildingLayout.Piece = state[0]
	var far: float = state[1]
	_draw_picture(drawing, far)
	var fallen := far * far * settings.rise_drop
	_draw_tapes(drawing, fallen)
	if far < settings.rise_ticket:
		var gone := far / settings.rise_ticket
		_draw_ticket(drawing, settings.ticket_paid, false, gone * gone * settings.rise_drop)
