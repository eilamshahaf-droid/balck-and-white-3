class_name HandPainter
extends RefCounted
## Draws over the house what the hand is about to do in it: where the room it holds could go and would stand, why
## it can't, and what a click on what is under it does.

const U: UiSettings = preload("res://data/ui.tres")

var settings: DollhouseSettings
var shape: HouseShape
var rooms: Rooms
var economy: Economy
var pencil: Pencil
var pictures: RoomPictures
var house: HousePainter
var places: PlaceFinder
var words: RoomWords
var strips: FloorStrips
var notes: HouseNotes
var drafts: DraftPainter
var mark: TakeOutMark
## 1 when a click was refused, back to 0: the reason shakes.
var shaking := 0.0

var _on: DollhouseView


func _init(on: DollhouseView) -> void:
	_on = on


## The places the room in the hand can't take go dark, but for the rooms it helps or could
## take the place of.
func dim_closed(layout: BuildingLayout) -> void:
	for y: int in layout.storeys():
		for x in layout.columns:
			var cell := Vector2i(x, y)
			var piece := layout.piece_at(cell)
			if not places.open.has(cell) and not places.swaps.has(cell) and not (piece and (piece == _on.fresh or words.helps(piece))):
				_on.draw_rect(shape.rect(cell), settings.closed_place)


## The room in the hand as tracing paper, green round the edge where it goes and red
## where it doesn't, with the reason beside it. The places that could take it stand out
## and the rest of the house is dimmed.
func draw_ghost(layout: BuildingLayout) -> void:
	draw_open()
	if _on.hover.x < 0:
		return
	var why := rooms.why_not(_on.index, _on.ghost, places.aim) if places.leaving.is_empty() \
			else rooms.why_not_swap(_on.index, _on.ghost, places.aim)
	var in_pencil := _on.would_draw()
	if in_pencil:
		why = ""
	elif why != "" and places.leaving.is_empty() and rooms.why_not_stand(_on.index, _on.ghost, places.aim) == "":
		why = pencil.why_not_wait()   # not for want of money, but the line is full
	var cells: Array[Vector2i] = []
	for c in _on.ghost.cells:
		var cell := places.aim + c
		if Rect2i(0, -layout.cellar, layout.columns, layout.rows + layout.cellar).has_point(cell):
			cells.append(cell)
	if not places.leaving.is_empty() and rooms.is_swap_too_dear(_on.index, _on.ghost, places.aim):
		why = settings.swap_short % why
	var stay := places.leaving.filter(func(p: BuildingLayout.Piece) -> bool:
		return p.kind == _on.ghost or rooms.why_not_leave(_on.index, p) != "")
	if why == "" and (places.leaving.is_empty() or _on.away == places.leaving):   # as it would stand
		var there := BuildingLayout.Piece.new()
		there.kind = _on.ghost
		there.origin = places.aim
		house.room(there)
		PegPeople.draw_room(_on, there, shape.place_of_people, settings, pictures.people_of(_on.ghost))
	elif why != "" and stay.is_empty():
		for cell in cells:
			_on.draw_rect(shape.rect(cell), settings.tracing)
	if stay.is_empty():
		notes.trace(cells, U.good if why == "" else U.red)
	for piece: BuildingLayout.Piece in stay:   # who refuses, not what is in the hand
		notes.trace(piece.cells(), U.red)
	if why != "":
		var about := shape.box(cells)
		about.position.x += sin(shaking * TAU * 3.0) * shaking * settings.shake_px
		for piece: BuildingLayout.Piece in stay:
			if piece.tenant:
				notes.answer(piece, about.position.x - shape.box(cells).position.x)
				return
		notes.say(about, ["%s: %s" % [_on.ghost.title, why]])
		return
	if in_pencil:
		var there := BuildingLayout.Piece.new()
		there.kind = _on.ghost
		there.origin = places.aim
		drafts.draw_ghost_ticket(there)
	notes.offer(shape.box(cells), _offer(in_pencil), not in_pencil)
	var warning := economy.words.warning_for(_on.index, _on.ghost, places.leaving)
	if _on.hover.y == 0 and places.aim.y > 0 and _on.ghost.ground == RoomKind.Ground.OFF:   # it stands over the hand
		notes.say(shape.box(cells), [settings.off_ground])
	if warning == "":
		warning = economy.words.makes_line(_on.index, _on.ghost) if places.leaving.is_empty() else economy.words.swap_line(_on.index, _on.ghost, places.leaving)
	strips.draw_hot(_on.ghost, places.aim, _on.ghost.title, warning)


## What a click with the room in the hand would do.
func _offer(in_pencil: bool) -> String:
	if in_pencil:
		return "{pencil} " + settings.draw_words
	var back := rooms.backs(places.leaving)
	var money := roundi(rooms.money_of(_on.ghost) - back.x)
	var paper := roundi(rooms.paperwork_of(_on.ghost) - back.y)
	if money < 0:
		return settings.buy_back % -money
	if money == 0 and paper <= 0:
		return settings.buy_given
	var sums := PackedStringArray()
	if money > 0:
		sums.append("{coin}$%d" % money)
	if paper > 0:
		sums.append("%d{paper}" % paper)
	return settings.buy_words + " ".join(sums)


## A frame round every place the room in the hand could take.
func draw_open() -> void:
	for cell: Vector2i in places.open:
		_on.draw_rect(shape.rect(cell).grow(-settings.slab_width / 2.0 - settings.open_width / 2.0), U.good,
				false, settings.open_width)


## The room in the hand, while the hand is still on the one it has just placed: it is there to
## be placed again.
func draw_next() -> void:
	var box := Vector2(RoomPictures.box_of(_on.ghost))
	var r := Rect2(_on.next_at + settings.next_beside, shape.bay() * box * settings.next_scale)
	var tint := Color(1.0, 1.0, 1.0, settings.next_alpha)
	var picture := pictures.picture(_on.ghost)
	if picture:
		_on.draw_texture_rect(picture, r, false, tint)
	else:
		for c in _on.ghost.cells:
			var place := r.size / box
			_on.draw_rect(Rect2(r.position + Vector2(c.x, box.y - 1.0 - c.y) * place, place), _on.ghost.color * tint)
	_on.draw_rect(r, Color(U.good, settings.next_alpha), false, settings.open_width)


## What the staircase, or somebody who lived here before, is in the way of: crossed out.
func draw_blocked() -> void:
	for cell in _on.plan.crossed():
		if _on.plan.layout.is_stairs(cell):
			strips.write(shape.strip_rect(cell, 1), settings.plan_stairs, "", false)
		_on.draw_rect(shape.rect(cell), settings.closed_place)
		notes.trace([cell], U.ink)
		var r := shape.rect(cell).grow(-settings.blocked_inset)
		_on.draw_line(r.position, r.end, U.ink, 3.0, true)
		_on.draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), U.ink, 3.0, true)


## The hand is on a pencilled room: what a click does.
func draw_draft_hover(draft: BuildingLayout.Piece) -> void:
	notes.trace(draft.cells(), U.yellow)
	strips.draw_hot(draft.kind, draft.origin, draft.kind.title,
			settings.eraser_hint if drafts.on_eraser else economy.words.makes_line(_on.index, draft.kind))
	if drafts.is_taking():
		notes.say(shape.box(draft.cells()), [settings.ticket_take])
	elif drafts.is_choosing():
		notes.say(shape.box(draft.cells()), [settings.ticket_still if pencil.is_asking(pencil.line[pencil.place_of(draft)]) else settings.ticket_choose])


## What the hand is on: the room's name and work, or what taking it out gives back.
func draw_hover(layout: BuildingLayout) -> void:
	var piece := layout.piece_at(_on.hover)
	if piece == null:
		var chalk := _on.chalk_under()
		if chalk and rooms.is_locked(chalk):
			notes.say(shape.box(chalk.cells_at(rooms.settings.cellar_chalk[chalk.id])), [chalk.locked_words])
		if _on.hover.y >= 0 and layout.is_free(_on.hover):
			strips.draw_hot_at(shape.strip_rect(_on.hover, 1), settings.first_people, "")
		return
	notes.trace(piece.cells(), U.yellow)
	if mark.hot:
		strips.draw_hot(piece.kind, piece.origin, words.name_of(piece), settings.take_out_words)
		return
	var parts := PackedStringArray()
	if not piece.open:
		var why := rooms.why_not_reopen(piece)
		parts.append("Click to open it again" if why == "" else "Closed: %s" % why)
	elif piece.taped > 0.0:
		parts.append(settings.tape_hint)
	else:
		var trouble := words.trouble_of(piece)
		parts.append(trouble if trouble != "" else words.work_of(piece))
	strips.draw_hot(piece.kind, piece.origin, words.name_of(piece), "  ".join(parts))
