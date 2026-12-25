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
## take the place of (PlaceFinder).
var aim: Vector2i:
	get:
		return _places.aim
var leaving: Array[BuildingLayout.Piece]:
	get:
		return _places.leaving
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

## The room just placed, or drawn, while the hand is still on it, and where the pointer is.
var fresh: BuildingLayout.Piece
var next_at := Vector2.ZERO

var _words := RoomWords.new()
var _house := HousePainter.new(self)
var _folk := HouseFolk.new(self)
var _places := PlaceFinder.new(self)
var _hand := HandPainter.new(self)
var _strips := FloorStrips.new(self)
var _notes: HouseNotes
var _names := PeopleNames.new(self)
var _drafts: DraftPainter
var _cellar: CellarPainter
var _mark: TakeOutMark
var _seal: SealPainter
var _is_up := false
var _fresh_at := Vector2.ZERO   # where the hand was as it drew the fresh one
var _tick_left := 0.0
var _rest_left := 0.0   # seconds a drawing just put down still takes no click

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
	_house.settings = settings
	_house.shape = shape
	_house.rooms = rooms
	_house.pictures = pictures
	_house.shrine = shrine
	_house.head = _head
	_places.settings = settings
	_places.rooms = rooms
	_places.economy = economy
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
	_wire_folk()
	_wire_hand()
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


func _wire_folk() -> void:
	_folk.settings = settings
	_folk.shape = shape
	_folk.rooms = rooms
	_folk.economy = economy
	_folk.pictures = pictures
	_folk.house = _house
	_folk.names = _names
	_folk.notes = _notes
	_folk.drafts = _drafts


func _wire_hand() -> void:
	_hand.settings = settings
	_hand.shape = shape
	_hand.rooms = rooms
	_hand.economy = economy
	_hand.pencil = pencil
	_hand.pictures = pictures
	_hand.house = _house
	_hand.places = _places
	_hand.words = _words
	_hand.strips = _strips
	_hand.notes = _notes
	_hand.drafts = _drafts
	_hand.mark = _mark


func _process(delta: float) -> void:
	_tick_left -= delta
	_rest_left -= delta
	if _rest_left <= 0.0 and fresh and rooms.layout_of(index).drawings.has(fresh):
		fresh = null
		point_to(next_at)
	if _tick_left <= 0.0 and _rest_left <= 0.0:
		set_process(false)
		queue_redraw()


## `piece` was fitted in under the hand: tick it.
func tick(piece: BuildingLayout.Piece) -> void:
	fresh = piece
	_tick_left = settings.placed_seconds
	set_process(true)
	queue_redraw()


## `drawing` was pencilled in under the hand: for a moment a click there does nothing more.
func rest_on(drawing: BuildingLayout.Piece) -> void:
	fresh = drawing
	_fresh_at = next_at
	_rest_left = settings.fresh_seconds
	set_process(true)
	queue_redraw()


## `drawing` was paid for and is `piece` now.
func rise(piece: BuildingLayout.Piece, drawing: BuildingLayout.Piece) -> void:
	_drafts.rise(piece, drawing)
	if fresh == drawing:
		fresh = piece


## The pencilled room under the hand, or null.
func draft_under() -> BuildingLayout.Piece:
	return _drafts.hot


## The room whose tag "× $90 back" the hand is on (TakeOutMark), or null.
func taking_out() -> BuildingLayout.Piece:
	return _mark.piece if _mark.hot and ghost == null else null


## The room under the empty hand if it can be taken out, or null.
func _could_go() -> BuildingLayout.Piece:
	if ghost or plan or fresh or hover.x < 0 or _drafts.hot or _seal.hot != SealPainter.On.NOTHING:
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
		_hand.shaking = left
		queue_redraw(), 1.0, 0.0, settings.shake_seconds)


## A floor more came down on it: the house gives way and springs back.
func give_way() -> void:
	pivot_offset = Vector2(size.x / 2.0, shape.house().end.y)
	create_tween().tween_method(func(far: float) -> void:
		scale.y = 1.0 - settings.next_floor_squash * sin(far * TAU * 1.5) * (1.0 - far), 0.0, 1.0,
			settings.next_floor_seconds)


## The tenants who stay wave.
func wave() -> void:
	_folk.wave()


## The planner was opened on this house: what waves waves, what swings swings.
func greet() -> void:
	_folk.greet()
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
	next_at = at
	hover = shape.cell_at(at)
	if hover.x >= 0:
		var corner := shape.rect(hover)
		_places.spot = Vector2(hover) + Vector2(at.x - corner.position.x, corner.end.y - at.y) / corner.size
		_places.take_aim()
	if fresh and (not fresh.cells().has(hover) or rooms.layout_of(index).drawings.has(fresh)
			and at.distance_to(_fresh_at) > settings.fresh_reach and _drafts.is_eraser(fresh, at)):   # it went for the eraser
		fresh = null
	elif fresh and ghost:
		queue_redraw()
	var is_put_by := hover.y < 0 and _cellar.guest.is_alone(index)
	var is_new := _drafts.point_to(null if fresh or hover.x < 0 or is_put_by else _drawn_at(hover), at)
	is_new = _seal.point_to(index, at) or is_new
	is_new = _cellar.guest.point_to(index, at) or is_new
	is_new = _mark.point_to(_could_go(), at) or is_new
	is_new = _names.point_to(at, ghost != null or _mark.hot or plan != null or _folk.speaker != null or _seal.hot != SealPainter.On.NOTHING) or is_new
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
	if ghost == null or hover.x < 0 or fresh or leaving.is_empty() or draft_under() \
			or rooms.why_not_swap(index, ghost, aim) != "":
		return []
	return leaving


## The hand has not left the room it has just placed, or drew one a moment ago: another click there does nothing, and the
## next one of its kind hangs beside the pointer (_draw_next).
func is_resting() -> bool:
	return fresh != null


## The hand is off the room it has just placed: it took another one.
func stir() -> void:
	fresh = null


## Look again for the places the room in the hand could go.
func find_open() -> void:
	if _drafts.hot and _drawn_at(_drafts.hot.cells()[0]) != _drafts.hot:
		_drafts.hot = null   # it was built meanwhile, or the hand took a room
	_mark.point_to(_could_go(), next_at)
	queue_redraw()
	_places.find()


## The pull of the house with `kind` in it, in the best place for it.
func points_there(kind: RoomKind) -> float:
	return _places.points_with(kind)


func _draw() -> void:
	if index < 0 or not rooms.districts.plans(index):
		return
	shape.hold()
	_draw_house()
	shape.let_go()


func _draw_house() -> void:
	var layout := plan.layout if plan else rooms.layout_of(index)
	_open_edges()
	_house.shell(layout)
	if rooms.layout_of(index).cellar > 0:
		_cellar.draw(index, shape.cellar_rect(), chalk_under())
	for y in layout.rows:
		for x in layout.columns:
			var cell := Vector2i(x, y)
			if layout.is_stairs(cell):
				_house.stairs(shape.rect(cell), y)
			elif layout.piece_at(cell) == null or away.has(layout.piece_at(cell)):
				_house.bare(cell)
			_house.outline(cell, [cell])
	for piece in layout.pieces:
		if not away.has(piece):
			_house.room(piece)
	_drafts.is_cellar_rolled = _cellar.guest.is_alone(index)
	_drafts.draw_pictures(layout)
	if ghost and (fresh or draft_under() == null):
		_hand.dim_closed(layout)
	_folk.draw(layout)
	_house.tapes(layout)
	_folk.draw_shut(layout)
	_strips.draw(layout, away)
	for piece in ringed:
		if layout.pieces.has(piece) and not away.has(piece) and plan == null:
			_strips.ring(piece)
	_drafts.draw_tickets(layout)
	_seal.draw(index, plan != null)
	if plan:
		_hand.draw_blocked()
	elif fresh and ghost:
		_hand.draw_open()
		_hand.draw_next()
	elif draft_under():
		_hand.draw_draft_hover(draft_under())
	elif _seal.hot != SealPainter.On.NOTHING:
		if ghost:
			_hand.draw_open()
	elif fresh == null and ghost:
		_hand.draw_ghost(layout)
	elif fresh == null and hover.x >= 0:
		_hand.draw_hover(layout)
		_mark.draw()
		_names.draw(papers_over.call())
	if _folk.speaker and ghost == null:
		_notes.answer(_folk.speaker)
	if fresh and _tick_left > 0.0:
		draw_texture_rect(settings.placed_texture, Rect2(shape.box(fresh.cells()).get_center()
				- Vector2.ONE * settings.placed_size / 2.0, Vector2.ONE * settings.placed_size), false)
