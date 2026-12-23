class_name PegPeople
extends RefCounted
## The people of a room as painted clothes pegs (the Artist's sheet of pictures), wherever the
## room is drawn: in the house and on the photograph of a room that left it. Whoever is missing
## is a dashed peg, level 2 wears a hat, and the tenants who were here first have white hair
## and wave.

## The rows of the sheet of pictures: level 1, level 2 (a hat) and the tenants who were here first.
enum Row { PLAIN, HAT, OLD }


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


## One of them, number `n` in the room, standing at `foot`; `look` picks the clothes. The
## tenants wave one a little after the other: a peg has no arms, so he rocks on his feet.
static func _draw_one(on: CanvasItem, foot: Vector2, tall: float, who: Vector2i, look: int, n: int,
		s: DollhouseSettings, old: bool, wave: float, pale := Color.TRANSPARENT) -> void:
	var one := s.peg_sheet.get_size() / Vector2(s.peg_people + 1, Row.size())
	var size := one * tall / (one.y * s.peg_filled)
	var column := s.peg_people
	if who.x > 0:
		column = absi(look) % s.peg_people
		var wide := tall * s.peg_width
		on.draw_set_transform(foot, 0.0, Vector2(1.0, 0.3))
		on.draw_circle(Vector2.ZERO, wide * 0.75, s.shadow)
	var mine := clampf((wave - n * s.wave_gap) / (1.0 - s.wave_gap * 3.0), 0.0, 1.0)
	on.draw_set_transform(foot, sin(mine * TAU * s.waves) * s.wave_tilt if old else 0.0)
	var row := Row.OLD if old else (Row.HAT if who.y > 1 else Row.PLAIN)
	on.draw_texture_rect_region(s.peg_sheet,
			Rect2(-Vector2(size.x / 2.0, size.y * s.peg_foot), size),
			Rect2(one * Vector2(column, row), one), Color(1, 1, 1, 1.0 - pale.a))
	on.draw_set_transform(Vector2.ZERO)
