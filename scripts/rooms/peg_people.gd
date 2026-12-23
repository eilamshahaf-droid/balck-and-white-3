class_name PegPeople
extends RefCounted
## The people of a room as clothes pegs, wherever the room is drawn: in the house and on the
## photograph of a room that left it. Whoever is missing is a dashed peg, level 2 wears a hat,
## and the tenants who were here first have white hair and wave.

const U: UiSettings = preload("res://data/ui.tres")


## The people `piece` has room for: x is 1 when somebody is there, y is their level.
static func seats_of(piece: BuildingLayout.Piece) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k in piece.kind.residents:
		out.append(Vector2i(int(k < piece.living), piece.kind.level))
	for k in piece.kind.workers:
		out.append(Vector2i(int(k < piece.working - piece.skilled), 1))
	for k in piece.kind.skilled_workers:
		out.append(Vector2i(int(k < piece.skilled), 2))
	return out


## Everybody in `piece`; `rect_of` says where a place of the building is. They stand at the
## `marks` of its design (RoomDesign.people, x in places), or without them spread over its
## places. `wave` goes from 0 to 1 while the tenants wave.
static func draw_room(on: CanvasItem, piece: BuildingLayout.Piece, rect_of: Callable, s: DollhouseSettings,
		marks: Array[Vector2] = [], wave := 0.0) -> void:
	var seats := seats_of(piece)
	if marks.size() >= seats.size():
		for k in seats.size():
			var r: Rect2 = rect_of.call(piece.origin + Vector2i(floori(marks[k].x), int(marks[k].y)))
			var foot := Vector2(r.position.x + r.size.x * fposmod(marks[k].x, 1.0), r.end.y - s.slab_width)
			_draw_one(on, foot, r.size.y * s.peg_height, seats[k], hash(piece.origin) + k, k, s, piece.tenant, wave)
		return
	var cells := piece.cells()
	var first := 0
	for k in cells.size():
		var count := floori(float(seats.size()) / cells.size()) + int(k < seats.size() % cells.size())
		draw(on, rect_of.call(cells[k]), seats.slice(first, first + count), hash(cells[k]), s, Color.TRANSPARENT, piece.tenant, wave, first)
		first += count


## The people in `seats` standing on the floor of the place `r`; `spot` keeps each where he
## is. Of the tenants (`old`) the first here is number `first` of the room. Those with no room
## of their own sit, and are `pale` (see `toward`).
static func draw(on: CanvasItem, r: Rect2, seats: Array[Vector2i], spot: int, s: DollhouseSettings,
		pale := Color.TRANSPARENT, old := false, wave := 0.0, first := 0) -> void:
	var count := seats.size()
	var tall := r.size.y * (s.first_people_tall if pale.a > 0.0 else s.peg_height)
	var wide := tall * s.peg_width
	var seat := absi(spot)
	# They stand closer together when there are many.
	var step := minf(tall * s.peg_step, (r.size.x - wide * 1.6) / maxi(count - 1, 1))
	var aside := (0.2 * (seat % 5) / 4.0 - 0.1) * r.size.x if count < 3 else 0.0
	for k in count:
		var x := r.get_center().x + aside + (k - (count - 1) / 2.0) * step
		var foot := Vector2(x, r.end.y - s.slab_width - (seat + k) % 3)
		_draw_one(on, foot, tall, seats[k], seat + k, first + k, s, old, wave, pale)


## `color` as it is seen through the pale wall: `pale.a` of the way to it.
static func toward(color: Color, pale: Color) -> Color:
	return color.lerp(Color(pale, color.a), pale.a)


## One of them, number `n` in the room, standing at `foot`; `look` picks the clothes.
static func _draw_one(on: CanvasItem, foot: Vector2, tall: float, who: Vector2i, look: int, n: int,
		s: DollhouseSettings, old: bool, wave: float, pale := Color.TRANSPARENT) -> void:
	var wide := tall * s.peg_width
	var hat := who.y > 1
	if who.x == 0:
		Ink.missing_peg(on, foot, tall, U.ink, s.peg_dash)
		if hat:
			_hat(on, foot, tall, wide, U.ink, false)
		return
	var body := Rect2(foot - Vector2(wide / 2.0, tall * 0.68), Vector2(wide, tall * 0.68))
	var color := toward(s.peg_body(absi(look)), pale)
	var head := foot - Vector2(0.0, tall * 0.8)
	on.draw_rect(Rect2(foot - Vector2(wide * 0.75, wide * 0.18), Vector2(wide * 1.5, wide * 0.36)), s.shadow)
	on.draw_rect(body, color)
	on.draw_rect(Rect2(body.position, Vector2(wide * 0.3, body.size.y)), Color(1, 1, 1, 0.16))
	if old:   # white hair behind the face, every second one with a bun
		on.draw_circle(head - Vector2(0.0, wide * 0.16), wide * 0.68, s.peg_old_hair)
		if n % 2 == 0:
			on.draw_circle(head - Vector2(0.0, wide * 0.92), wide * 0.26, s.peg_old_hair)
		_wave(on, body, n, wave, color, s)
	on.draw_circle(head + (Vector2(0.0, wide * 0.1) if old else Vector2.ZERO), wide * (0.52 if old else 0.6),
			toward(s.peg_head, pale))
	if hat:
		_hat(on, foot, tall, wide, s.peg_hat, true)


## The hat of somebody of level 2 standing at `foot`.
static func _hat(on: CanvasItem, foot: Vector2, tall: float, wide: float, color: Color, filled: bool) -> void:
	var brim := foot - Vector2(0.0, tall * 0.8 + wide * 0.38)
	on.draw_line(brim - Vector2(wide * 0.85, 0.0), brim + Vector2(wide * 0.85, 0.0), color,
			maxf(wide * 0.18, 1.5))
	on.draw_rect(Rect2(brim - Vector2(wide * 0.45, wide * 0.7), Vector2(wide * 0.9, wide * 0.7)), color,
			filled, -1.0 if filled else 1.5)


## Tenant number `n` waves one arm a few times, a little after the one before.
static func _wave(on: CanvasItem, body: Rect2, n: int, wave: float, color: Color, s: DollhouseSettings) -> void:
	var mine := (wave - n * s.wave_gap) / (1.0 - s.wave_gap * 3.0)
	if mine <= 0.0 or mine >= 1.0:
		return
	var wide := body.size.x
	var shoulder := body.position + Vector2(wide * 0.9, wide * 0.4)
	var hand := shoulder + Vector2(0.55 + sin(mine * TAU * s.waves) * 0.5, -1.0).normalized() * wide * 1.5
	on.draw_line(shoulder, hand, color, maxf(wide * 0.34, 2.0))
	on.draw_circle(hand, wide * 0.24, s.peg_head)
