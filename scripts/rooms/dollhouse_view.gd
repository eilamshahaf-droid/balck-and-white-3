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
const TEXT := 16
const PAD := 7.0   # from a strip's end to its words

var settings: DollhouseSettings
var rooms: Rooms
var economy: Economy
var pictures: RoomPictures
var pencil: Pencil
## Who may wait in the cellar (CellarGuest).
var favour: Favour
var shrine: Shrine
## The part of the desk beside the house that is free, in this control's own pixels.
var beside := Rect2()
## The floor it could still have, on its roof.
var next_floor := NextFloor.new()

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

var _drafts: DraftPainter
var _cellar: CellarPainter
var _seal: SealPainter
var _slid := 0.0       # how far the house is up, to show all of its cellar, 0 to 1
var _is_up := false
var _spot := Vector2.ZERO   # the hand, in places from the house's bottom left corner
var _origins: Array[Vector2i] = []   # where the corner of the room in the hand could go
var _fresh: BuildingLayout.Piece   # the room just placed, while the hand is still on it
var _fresh_at := Vector2.ZERO      # a drawing: where the hand was
var _next_at := Vector2.ZERO        # and where the pointer is meanwhile
var _tick_left := 0.0
var _is_drawing := false   # while it is, the house doesn't change its place:
var _bay_now := Vector2.ZERO
var _strip_now := 0.0
var _house_now := Rect2()
var _open := {}   # places the room in the hand could cover (used as a set)
var _swaps := {}   # and those it could take from other rooms
var _note_box := StyleBoxFlat.new()
var _shaking := 0.0   # 1 when a click was refused, back to 0: the reason shakes
var _tenants := PegPeople.Manner.new()   # what they are doing
var _doing: Tween
var _speaker: BuildingLayout.Piece   # whose words stand over their room

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")
@onready var _pen: Font = get_theme_font(&"font", &"Handwriting")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_box.bg_color = U.yellow
	_note_box.shadow_color = settings.shadow
	_note_box.shadow_size = 3
	_note_box.shadow_offset = Vector2(2, 3)
	pictures.taken.connect(func(_id: StringName) -> void: queue_redraw())
	resized.connect(queue_redraw)
	_drafts = DraftPainter.new(self, _rect, _slot, _number)
	_cellar = CellarPainter.new(self, _rect)
	_cellar.settings = settings
	_cellar.rooms = rooms
	_cellar.head = _head
	_cellar.number = _number
	_cellar.guest.favour = favour
	_cellar.guest.head = _head
	_cellar.guest.words = get_theme_font(&"font", &"Label")
	_cellar.guest.rooms = rooms
	_seal = SealPainter.new(self, _slot, _rect)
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
	if _tick_left <= 0.0:
		set_process(false)
		queue_redraw()


## `piece` was fitted in under the hand: tick it.
func tick(piece: BuildingLayout.Piece) -> void:
	_fresh = piece
	_tick_left = settings.placed_seconds
	set_process(true)
	queue_redraw()


## `drawing` was pencilled in under the hand, which has to leave it before it can do more there.
func rest_on(drawing: BuildingLayout.Piece) -> void:
	_fresh = drawing
	_fresh_at = _next_at
	queue_redraw()


## `drawing` was paid for and is `piece` now.
func rise(piece: BuildingLayout.Piece, drawing: BuildingLayout.Piece) -> void:
	_drafts.rise(piece, drawing)
	if _fresh == drawing:
		_fresh = piece


## The pencilled room under the hand, or null.
func draft_under() -> BuildingLayout.Piece:
	return _drafts.hot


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
	pivot_offset = Vector2(size.x / 2.0, _house().end.y)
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
	_slid = 0.0
	_is_up = false
	if rooms.layout_of(index).cellar > 0:
		_cellar.swing()
		_show_cellar()


## The chalk room under the empty hand (CellarPainter), or null.
func chalk_under() -> RoomKind:
	return _cellar.chalk_at(index, hover) if ghost == null and not guest_under() and not taking_out and plan == null and hover.x >= 0 \
			and hover.y < 0 else null


## Where only the top of the cellar shows: slide the house `up` to see all of it, or back. True when
## it moves.
func slide(up: bool) -> bool:
	if up == _is_up or up and not _is_peeking():
		return false
	_is_up = up
	var move := create_tween()
	move.tween_method(func(far: float) -> void:
		_slid = far
		queue_redraw(), _slid, float(up), settings.cellar_slide).set_trans(Tween.TRANS_SINE)
	move.tween_callback(func() -> void:
		point_to(get_local_mouse_position())
		_show_cellar())
	return true


## Who waits in the cellar (CellarGuest) knows whether he can be seen.
func _show_cellar() -> void:
	_cellar.guest.show(index, _is_up or not _is_peeking())


## Is the empty hand on the man who waits there.
func guest_under() -> bool:
	return _cellar.guest.is_hot and ghost == null and not taking_out and plan == null


## Is there no height for all of the cellar under floors that can be read.
func _is_peeking() -> bool:
	return rooms.layout_of(index).cellar > 0 and _storey(rooms.layout_of(index).cellar) < settings.cellar_floor_least


## Of a house that slides nothing is drawn past the view, but for the pale floor over its edge at
## the top, and with the house up the strip under a room at the bottom. (`clip_contents` would keep the
## hand off that floor too.)
func _open_edges() -> void:
	var clips := _is_peeking()
	var over := settings.next_floor * (1.0 - _slid)
	RenderingServer.canvas_item_set_clip(get_canvas_item(), clips)
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), clips,
			Rect2(-size.x, -over, size.x * 3.0, size.y + over + settings.strip_height * _slid))


## The hand is at screen point `at` now; true when that changes what is shown.
func point_to(at: Vector2) -> bool:
	var before := hover
	var aimed := aim
	_next_at = at
	hover = cell_at(at)
	if hover.x >= 0:
		var corner := _rect(hover)
		_spot = Vector2(hover) + Vector2(at.x - corner.position.x, corner.end.y - at.y) / corner.size
		_take_aim()
	if _fresh and (not _fresh.cells().has(hover) or rooms.layout_of(index).drawings.has(_fresh)
			and at.distance_to(_fresh_at) > settings.fresh_reach and _drafts.is_eraser(_fresh, at)):   # it went for the eraser
		_fresh = null
	elif _fresh and ghost:
		queue_redraw()
	var is_put_by := hover.y < 0 and _cellar.guest.is_alone(index)
	var is_new := _drafts.point_to(null if _fresh or hover.x < 0 or is_put_by else rooms.layout_of(index).drawing_at(hover), at)
	is_new = _seal.point_to(index, at) or is_new
	is_new = _cellar.guest.point_to(index, at) or is_new
	if hover == before and aim == aimed and not is_new:
		return false
	queue_redraw()
	return true


## The rooms that a click would take the place of now; none when it can't.
func going() -> Array[BuildingLayout.Piece]:
	if ghost == null or hover.x < 0 or _fresh or leaving.is_empty() or draft_under() \
			or rooms.why_not_swap(index, ghost, aim) != "":
		return []
	return leaving


## Where the photograph of `piece` leaves the house: in the middle of the room, all its floors
## one on another.
func box_rect(piece: BuildingLayout.Piece) -> Rect2:
	var box := RoomPictures.box_of(piece.kind)
	var whole := _rect(piece.origin).merge(_rect(piece.origin + box - Vector2i.ONE))
	var shape := _bay() * Vector2(box)
	return Rect2(whole.get_center() - shape / 2.0, shape)


## The hand has not left the room it has just placed: another click there does nothing, and the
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
	if _drafts.hot and not rooms.layout_of(index).drawings.has(_drafts.hot):
		_drafts.hot = null   # it was built meanwhile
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


## The place at screen point `at`, or (-1, -1).
func cell_at(at: Vector2) -> Vector2i:
	if index < 0:
		return Vector2i(-1, -1)
	var layout := rooms.layout_of(index)
	var house := _house()
	var cellar := _cellar_rect()
	if cellar.has_point(at):
		var place := ((at - cellar.position) / cellar.size * Vector2(layout.columns, layout.cellar)).floor()
		return Vector2i(mini(int(place.x), layout.columns - 1), -1 - mini(int(place.y), layout.cellar - 1))
	if not house.has_point(at):
		return Vector2i(-1, -1)
	var local := (at - house.position) / _pitch()
	return Vector2i(mini(int(local.x), layout.columns - 1),
			layout.rows - 1 - mini(int(local.y), layout.rows - 1))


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


## One place on the screen, in the shape the rooms are furnished in: its picture only.
func _bay() -> Vector2:
	if _is_drawing:
		return _bay_now
	var layout := rooms.layout_of(index)
	var shape := rooms.settings.bay_width / rooms.settings.floor_height
	var free := size.x - settings.gutter - settings.frame_width * 2.0
	var tall := (_high() - _street() - layout.rows * _strip()) / (layout.rows + _cellar_shown() * settings.cellar_high)
	var wide := minf(settings.bay_most, minf(free / layout.columns, tall * shape))
	return Vector2(wide, wide / shape).floor()


## How high the edge of a floor is: in a house of many low floors there is no room for names.
func _strip() -> float:
	if _is_drawing:
		return _strip_now
	var storey := _storey(_cellar_shown())
	return settings.strip_height if storey - settings.strip_height >= settings.strip_floor else settings.slab_width


## The height of a floor and its edge when `below` rows of the cellar show.
func _storey(below: float) -> float:
	return (_high() - _street()) / (rooms.layout_of(index).rows + below * settings.cellar_high)


## The rows of the cellar that show when the house stands as it should.
func _cellar_shown() -> float:
	var all := rooms.layout_of(index).cellar
	return settings.cellar_peek if all > 0 and _is_peeking() else float(all)


## The height of the pavement and all else that isn't a room between the house and the bottom.
func _street() -> float:
	return settings.pavement + settings.cellar_frame * 2.0 if rooms.layout_of(index).cellar > 0 else 0.0


## All of the cellar.
func _cellar_rect() -> Rect2:
	var layout := rooms.layout_of(index)
	var house := _house()
	return Rect2(house.position.x, house.end.y + settings.frame_width + settings.pavement + settings.cellar_frame,
			house.size.x, floorf(_bay().y * settings.cellar_high) * layout.cellar)


## The height there is for the floors, under the pale one on the roof.
func _high() -> float:
	return size.y - settings.next_floor_room - settings.frame_width * 2.0


## From one place to the next, the edge of the floor and all.
func _pitch() -> Vector2:
	return _bay() + Vector2(0.0, _strip())


## The openings of the house and the edges of its floors, in the middle of the view.
func _house() -> Rect2:
	if _is_drawing:
		return _house_now
	var layout := rooms.layout_of(index)
	var area := _pitch() * Vector2(layout.columns, layout.rows)
	var row := _bay().y * settings.cellar_high
	var under := _street() + row * _cellar_shown()
	var at := (size + Vector2(0.0, settings.next_floor_room - under) - area) / 2.0
	at.y -= _slid * row * (layout.cellar - _cellar_shown())
	return Rect2(at.floor(), area)


func house_rect() -> Rect2:
	return _house()


## Where the picture of the place `cell` is.
func _rect(cell: Vector2i) -> Rect2:
	if cell.y < 0:
		var cellar := _cellar_rect()
		var place := Vector2(_bay().x, cellar.size.y / maxi(rooms.layout_of(index).cellar, 1))
		return Rect2(cellar.position + Vector2(cell.x, -1 - cell.y) * place, place)
	return Rect2(_house().position
			+ Vector2(cell.x, rooms.layout_of(index).rows - 1 - cell.y) * _pitch(), _bay())


## The place `cell` with the edge of the floor under it.
func _slot(cell: Vector2i) -> Rect2:
	return _rect(cell).grow_individual(0.0, 0.0, 0.0, _strip() if cell.y >= 0 else 0.0)


## The place `cell` as high as a floor: people are as tall in the cellar as anywhere.
func _place_of_people(cell: Vector2i) -> Rect2:
	var r := _rect(cell)
	return r.grow_individual(0.0, _bay().y - r.size.y, 0.0, 0.0)


func _draw() -> void:
	if index < 0 or not rooms.districts.plans(index):
		return
	# Every place on the wall asks for these, some hundreds of times in one drawing.
	_bay_now = _bay()
	_strip_now = _strip()
	_house_now = _house()
	_is_drawing = true
	_draw_house()
	_is_drawing = false


func _draw_house() -> void:
	var layout := plan.layout if plan else rooms.layout_of(index)
	_open_edges()
	_draw_shell(layout)
	if rooms.layout_of(index).cellar > 0:
		_cellar.draw(index, _cellar_rect(), chalk_under())
	for y in layout.rows:
		for x in layout.columns:
			var cell := Vector2i(x, y)
			if layout.is_stairs(cell):
				_draw_stairs(_rect(cell), y)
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
	_draw_strips(layout)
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
	if _speaker and ghost == null and not taking_out:
		_draw_answer(_speaker)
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
	next_floor.stand_on(index, Rect2(frame.position.x, top.position.y, frame.size.x, 0.0))
	for y in layout.rows:
		var at := Vector2(frame.position.x - settings.number_radius - 8.0,
				_slot(Vector2i(0, y)).get_center().y)
		var wanted := y == 0 and ghost != null and ghost.ground == RoomKind.Ground.ON
		FloorNumber.draw(self, at, str(y + 1), settings.number_radius, U.yellow if wanted else settings.slab, _head)
	if rooms.layout_of(index).cellar > 0:
		FloorNumber.draw(self, Vector2(frame.position.x - settings.number_radius - 8.0, _cellar_rect().get_center().y),
				settings.cellar_mark, settings.number_radius, settings.cellar_mark_paper, _head, settings.slab)


## A free place: a wall, its skirting and the floor.
func _draw_bare(cell: Vector2i) -> void:
	var r := _rect(cell)
	# Every second one from the other side, so they don't look like a pattern.
	if (cell.x + cell.y) % 2 == 1:
		r = Rect2(r.position, Vector2(-r.size.x, r.size.y))
	var picture := settings.bare_picture(cell)
	var whole := picture.get_size()   # drawn for a high floor: the wall loses its top
	var part := whole.x * r.size.y / absf(r.size.x)
	draw_texture_rect_region(picture, r, Rect2(0.0, whole.y - part, whole.x, part))
	if not _is_lit(cell):
		draw_rect(_rect(cell), settings.first_people_pale)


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
			var r := _rect(piece.origin + Vector2i(0, y))
			r.size.x *= box.x
			var low := DraftPainter.lowered(r, Vector2(picture.get_size().x, high))
			draw_texture_rect_region(picture, r, Rect2(0.0, (box.y - 1 - y + low) * high, picture.get_size().x, high * (1.0 - low)))
	if piece.kind.id == RoomPictures.SHRINE and shrine.yawns() > 0:
		_draw_yawn(piece)
	for cell in cells:
		if picture == null:
			draw_rect(_rect(cell), piece.kind.color)
		if not piece.runs():
			draw_rect(_rect(cell), settings.closed_shade)
	for cell in cells:
		_outline(cell, cells, settings.slab_width / 2.0 + settings.edge_width / 2.0, settings.edge_width,
				piece.kind.color)
	for cell in cells:
		_outline(cell, cells)


## A yawn lies in the statue's open hand.
func _draw_yawn(piece: BuildingLayout.Piece) -> void:
	var box := RoomPictures.box_of(piece.kind)
	var r := _rect(piece.origin + Vector2i(0, box.y - 1)).merge(_rect(piece.origin + Vector2i(box.x - 1, 0)))
	var wide := r.size.x * SHRINE.yawn_in_room.z
	draw_texture_rect(SHRINE.yawn, Rect2(r.position + r.size * Vector2(SHRINE.yawn_in_room.x, SHRINE.yawn_in_room.y)
			- Vector2.ONE * wide / 2.0, Vector2.ONE * wide), false)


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


## City Hall's tape over the room it shut.
func _draw_tapes(layout: BuildingLayout) -> void:
	for piece in layout.pieces:
		if piece.taped > 0.0 and not away.has(piece):
			var places := RoomTape.cells_of(piece.kind)
			var r := _rect(piece.origin + places.position).merge(_rect(piece.origin + places.end - Vector2i.ONE))
			TapePrint.cross(self, r, _bay().y * settings.tape_wide)


## Who lives in the homes and works in the rest, as clothes pegs, and dashed whoever is
## still missing.
func _draw_people(layout: BuildingLayout) -> void:
	for piece in layout.pieces:
		if not away.has(piece) and not _drafts.is_rising(piece) and piece.taped <= 0.0:
			PegPeople.draw_room(self, piece, _place_of_people, settings, pictures.people_of(piece.kind), _tenants)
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
			var pale := Color.TRANSPARENT if _is_lit(cell) else settings.first_people_pale
			PegPeople.draw(self, _rect(cell), seats, hash(cell), settings, pale)
			var r := _rect(cell)
			var crate := r.size * settings.crate
			var box := Rect2(Vector2(r.get_center().x - crate.x / 2.0, r.end.y - settings.slab_width - crate.y), crate)
			var edge := PegPeople.toward(settings.crate_edge, pale)
			draw_rect(box, PegPeople.toward(settings.crate_wood, pale))
			draw_line(box.position + Vector2(0.0, crate.y / 2.0), Vector2(box.end.x, box.get_center().y), edge, 1.5)
			draw_rect(box, edge, false, 1.5)


# --- Words ---

## The edges of the floors: a piece of wood under every room, with its name on its widest floor.
func _draw_strips(layout: BuildingLayout) -> void:
	for y in layout.rows:
		var x := 0
		while x < layout.columns:
			var piece := layout.piece_at(Vector2i(x, y))
			if piece and away.has(piece):
				piece = null
			var draft := layout.drawing_at(Vector2i(x, y))
			var bays := 1
			while (piece or draft) and x + bays < layout.columns and (draft or layout.piece_at(Vector2i(x + bays, y)) == piece) \
					and layout.drawing_at(Vector2i(x + bays, y)) == draft:
				bays += 1
			var r := _strip_rect(Vector2i(x, y), bays)
			draw_rect(r, settings.pencil_wood if draft else settings.strip_wood)
			draw_line(Vector2(r.position.x, r.end.y - 1.0), r.end - Vector2(0.0, 1.0), settings.strip_edge, 2.0)
			draw_line(Vector2(r.end.x, r.position.y), r.end, settings.strip_edge, 1.5)
			if piece and piece.taped > 0.0 and bays == 1 and name_row(piece.kind).y == y - piece.origin.y:
				_write_strip(r, "", Tapes.loss_of(piece), true, U.red)   # no room for more
			elif piece and name_row(piece.kind).y == y - piece.origin.y:
				_write_strip(r, _name_of(piece), _brief_of(piece, layout), not piece.runs() or piece.lacking,
						U.red if piece.taped > 0.0 else U.good if _helps(piece) else U.ink)
			elif draft:
				_write_draft_strip(r, draft, y - draft.origin.y)
			x += bays


## The strip `r` under floor `row` of a pencilled room: its name in grey and, while it
## has no ticket yet that says it (HousePlan), its price, which goes under another floor of the room where the two have no place side by side.
func _write_draft_strip(r: Rect2, draft: BuildingLayout.Piece, row: int) -> void:
	var kind := draft.kind
	var price := "$%d" % roundi(rooms.money_of(kind)) if pencil.place_of(draft) < 0 else ""
	var its_row := name_row(kind)
	var room := _strip_rect(draft.origin + Vector2i(its_row.x, its_row.y), its_row.z).size.x - PAD * 3.0
	var price_row := its_row.y
	if _wide(_head, kind.title) + IconText.width(price, _number, settings.strip_font) > room \
			and RoomPictures.box_of(kind).y > 1:
		price_row = RoomPictures.box_of(kind).y - 1 if its_row.y == 0 else 0
	_write_strip(r, kind.title if row == its_row.y else "", price if row == price_row else "", true, U.ink,
			settings.pencil_name)


## The edge of the floor under `bays` places from `cell` on.
func _strip_rect(cell: Vector2i, bays: int) -> Rect2:
	var bay := _rect(cell)
	return Rect2(bay.position.x, bay.end.y, bay.size.x * bays, _strip())


## Where the name of a room of `kind` goes: from its corner, the first place of its widest
## floor (the lowest of them), and in z how many places that floor has.
static func name_row(kind: RoomKind) -> Vector3i:
	var best := Vector3i(0, 0, 0)
	for c in kind.cells:
		if kind.cells.has(c - Vector2i(1, 0)):
			continue
		var bays := 1
		while kind.cells.has(c + Vector2i(bays, 0)):
			bays += 1
		if bays > best.z or bays == best.z and c.y < best.y:
			best = Vector3i(c.x, c.y, bays)
	return best


## `title` at the left of the strip `r` and `brief` at its right; where both don't fit the
## brief goes, or with `matters` the last words of the title.
func _write_strip(r: Rect2, title: String, brief: String, matters: bool, ink := U.ink, title_ink := U.ink) -> void:
	if r.size.y < settings.strip_height:
		return
	var y := r.get_center().y + TEXT * 0.36
	var room := r.size.x - PAD * 2.0
	var wide := IconText.width(brief, _number, settings.strip_font) if brief != "" else 0.0
	if wide > 0.0 and (matters or _wide(_head, title) + PAD * 2.0 + wide <= room):
		IconText.draw_back(self, Vector2(r.end.x - PAD, y), brief, _number, settings.strip_font, ink)
		room -= wide + PAD
	while title.contains(" ") and _wide(_head, title) > room:
		title = title.left(title.rfind(" "))
	draw_string(_head, Vector2(r.position.x + PAD, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, title_ink)


## The strip under the room at `origin`, yellow, as long as `title` and `more` need.
func _draw_hot_strip(kind: RoomKind, origin: Vector2i, title: String, more: String) -> void:
	var row := name_row(kind)
	if origin.y < 0:   # no wood between the cellar's rows: under all of it
		row = Vector3i(0, 0, RoomPictures.box_of(kind).x)
	_hot_strip(_strip_rect(origin + Vector2i(row.x, row.y), row.z), title, more)


func _hot_strip(r: Rect2, title: String, more: String) -> void:
	r.size.y = settings.strip_height
	var wide := _wide(_head, title) + PAD * 2.0
	if more != "":
		wide += IconText.width(more, _number, settings.strip_font) + PAD * 2.0
	r.size.x = maxf(r.size.x, wide)
	r.position = r.position.clamp(Vector2.ZERO, Vector2(maxf(size.x - r.size.x, 0.0), size.y))
	draw_rect(Rect2(r.position + Vector2(2, 3), r.size), settings.shadow)
	draw_rect(r, U.yellow)
	draw_rect(r, U.ink, false, 1.5)
	_write_strip(r, title, more, true)


func _name_of(piece: BuildingLayout.Piece) -> String:
	var who := rooms.tenant_in(index, piece)
	return who.label if who and who.label != "" else piece.kind.title


## What stands beside the name of `piece`: what it gives, or crossed out what it lacks.
func _brief_of(piece: BuildingLayout.Piece, layout: BuildingLayout) -> String:
	if piece.open and piece.lacking and not _helps(piece):
		var out := ""
		for picture in RoomSigns.missing(piece.kind.needs, layout):
			out += "{no_%s}" % IconText.PICTURES.find_key(picture)
		return out
	var trouble := _trouble_of(piece)
	if trouble != "":
		return trouble
	if piece.course_left > 0.0 or piece.kind.id == RoomPictures.SHRINE:
		return _work_of(piece)
	if piece.kind.seats() > 0:
		return economy.earns_line(index, piece)
	return RoomSigns.of(piece.kind, 0, 0, rooms.settings.kinds).replace("   ", " ") \
			if piece.kind.residents > 0 else ""


## What keeps `piece` from giving all it could; "" when nothing does.
func _trouble_of(piece: BuildingLayout.Piece) -> String:
	if not piece.open:
		return "Closed"
	if piece.taped > 0.0:
		return settings.tape_words % Tapes.loss_of(piece)
	if piece.lacking:
		if _helps(piece):
			return "%d → %d{person}" % [Economy.housed_by(piece.kind, true), piece.kind.residents]
		return "%d of %d: needs %s" % [piece.living, piece.kind.residents, economy.needs_of(index, piece.kind)]
	return ""


## Is the room in the hand the last thing the home `piece` waits for.
func _helps(piece: BuildingLayout.Piece) -> bool:
	if ghost == null or not piece.open or not piece.lacking:
		return false
	var layout := rooms.layout_of(index)
	return piece.kind.needs.all(func(id: StringName) -> bool: return id == ghost.id or layout.has_open(id))


## What `piece` does now.
func _work_of(piece: BuildingLayout.Piece) -> String:
	if piece.kind.id == RoomPictures.SHRINE:
		return SHRINE.rate_words % roundi(shrine.a_minute)
	if piece.kind.residents > 0 and not piece.is_full():
		var whole := economy.points_of(piece)
		return "{pull}+%d of %d" % [roundi(whole * piece.living / Economy.housed_by(piece.kind, piece.lacking)),
				roundi(whole)]
	if piece.course_left > 0.0:
		return "Training: %d s" % ceili(piece.course_left)
	if piece.kind.seats() > 0:
		var lines := PackedStringArray([economy.earns_line(index, piece)])
		if piece.working > 0:
			lines.append(economy.more_line(index, piece))
		return "  ".join(lines).strip_edges()
	return RoomSigns.of(piece.kind, 0, 0, rooms.settings.kinds)


## The places the room in the hand can't take go dark, but for the rooms it helps or could
## take the place of.
func _dim_closed(layout: BuildingLayout) -> void:
	for y: int in layout.storeys():
		for x in layout.columns:
			var cell := Vector2i(x, y)
			var piece := layout.piece_at(cell)
			if not _open.has(cell) and not _swaps.has(cell) and not (piece and (piece == _fresh or _helps(piece))):
				draw_rect(_rect(cell), settings.closed_place)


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
	var stay := leaving.filter(func(p: BuildingLayout.Piece) -> bool:
		return p.kind == ghost or rooms.why_not_leave(index, p) != "")
	if why == "" and (leaving.is_empty() or away == leaving):   # as it would stand
		var there := BuildingLayout.Piece.new()
		there.kind = ghost
		there.origin = aim
		_draw_room(there)
		PegPeople.draw_room(self, there, _place_of_people, settings, pictures.people_of(ghost))
	elif why != "" and stay.is_empty():
		for cell in cells:
			draw_rect(_rect(cell), settings.tracing)
	if stay.is_empty():
		_trace(cells, U.good if why == "" else U.red)
	for piece: BuildingLayout.Piece in stay:   # who refuses, not what is in the hand
		_trace(piece.cells(), U.red)
	if why != "":
		var about := _box(cells)
		about.position.x += sin(_shaking * TAU * 3.0) * _shaking * settings.shake_px
		for piece: BuildingLayout.Piece in stay:
			if piece.tenant:
				_draw_answer(piece, about.position.x - _box(cells).position.x)
				return
		_draw_note(about, ["%s: %s" % [ghost.title, why]])
		return
	if in_pencil:
		var there := BuildingLayout.Piece.new()
		there.kind = ghost
		there.origin = aim
		_drafts.draw_ghost_ticket(there)
	var warning := economy.warning_for(index, ghost, leaving)
	if hover.y == 0 and aim.y > 0 and ghost.ground == RoomKind.Ground.OFF:   # it stands over the hand
		_draw_note(_box(cells), [settings.off_ground])
	_draw_hot_strip(ghost, aim, ghost.title, warning if warning != "" else economy.makes_line(index, ghost, leaving))


## A frame round every place the room in the hand could take.
func _draw_open() -> void:
	for cell: Vector2i in _open:
		draw_rect(_rect(cell).grow(-settings.slab_width / 2.0 - settings.open_width / 2.0), U.good,
				false, settings.open_width)


## The room in the hand, while the hand is still on the one it has just placed: it is there to
## be placed again.
func _draw_next() -> void:
	var box := Vector2(RoomPictures.box_of(ghost))
	var r := Rect2(_next_at + settings.next_beside, _bay() * box * settings.next_scale)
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
			_write_strip(_strip_rect(cell, 1), settings.plan_stairs, "", false)
		draw_rect(_rect(cell), settings.closed_place)
		_trace([cell], U.ink)
		var r := _rect(cell).grow(-settings.blocked_inset)
		draw_line(r.position, r.end, U.ink, 3.0, true)
		draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), U.ink, 3.0, true)


## The hand is on a pencilled room: what a click does.
func _draw_draft_hover(draft: BuildingLayout.Piece) -> void:
	_trace(draft.cells(), U.yellow)
	_draw_hot_strip(draft.kind, draft.origin, draft.kind.title,
			settings.eraser_hint if _drafts.on_eraser or taking_out else economy.makes_line(index, draft.kind))
	if not taking_out and _drafts.is_choosing():
		_draw_note(_box(draft.cells()), [settings.ticket_still if pencil.is_asking(pencil.line[pencil.place_of(draft)]) else settings.ticket_choose])


## What the hand is on: the room's name and work, or what taking it out gives back.
func _draw_hover(layout: BuildingLayout) -> void:
	var piece := layout.piece_at(hover)
	if piece == null:
		var chalk := chalk_under()
		if chalk and rooms.is_locked(chalk):
			_draw_note(_box(chalk.cells_at(rooms.settings.cellar_chalk[chalk.id])), [chalk.locked_words])
		if hover.y >= 0 and layout.is_free(hover) and not taking_out:
			_hot_strip(_strip_rect(hover, 1), settings.first_people, "")
		return
	_trace(piece.cells(), U.yellow)
	if taking_out:
		if piece.tenant:
			_draw_answer(piece)
		else:
			_draw_hot_strip(piece.kind, piece.origin, _name_of(piece), _back_of(piece))
		return
	var parts := PackedStringArray()
	if not piece.open:
		var why := rooms.why_not_reopen(piece)
		parts.append("Click to open it again" if why == "" else "Closed: %s" % why)
	elif piece.taped > 0.0:
		parts.append(settings.tape_hint)
	else:
		var trouble := _trouble_of(piece)
		parts.append(trouble if trouble != "" else _work_of(piece))
		var cost := economy.bill_of(index, piece)
		if cost > 0.0 and piece.kind.makes_money <= 0.0:   # what a shop earns is without it
			parts.append(PayScrap.money_a_second(-cost))
		if economy.paper_bill_of(piece) > 0.0:
			parts.append(PayScrap.paperwork_a_second(-economy.paper_bill_of(piece)))
	_draw_hot_strip(piece.kind, piece.origin, _name_of(piece), "  ".join(parts))


## What comes back when `piece` is taken out.
func _back_of(piece: BuildingLayout.Piece) -> String:
	var paperwork := roundi(rooms.paperwork_back(piece))
	return ("Gives all back: $%d" if rooms.is_fresh(piece) else "Gives half back: $%d") % roundi(rooms.money_back(piece)) \
			+ (" and %d{paper}" % paperwork if paperwork > 0 else "")


## Dashes round all the places in `cells` as one shape.
func _trace(cells: Array[Vector2i], edge: Color) -> void:
	for cell in cells:
		var r := _slot(cell)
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


## What the tenants say to somebody who tries to take their room, by hand on a scrap over
## it (under it on the top floor), `off` to the side while it shakes. `whose` room it is.
func _draw_answer(whose: BuildingLayout.Piece, off := 0.0) -> void:
	var about := _box(whose.cells())
	var who := rooms.tenant_in(index, whose)
	var letters := settings.tenant_font
	var card := Rect2(Vector2.ZERO, Vector2(_pen.get_string_size(who.words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, letters).x,
			letters) + settings.tenant_pad * 2.0)
	card.position = Vector2(about.get_center().x - card.size.x / 2.0, about.position.y - card.size.y - 6.0)
	if card.position.y < 0.0:
		card.position.y = about.end.y + settings.strip_height + 6.0
	card.position.x = clampf(card.position.x, 0.0, maxf(size.x - card.size.x, 0.0)) + off
	draw_set_transform(card.get_center(), deg_to_rad(settings.tenant_tilt))
	card.position = -card.size / 2.0
	Ink.paper(self, card, U.picket_paper, U.ink)
	draw_string(_pen, Vector2(card.position.x + settings.tenant_pad.x, letters * 0.3), who.words,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, letters, who.ink)
	draw_set_transform(Vector2.ZERO)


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
	var out := _slot(cells[0])
	for cell in cells:
		out = out.merge(_slot(cell))
	return out


func _wide(font: Font, line: String) -> float:
	return IconText.width(line, font, TEXT)
