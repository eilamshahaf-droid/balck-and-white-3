class_name DollhouseView
extends Control
## The house in the room editor: one building of yours with its front off, a room in
## every opening (RoomPictures), the staircase climbing through it and its people as
## clothes pegs. Under every floor runs its edge, a strip of pale wood with the names of the
## rooms and what they give; under the hand it is yellow and says more. A place with no room
## of its own is bare walls and a floor, never a hole. A picked room hangs over it, at the nearest place it fits; one just placed
## has a tick, and the next waits until the hand has left it. Rooms in the line for their money are drawn in pencil
## (DraftPainter). Draws and says what is where; RoomEditor does the rest.

const U: UiSettings = preload("res://data/ui.tres")
const SHRINE: ShrineSettings = preload("res://data/shrine.tres")

var settings: DollhouseSettings
var rooms: Rooms
var economy: Economy
var pictures: RoomPictures
var pencil: Pencil
## Who may wait in the cellar (CellarGuest).
var favour: Favour
var shrine: Shrine
var population: Population
## What lies over the house, as a Rect2 in this control's pixels.
var papers_over := func() -> Rect2: return Rect2()
## Where the two ways through City Hall's seal lie beside the house, in this control's own pixels; empty for under its floor.
var beside := Rect2()
## Where everything of the house is.
var shape := HouseShape.new(self)
## The floor it could still have, on its roof.
var next_floor := NextFloor.new()

## The building on show, or -1.
var index := -1:
	set(now):
		index = now
		shape.index = now
		_words.index = now
## The place under the hand, or (-1, -1).
var hover := Vector2i(-1, -1)
## The room in the hand, if any.
var ghost: RoomKind:
	set(now):
		ghost = now
		_words.ghost = now

## Where the corner of the room in the hand would go with a click now, and the rooms it would
## take the place of.
var aim := Vector2i.ZERO
var leaving: Array[BuildingLayout.Piece] = []
## The rooms a wish speaks of (WishNote): a ring round their names.
var ringed: Array[BuildingLayout.Piece] = []:
	set(now):
		if now != ringed:
			ringed = now.duplicate()
			queue_redraw()
## Rooms that are out of the house just now, on their way to the table or back (TablePhotos).
var away: Array[BuildingLayout.Piece] = []:
	set(now):
		if now != away:
			away = now
			queue_redraw()

## The plan of another house this empty one is shown with, or null.
var plan: HousePlan:
	set(now):
		if now != plan:
			plan = now
			queue_redraw()

var _words := RoomWords.new()
var _strips := FloorStrips.new(self)
var _notes: HouseNotes
var _names := PeopleNames.new(self)
var _drafts: DraftPainter
var _cellar: CellarPainter
var _mark: TakeOutMark
var _seal: SealPainter
var _is_up := false
var _spot := Vector2.ZERO   # the hand, in places from the house's bottom left corner
var _origins: Array[Vector2i] = []   # where the corner of the room in the hand could go
var _fresh: BuildingLayout.Piece   # the room just placed, while the hand is still on it
var _fresh_at := Vector2.ZERO      # a drawing: where the hand was
var _next_at := Vector2.ZERO        # and where the pointer is meanwhile
var _tick_left := 0.0
var _rest_left := 0.0   # seconds a drawing just put down still takes no click
var _open := {}   # places the room in the hand could cover (used as a set)
var _swaps := {}   # and those it could take from other rooms
var _shaking := 0.0   # 1 when a click was refused, back to 0: the reason shakes
var _tenants := PegPeople.Manner.new()   # what they are doing
var _doing: Tween
var _speaker: BuildingLayout.Piece   # whose words stand over their room

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	shape.settings = settings
	shape.rooms = rooms
	_words.settings = settings
	_words.rooms = rooms
	_words.economy = economy
	_words.shrine = shrine
	_strips.settings = settings
	_strips.shape = shape
	_strips.words = _words
	_strips.rooms = rooms
	_strips.pencil = pencil
	_strips.head = _head
	_strips.number = _number
	_notes = HouseNotes.new(self, settings)
	_notes.shape = shape
	_notes.rooms = rooms
	_notes.body = _body
	_notes.pen = get_theme_font(&"font", &"Handwriting")
	_names.rooms = rooms
	_names.population = population
	_names.head = _head
	_names.body = _body
	pictures.taken.connect(func(_id: StringName) -> void: queue_redraw())
	resized.connect(queue_redraw)
	_drafts = DraftPainter.new(self, shape.rect, shape.slot, _number, _head)
	_mark = TakeOutMark.new(self, shape.rect)
	_mark.settings = settings
	_mark.words = _words.back_of
	_cellar = CellarPainter.new(self, shape.rect)
	_cellar.settings = settings
	_cellar.rooms = rooms
	_cellar.head = _head
	_cellar.number = _number
	_cellar.guest.favour = favour
	_cellar.guest.head = _head
	_cellar.guest.words = get_theme_font(&"font", &"Label")
	_cellar.guest.rooms = rooms
	_seal = SealPainter.new(self, shape.slot, shape.rect)
	_seal.beside = func() -> Rect2: return beside
	_seal.rooms = rooms
	_seal.pictures = pictures
	_seal.head = _head
	_seal.body = _body
	_seal.number = _number
	rooms.seals.opened.connect(_seal.come_off)
	_drafts.settings = settings
	_drafts.pencil = pencil
	_drafts.drawings = PencilPictures.new(settings, pictures)
	_drafts.drawings.drawn.connect(queue_redraw)
	add_child(_drafts.drawings)
	next_floor.settings = settings
	next_floor.rooms = rooms
	next_floor.economy = economy
	next_floor.mouse_entered.connect(point_to.bind(Vector2(-1.0, -1.0)))
	add_child(next_floor)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(false)


func _process(delta: float) -> void:
	_tick_left -= delta
	_rest_left -= delta
	if _rest_left <= 0.0 and _fresh and rooms.layout_of(index).drawings.has(_fresh):
		_fresh = null
		point_to(_next_at)
	if _tick_left <= 0.0 and _rest_left <= 0.0:
		set_process(false)
		queue_redraw()


## `piece` was fitted in under the hand: tick it.
func tick(piece: BuildingLayout.Piece) -> void:
	_fresh = piece
	_tick_left = settings.placed_seconds
	set_process(true)
	queue_redraw()


## `drawing` was pencilled in under the hand: for a moment a click there does nothing more.
func rest_on(drawing: BuildingLayout.Piece) -> void:
	_fresh = drawing
	_fresh_at = _next_at
	_rest_left = settings.fresh_seconds
	set_process(true)
	queue_redraw()


## `drawing` was paid for and is `piece` now.
func rise(piece: BuildingLayout.Piece, drawing: BuildingLayout.Piece) -> void:
	_drafts.rise(piece, drawing)
	if _fresh == drawing:
		_fresh = piece


## The pencilled room under the hand, or null.
func draft_under() -> BuildingLayout.Piece:
	return _drafts.hot


## The room whose tag "× $90 back" the hand is on (TakeOutMark), or null.
func taking_out() -> BuildingLayout.Piece:
	return _mark.piece if _mark.hot and ghost == null else null


## The room under the empty hand if it can be taken out, or null.
func _could_go() -> BuildingLayout.Piece:
	if ghost or plan or _fresh or hover.x < 0 or _drafts.hot or _seal.hot != SealPainter.On.NOTHING:
		return null
	var piece := rooms.layout_of(index).piece_at(hover)
	return piece if piece and not piece.tenant and piece.taped <= 0.0 else null


## Is it on the eraser in its corner.
func is_on_eraser() -> bool:
	return _drafts.on_eraser


## Take the drawing of the first room before anybody asks (WarmUp).
func warm_up(kind: RoomKind) -> void:
	_drafts.drawings.picture(kind)


## What tearing the paper off would make City Hall do from then on.
func warn_of_tearing(words: String) -> void:
	if _seal.warn != words:
		_seal.warn = words
		queue_redraw()


## Where those two would lie.
func ways_wanted() -> Rect2:
	return _seal.wanted(index)


## What of City Hall's paper is under the hand.
func seal_under() -> SealPainter.On:
	return _seal.hot


## The hand takes hold of the paper at `at`.
func take_paper(at: Vector2) -> void:
	_seal.take(at)


func is_pulling() -> bool:
	return _seal.is_held()


## It pulls the paper to `at`; true once that tears it.
func pull_paper(at: Vector2) -> bool:
	return _seal.pull_to(index, at)


## It let go of the paper before it tore.
func let_go_of_paper() -> void:
	_seal.let_go()


## Would a click pencil the room in the hand in, for want of money.
func would_draw() -> bool:
	return ghost != null and leaving.is_empty() and rooms.is_too_dear(ghost) and hover.x >= 0 \
			and draft_under() == null and pencil.why_not(index, ghost, aim) == ""


## A click was refused: shake the note that says why.
func shake() -> void:
	create_tween().tween_method(func(left: float) -> void:
		_shaking = left
		queue_redraw(), 1.0, 0.0, settings.shake_seconds)


## A floor more came down on it: the house gives way and springs back.
func give_way() -> void:
	pivot_offset = Vector2(size.x / 2.0, shape.house().end.y)
	create_tween().tween_method(func(far: float) -> void:
		scale.y = 1.0 - settings.next_floor_squash * sin(far * TAU * 1.5) * (1.0 - far), 0.0, 1.0,
			settings.next_floor_seconds)


## The tenants who stay wave.
func wave() -> void:
	_stand_still()
	_doing = create_tween()
	_add_wave()


func _add_wave() -> void:
	_doing.tween_method(func(far: float) -> void:
		_tenants.wave = far
		queue_redraw(), 0.0, 1.0, settings.wave_seconds)


func _stand_still() -> void:
	if _doing:
		_doing.kill()
	_speaker = null
	_tenants.wave = 0.0
	_tenants.away = 0.0
	_tenants.one = false


## The first time in a house that asked you in: its people turn round, one of them waves, and
## what they have to say stands over them a while.
func _meet(host: BuildingLayout.Piece) -> void:
	host.greeted = true
	_stand_still()
	_tenants.away = 1.0
	_tenants.one = true
	_doing = create_tween()
	_doing.tween_interval(settings.back_seconds)
	_doing.tween_method(func(left: float) -> void:
		_tenants.away = left
		queue_redraw(), 1.0, 0.0, settings.turn_seconds)
	_doing.tween_callback(func() -> void: _speaker = host)
	_add_wave()
	_doing.tween_interval(settings.greet_seconds - settings.wave_seconds)
	_doing.tween_callback(func() -> void:
		_speaker = null
		queue_redraw())


## The planner was opened on this house: what waves waves, what swings swings.
func greet() -> void:
	var hosts := rooms.layout_of(index).pieces.filter(func(p: BuildingLayout.Piece) -> bool:
		return p.tenant and not p.greeted and rooms.tenant_of(index).has_sign())
	if hosts.is_empty():
		wave()
	else:
		_meet(hosts[0])
	shape.slid = 0.0
	_is_up = false
	if rooms.layout_of(index).cellar > 0:
		_cellar.swing()
		_show_cellar()


## The chalk room under the empty hand (CellarPainter), or null.
func chalk_under() -> RoomKind:
	return _cellar.chalk_at(index, hover) if ghost == null and not guest_under() and plan == null and hover.x >= 0 \
			and hover.y < 0 else null


## Where only the top of the cellar shows: slide the house `up` to see all of it, or back. True when
## it moves.
func slide(up: bool) -> bool:
	if up == _is_up or up and not shape.is_peeking():
		return false
	_is_up = up
	var move := create_tween()
	move.tween_method(func(far: float) -> void:
		shape.slid = far
		queue_redraw(), shape.slid, float(up), settings.cellar_slide).set_trans(Tween.TRANS_SINE)
	move.tween_callback(func() -> void:
		point_to(get_local_mouse_position())
		_show_cellar())
	return true


## Who waits in the cellar (CellarGuest) knows whether he can be seen.
func _show_cellar() -> void:
	_cellar.guest.show(index, _is_up or not shape.is_peeking())


## Is the empty hand on the man who waits there.
func guest_under() -> bool:
	return _cellar.guest.is_hot and ghost == null and plan == null


## Of a house that slides nothing is drawn past the view, but for the pale floor over its edge at
## the top, and with the house up the strip under a room at the bottom. (`clip_contents` would keep the
## hand off that floor too.)
func _open_edges() -> void:
	var clips := shape.is_peeking()
	var over := settings.next_floor * (1.0 - shape.slid)
	RenderingServer.canvas_item_set_clip(get_canvas_item(), clips)
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), clips,
			Rect2(-size.x, -over, size.x * 3.0, size.y + over + settings.strip_height * shape.slid))


## The hand is at screen point `at` now; true when that changes what is shown.
func point_to(at: Vector2) -> bool:
	var before := hover
	var aimed := aim
	_next_at = at
	hover = shape.cell_at(at)
	if hover.x >= 0:
		var corner := shape.rect(hover)
		_spot = Vector2(hover) + Vector2(at.x - corner.position.x, corner.end.y - at.y) / corner.size
		_take_aim()
	if _fresh and (not _fresh.cells().has(hover) or rooms.layout_of(index).drawings.has(_fresh)
			and at.distance_to(_fresh_at) > settings.fresh_reach and _drafts.is_eraser(_fresh, at)):   # it went for the eraser
		_fresh = null
	elif _fresh and ghost:
		queue_redraw()
	var is_put_by := hover.y < 0 and _cellar.guest.is_alone(index)
	var is_new := _drafts.point_to(null if _fresh or hover.x < 0 or is_put_by else _drawn_at(hover), at)
	is_new = _seal.point_to(index, at) or is_new
	is_new = _cellar.guest.point_to(index, at) or is_new
	is_new = _mark.point_to(_could_go(), at) or is_new
	is_new = _names.point_to(at, ghost != null or _mark.hot or plan != null or _speaker != null or _seal.hot != SealPainter.On.NOTHING) or is_new
	if hover == before and aim == aimed and not is_new:
		return false
	queue_redraw()
	return true


## The drawing at `cell`; one that is only remembered is out of the way of a room in the hand.
func _drawn_at(cell: Vector2i) -> BuildingLayout.Piece:
	var layout := rooms.layout_of(index)
	var drawing := layout.drawing_at(cell)
	return drawing if drawing or ghost else layout.remembered_at(cell)


## The rooms that a click would take the place of now; none when it can't.
func going() -> Array[BuildingLayout.Piece]:
	if ghost == null or hover.x < 0 or _fresh or leaving.is_empty() or draft_under() \
			or rooms.why_not_swap(index, ghost, aim) != "":
		return []
	return leaving


## The hand has not left the room it has just placed, or drew one a moment ago: another click there does nothing, and the
## next one of its kind hangs beside the pointer (_draw_next).
func is_resting() -> bool:
	return _fresh != null


## The hand is off the room it has just placed: it took another one.
func stir() -> void:
	_fresh = null


## Look again for the places the room in the hand could go.
func find_open() -> void:
	_open.clear()
	_swaps.clear()
	_origins.clear()
	leaving = []
	if _drafts.hot and _drawn_at(_drafts.hot.cells()[0]) != _drafts.hot:
		_drafts.hot = null   # it was built meanwhile, or the hand took a room
	_mark.point_to(_could_go(), _next_at)
	queue_redraw()
	if ghost == null:
		return
	var layout := rooms.layout_of(index)
	for y: int in layout.storeys():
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


## The pull of the house with `kind` in it; where it only goes in another's place, without that one, in the best of those places.
func points_there(kind: RoomKind) -> float:
	if not _origins.is_empty():
		return economy.plan(index, kind).points
	var best := -INF
	for origin in rooms.swaps(index, kind):
		best = maxf(best, economy.plan(index, kind, rooms.layout_of(index).touched(kind, origin)).points)
	return best if best > -INF else economy.plan(index).points


## Where the room in the hand goes from here. It is held by its lowest place, which may not
## be in its corner; where it doesn't fit like that it goes to the nearest place it does fit
## that covers the hand, or else one place beside it. Well inside a room that stands here it
## would take that room's place instead, and that of as few others as can be.
func _take_aim() -> void:
	leaving = []
	if ghost == null:
		return
	var layout := rooms.layout_of(index)
	aim = hover - ghost.cells[0]
	if hover.y < 0 and ghost.cellar:
		aim.y = mini(aim.y, -RoomPictures.box_of(ghost).y)   # not through the street
	if _origins.has(aim) or hover.y < 0 and not ghost.cellar:   # that says why
		return
	var held := aim
	var on_room := layout.piece_at(hover) != null
	var reach := settings.swap_edge if on_room else 1.0
	var least := INF
	for origin in _origins:
		if BuildingLayout.is_below(ghost, origin) != (hover.y < 0):
			continue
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
		var there := layout.touched(ghost, origin)
		var far := there.size() * 10.0 + (origin - held).length()
		if ghost.cells.has(hover - origin) and far < least:   # only the room under the hand itself
			least = far
			aim = origin
			leaving = there
	if leaving.is_empty():   # what stands here stays: say so
		leaving = layout.touched(ghost, aim)


func _draw() -> void:
	if index < 0 or not rooms.districts.plans(index):
		return
	shape.hold()
	_draw_house()
	shape.let_go()


func _draw_house() -> void:
	var layout := plan.layout if plan else rooms.layout_of(index)
	_open_edges()
	_draw_shell(layout)
	if rooms.layout_of(index).cellar > 0:
		_cellar.draw(index, shape.cellar_rect(), chalk_under())
	for y in layout.rows:
		for x in layout.columns:
			var cell := Vector2i(x, y)
			if layout.is_stairs(cell):
				_draw_stairs(shape.rect(cell), y)
			elif layout.piece_at(cell) == null or away.has(layout.piece_at(cell)):
				_draw_bare(cell)
			_outline(cell, [cell])
	for piece in layout.pieces:
		if not away.has(piece):
			_draw_room(piece)
	_drafts.is_cellar_rolled = _cellar.guest.is_alone(index)
	_drafts.draw_pictures(layout)
	if ghost and (_fresh or draft_under() == null):
		_dim_closed(layout)
	_draw_people(layout)
	_draw_tapes(layout)
	_draw_shut(layout)
	_strips.draw(layout, away)
	for piece in ringed:
		if layout.pieces.has(piece) and not away.has(piece) and plan == null:
			_strips.ring(piece)
	_drafts.draw_tickets(layout)
	_seal.draw(index, plan != null)
	if plan:
		_draw_blocked()
	elif _fresh and ghost:
		_draw_open()
		_draw_next()
	elif draft_under():
		_draw_draft_hover(draft_under())
	elif _seal.hot != SealPainter.On.NOTHING:
		if ghost:
			_draw_open()
	elif _fresh == null and ghost:
		_draw_ghost(layout)
	elif _fresh == null and hover.x >= 0:
		_draw_hover(layout)
		_mark.draw()
		_names.draw(papers_over.call())
	if _speaker and ghost == null:
		_notes.answer(_speaker)
	if _fresh and _tick_left > 0.0:
		draw_texture_rect(settings.placed_texture, Rect2(shape.box(_fresh.cells()).get_center()
				- Vector2.ONE * settings.placed_size / 2.0, Vector2.ONE * settings.placed_size), false)


# --- The house ---

func _draw_shell(layout: BuildingLayout) -> void:
	var house := shape.house()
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
	next_floor.stand_on(index, Rect2(frame.position.x, top.position.y, frame.size.x, 0.0))
	for y in layout.rows:
		var at := Vector2(frame.position.x - settings.number_radius - 8.0,
				shape.slot(Vector2i(0, y)).get_center().y)
		var wanted := y == 0 and ghost != null and ghost.ground == RoomKind.Ground.ON
		FloorNumber.draw(self, at, str(y + 1), settings.number_radius, U.yellow if wanted else settings.slab, _head)
	if rooms.layout_of(index).cellar > 0:
		FloorNumber.draw(self, Vector2(frame.position.x - settings.number_radius - 8.0, shape.cellar_rect().get_center().y),
				settings.cellar_mark, settings.number_radius, settings.cellar_mark_paper, _head, settings.slab)


## A free place: a wall, its skirting and the floor.
func _draw_bare(cell: Vector2i) -> void:
	var r := shape.rect(cell)
	# Every second one from the other side, so they don't look like a pattern.
	if (cell.x + cell.y) % 2 == 1:
		r = Rect2(r.position, Vector2(-r.size.x, r.size.y))
	var picture := settings.bare_picture(cell)
	var whole := picture.get_size()   # drawn for a high floor: the wall loses its top
	var part := whole.x * r.size.y / absf(r.size.x)
	draw_texture_rect_region(picture, r, Rect2(0.0, whole.y - part, whole.x, part))
	if not _is_lit(cell):
		draw_rect(shape.rect(cell), settings.first_people_pale)


## The bare places are pale, people and all, for there are many of them; not the one under
## the empty hand.
func _is_lit(cell: Vector2i) -> bool:
	return cell == hover and ghost == null


## One flight of the staircase, a photograph like the rooms; the flight above goes back the
## other way.
func _draw_stairs(r: Rect2, level: int) -> void:
	draw_rect(r, settings.stairs_wall)
	var picture := pictures.stairs(level)
	if picture == null:
		return
	if level % 2 == 1:
		r = Rect2(r.position, Vector2(-r.size.x, r.size.y))
	draw_texture_rect(picture, r, false, Color(1.0, 1.0, 1.0, settings.stairs_alpha))


func _draw_room(piece: BuildingLayout.Piece) -> void:
	var cells := piece.cells()
	var picture := pictures.of_piece(piece)
	if picture:   # floor by floor, for the edges between them
		var box := RoomPictures.box_of(piece.kind)
		var high := picture.get_size().y / box.y
		for y in box.y:
			var r := shape.rect(piece.origin + Vector2i(0, y))
			r.size.x *= box.x
			var low := DraftPainter.lowered(r, Vector2(picture.get_size().x, high))
			draw_texture_rect_region(picture, r, Rect2(0.0, (box.y - 1 - y + low) * high, picture.get_size().x, high * (1.0 - low)))
	if piece.kind.id == RoomPictures.SHRINE and shrine.yawns() > 0:
		_draw_yawn(piece)
	for cell in cells:
		if picture == null:
			_draw_unseen(shape.rect(cell), piece.kind.color)
		if not piece.runs():
			draw_rect(shape.rect(cell), settings.closed_shade)
	for cell in cells:
		_outline(cell, cells, settings.slab_width / 2.0 + settings.edge_width / 2.0, settings.edge_width,
				piece.kind.color)
	for cell in cells:
		_outline(cell, cells)


## One place of a room whose picture is still being taken: sketched, so that nobody takes it for finished.
func _draw_unseen(r: Rect2, color: Color) -> void:
	draw_rect(r, color.lerp(settings.slab, 0.7))
	var pencil_line := Color(color.darkened(0.35), 0.6)
	var foot := r.position.y + r.size.y * 0.86
	draw_line(Vector2(r.position.x, foot), Vector2(r.end.x, foot), pencil_line, 2.0, true)
	var x := r.position.x + Ink.HATCH
	while x < r.end.x - r.size.y * 0.1:
		draw_line(Vector2(x, r.end.y - 3.0), Vector2(x + r.size.y * 0.1, foot + 2.0), pencil_line, 1.5, true)
		x += Ink.HATCH * 1.6


## A yawn lies in the statue's open hand.
func _draw_yawn(piece: BuildingLayout.Piece) -> void:
	var box := RoomPictures.box_of(piece.kind)
	var r := shape.rect(piece.origin + Vector2i(0, box.y - 1)).merge(shape.rect(piece.origin + Vector2i(box.x - 1, 0)))
	var wide := r.size.x * SHRINE.yawn_in_room.z
	draw_texture_rect(SHRINE.yawn, Rect2(r.position + r.size * Vector2(SHRINE.yawn_in_room.x, SHRINE.yawn_in_room.y)
			- Vector2.ONE * wide / 2.0, Vector2.ONE * wide), false)


## A line on every side of `cell` where its room ends, `inside` pixels in: the white card
## between the rooms, when nothing else is said.
func _outline(cell: Vector2i, cells: Array[Vector2i], inside := 0.0, width := settings.slab_width,
		color := settings.slab) -> void:
	var r := shape.rect(cell)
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


## City Hall's tape over the room it shut.
func _draw_tapes(layout: BuildingLayout) -> void:
	for piece in layout.pieces:
		if piece.taped > 0.0 and not away.has(piece):
			var places := RoomTape.cells_of(piece.kind)
			var r := shape.rect(piece.origin + places.position).merge(shape.rect(piece.origin + places.end - Vector2i.ONE))
			TapePrint.cross(self, r, shape.bay().y * settings.tape_wide)


## The card on the door of every shop that waits for its licence: until when.
func _draw_shut(layout: BuildingLayout) -> void:
	if not rooms.districts.is_unlicensed(index):
		return
	for piece in layout.pieces:
		var row := FloorStrips.name_row(piece.kind)
		if piece.kind.seats() > 0 and not away.has(piece):
			var from := piece.origin + Vector2i(row.x, row.y)
			_notes.hang_shut(shape.rect(from).merge(shape.rect(from + Vector2i(row.z - 1, 0))))


## Who lives in the homes and works in the rest, as clothes pegs, and dashed whoever is
## still missing.
func _draw_people(layout: BuildingLayout) -> void:
	_names.begin(index)
	for piece in layout.pieces:
		if not away.has(piece) and not _drafts.is_rising(piece) and piece.taped <= 0.0:
			var feet := PegPeople.draw_room(self, piece, shape.place_of_people, settings, pictures.people_of(piece.kind), _tenants)
			_names.stand(piece, feet, PegPeople.seats_of(piece), settings.peg_width)
	_draw_first_people(layout)


## Who lives in the places with no room: on a crate, two in each.
func _draw_first_people(layout: BuildingLayout) -> void:
	var all := economy.sum_of(index).plain
	var left := all
	for y in layout.rows:
		for x in layout.columns:
			var cell := Vector2i(x, y)
			if left <= 0 or not layout.is_free(cell) or layout.remembered_at(cell):   # they would look like its workmen
				continue
			var here := mini(left, Economy.S.plain_per_place)
			var seats: Array[Vector2i] = []
			for k in here:
				seats.append(Vector2i(1, 1))
			var pale := Color.TRANSPARENT if _is_lit(cell) else settings.first_people_pale
			_names.sit(PegPeople.draw(self, shape.rect(cell), seats, hash(cell), settings, pale), all - left, settings.peg_width)
			left -= here
			var r := shape.rect(cell)
			var crate := r.size * settings.crate
			var box := Rect2(Vector2(r.get_center().x - crate.x / 2.0, r.end.y - settings.slab_width - crate.y), crate)
			var edge := PegPeople.toward(settings.crate_edge, pale)
			draw_rect(box, PegPeople.toward(settings.crate_wood, pale))
			draw_line(box.position + Vector2(0.0, crate.y / 2.0), Vector2(box.end.x, box.get_center().y), edge, 1.5)
			draw_rect(box, edge, false, 1.5)


# --- What the hand is about to do ---

## The places the room in the hand can't take go dark, but for the rooms it helps or could
## take the place of.
func _dim_closed(layout: BuildingLayout) -> void:
	for y: int in layout.storeys():
		for x in layout.columns:
			var cell := Vector2i(x, y)
			var piece := layout.piece_at(cell)
			if not _open.has(cell) and not _swaps.has(cell) and not (piece and (piece == _fresh or _words.helps(piece))):
				draw_rect(shape.rect(cell), settings.closed_place)


## The room in the hand as tracing paper, green round the edge where it goes and red
## where it doesn't, with the reason beside it. The places that could take it stand out
## and the rest of the house is dimmed.
func _draw_ghost(layout: BuildingLayout) -> void:
	_draw_open()
	if hover.x < 0:
		return
	var why := rooms.why_not(index, ghost, aim) if leaving.is_empty() \
			else rooms.why_not_swap(index, ghost, aim)
	var in_pencil := would_draw()
	if in_pencil:
		why = ""
	elif why != "" and leaving.is_empty() and rooms.why_not_stand(index, ghost, aim) == "":
		why = pencil.why_not_wait()   # not for want of money, but the line is full
	var cells: Array[Vector2i] = []
	for c in ghost.cells:
		var cell := aim + c
		if Rect2i(0, -layout.cellar, layout.columns, layout.rows + layout.cellar).has_point(cell):
			cells.append(cell)
	if not leaving.is_empty() and rooms.is_swap_too_dear(index, ghost, aim):
		why = settings.swap_short % why
	var stay := leaving.filter(func(p: BuildingLayout.Piece) -> bool:
		return p.kind == ghost or rooms.why_not_leave(index, p) != "")
	if why == "" and (leaving.is_empty() or away == leaving):   # as it would stand
		var there := BuildingLayout.Piece.new()
		there.kind = ghost
		there.origin = aim
		_draw_room(there)
		PegPeople.draw_room(self, there, shape.place_of_people, settings, pictures.people_of(ghost))
	elif why != "" and stay.is_empty():
		for cell in cells:
			draw_rect(shape.rect(cell), settings.tracing)
	if stay.is_empty():
		_notes.trace(cells, U.good if why == "" else U.red)
	for piece: BuildingLayout.Piece in stay:   # who refuses, not what is in the hand
		_notes.trace(piece.cells(), U.red)
	if why != "":
		var about := shape.box(cells)
		about.position.x += sin(_shaking * TAU * 3.0) * _shaking * settings.shake_px
		for piece: BuildingLayout.Piece in stay:
			if piece.tenant:
				_notes.answer(piece, about.position.x - shape.box(cells).position.x)
				return
		_notes.say(about, ["%s: %s" % [ghost.title, why]])
		return
	if in_pencil:
		var there := BuildingLayout.Piece.new()
		there.kind = ghost
		there.origin = aim
		_drafts.draw_ghost_ticket(there)
	_notes.offer(shape.box(cells), _offer(in_pencil), not in_pencil)
	var warning := economy.words.warning_for(index, ghost, leaving)
	if hover.y == 0 and aim.y > 0 and ghost.ground == RoomKind.Ground.OFF:   # it stands over the hand
		_notes.say(shape.box(cells), [settings.off_ground])
	if warning == "":
		warning = economy.words.makes_line(index, ghost) if leaving.is_empty() else economy.words.swap_line(index, ghost, leaving)
	_strips.draw_hot(ghost, aim, ghost.title, warning)


## What a click with the room in the hand would do.
func _offer(in_pencil: bool) -> String:
	if in_pencil:
		return "{pencil} " + settings.draw_words
	var back := rooms.backs(leaving)
	var money := roundi(rooms.money_of(ghost) - back.x)
	var paper := roundi(rooms.paperwork_of(ghost) - back.y)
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
func _draw_open() -> void:
	for cell: Vector2i in _open:
		draw_rect(shape.rect(cell).grow(-settings.slab_width / 2.0 - settings.open_width / 2.0), U.good,
				false, settings.open_width)


## The room in the hand, while the hand is still on the one it has just placed: it is there to
## be placed again.
func _draw_next() -> void:
	var box := Vector2(RoomPictures.box_of(ghost))
	var r := Rect2(_next_at + settings.next_beside, shape.bay() * box * settings.next_scale)
	var tint := Color(1.0, 1.0, 1.0, settings.next_alpha)
	var picture := pictures.picture(ghost)
	if picture:
		draw_texture_rect(picture, r, false, tint)
	else:
		for c in ghost.cells:
			var place := r.size / box
			draw_rect(Rect2(r.position + Vector2(c.x, box.y - 1.0 - c.y) * place, place), ghost.color * tint)
	draw_rect(r, Color(U.good, settings.next_alpha), false, settings.open_width)


## What the staircase, or somebody who lived here before, is in the way of: crossed out.
func _draw_blocked() -> void:
	for cell in plan.crossed():
		if plan.layout.is_stairs(cell):
			_strips.write(shape.strip_rect(cell, 1), settings.plan_stairs, "", false)
		draw_rect(shape.rect(cell), settings.closed_place)
		_notes.trace([cell], U.ink)
		var r := shape.rect(cell).grow(-settings.blocked_inset)
		draw_line(r.position, r.end, U.ink, 3.0, true)
		draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), U.ink, 3.0, true)


## The hand is on a pencilled room: what a click does.
func _draw_draft_hover(draft: BuildingLayout.Piece) -> void:
	_notes.trace(draft.cells(), U.yellow)
	_strips.draw_hot(draft.kind, draft.origin, draft.kind.title,
			settings.eraser_hint if _drafts.on_eraser else economy.words.makes_line(index, draft.kind))
	if _drafts.is_taking():
		_notes.say(shape.box(draft.cells()), [settings.ticket_take])
	elif _drafts.is_choosing():
		_notes.say(shape.box(draft.cells()), [settings.ticket_still if pencil.is_asking(pencil.line[pencil.place_of(draft)]) else settings.ticket_choose])


## What the hand is on: the room's name and work, or what taking it out gives back.
func _draw_hover(layout: BuildingLayout) -> void:
	var piece := layout.piece_at(hover)
	if piece == null:
		var chalk := chalk_under()
		if chalk and rooms.is_locked(chalk):
			_notes.say(shape.box(chalk.cells_at(rooms.settings.cellar_chalk[chalk.id])), [chalk.locked_words])
		if hover.y >= 0 and layout.is_free(hover):
			_strips.draw_hot_at(shape.strip_rect(hover, 1), settings.first_people, "")
		return
	_notes.trace(piece.cells(), U.yellow)
	if _mark.hot:
		_strips.draw_hot(piece.kind, piece.origin, _words.name_of(piece), settings.take_out_words)
		return
	var parts := PackedStringArray()
	if not piece.open:
		var why := rooms.why_not_reopen(piece)
		parts.append("Click to open it again" if why == "" else "Closed: %s" % why)
	elif piece.taped > 0.0:
		parts.append(settings.tape_hint)
	else:
		var trouble := _words.trouble_of(piece)
		parts.append(trouble if trouble != "" else _words.work_of(piece))
	_strips.draw_hot(piece.kind, piece.origin, _words.name_of(piece), "  ".join(parts))
