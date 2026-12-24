class_name PegPeople
extends RefCounted
## The people of a room as painted clothes pegs (the Artist's sheet of pictures), wherever the
## room is drawn: in the house and on the photograph of a room that left it. Whoever is missing
## is a dashed peg, level 2 wears a hat, and the tenants who were here first have white hair
## and wave.

## The rows of the sheet of pictures: level 1, level 2 (a hat) and the tenants who were here first.
enum Row { PLAIN, HAT, OLD }

## What the tenants are doing.
class Manner:
	var wave := 0.0       # 0 to 1 while they wave
	var away := 0.0       # 1 with their backs to you, 0 when they have turned round
	var one := false      # only the first of them waves


## The people `piece` has room for: x is 1 when somebody is there, y is their level.
static func seats_of(piece: BuildingLayout.Piece) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k in piece.kind.residents:
		out.append(Vector2i(int(k < piece.living), piece.kind.level))
	for k in piece.kind.workers:
		out.append(Vector2i(int(k < piece.working - piece.skilled), 1))
	for k in piece.kind.skilled_workers:
		out.append(Vector2i(int(k < piece.skilled), 2))
	if piece.tenant and not out.is_empty():   # the postman lives upstairs
		out[0].x = 1   # whoever's room it is is in, even when nobody helps out
	return out


## Everybody in `piece`; `rect_of` says where a place of the building is. They stand at the
## `marks` of its design (RoomDesign.people, x in places), or without them spread over its
## floors. `manner` is what tenants do; `base` is how `on` is turned already
## (a photograph lies crooked). Gives back where each has his feet, and how tall he is (z).
static func draw_room(on: CanvasItem, piece: BuildingLayout.Piece, rect_of: Callable, s: DollhouseSettings,
		marks: Array[Vector2] = [], manner: Manner = null, base := Transform2D.IDENTITY) -> Array[Vector3]:
	var seats := seats_of(piece)
	var feet := _feet_of(piece, seats.size(), rect_of, s, marks)
	for k in seats.size():
		_draw_one(on, Vector2(feet[k].x, feet[k].y), feet[k].z, seats[k], hash(piece.origin) + k, k, s,
				manner if piece.tenant else null, Color.TRANSPARENT, base)
	return feet


static func _feet_of(piece: BuildingLayout.Piece, all: int, rect_of: Callable, s: DollhouseSettings,
		marks: Array[Vector2]) -> Array[Vector3]:
	var feet: Array[Vector3] = []
	if marks.size() >= all:
		for k in all:
			var r: Rect2 = rect_of.call(piece.origin + Vector2i(floori(marks[k].x), int(marks[k].y)))
			# Nobody stands against the wall at the end of the room: that would be on its edge.
			var beside := Vector2i(floori(marks[k].x) + 1, int(marks[k].y))
			var across := minf(fposmod(marks[k].x, 1.0), 1.0 if beside in piece.kind.cells else 1.0 - s.peg_wall)
			feet.append(Vector3(r.position.x + r.size.x * across, r.end.y - s.slab_width, r.size.y * s.peg_height))
		return feet
	var floors: Dictionary[int, Rect2] = {}   # of the room
	for cell in piece.cells():
		var r: Rect2 = rect_of.call(cell)
		floors[cell.y] = floors[cell.y].merge(r) if floors.has(cell.y) else r
	var first := 0
	for y in floors:
		var count := mini(ceili(float(all) / floors.size()), all - first)
		var r := floors[y]
		for k in count:
			var share := lerpf(s.peg_ends, 1.0 - s.peg_ends, float(k) / (count - 1)) if count > 1 else 0.5
			feet.append(Vector3(r.position.x + r.size.x * share, r.end.y - s.slab_width - (first + k) % 3, r.size.y * s.peg_height))
		first += count
	return feet


## The people in `seats` who have no room of their own, sitting in the place `r`; `spot` keeps
## each where he is, and they are `pale` (see `toward`). Gives back their feet, as `draw_room` does.
static func draw(on: CanvasItem, r: Rect2, seats: Array[Vector2i], spot: int, s: DollhouseSettings,
		pale: Color) -> Array[Vector3]:
	var feet: Array[Vector3] = []
	var count := seats.size()
	var tall := r.size.y * s.first_people_tall
	var wide := tall * s.peg_width
	var seat := absi(spot)
	# They stand closer together when there are many.
	var step := minf(tall * s.peg_step, (r.size.x - wide * 1.6) / maxi(count - 1, 1))
	var aside := (0.2 * (seat % 5) / 4.0 - 0.1) * r.size.x if count < 3 else 0.0
	for k in count:
		var x := r.get_center().x + aside + (k - (count - 1) / 2.0) * step
		var foot := Vector2(x, r.end.y - s.slab_width - (seat + k) % 3)
		_draw_one(on, foot, tall, seats[k], seat + k, k, s, null, pale)
		feet.append(Vector3(foot.x, foot.y, tall))
	return feet


## `color` as it is seen through the pale wall: `pale.a` of the way to it.
static func toward(color: Color, pale: Color) -> Color:
	return color.lerp(Color(pale, color.a), pale.a)


## One of them, number `n` in the room, standing at `foot`; `look` picks the clothes. The
## tenants wave one a little after the other: a peg has no arms, so he rocks on his feet.
static func _draw_one(on: CanvasItem, foot: Vector2, tall: float, who: Vector2i, look: int, n: int,
		s: DollhouseSettings, manner: Manner, pale := Color.TRANSPARENT,
		base := Transform2D.IDENTITY) -> void:
	var one := s.peg_sheet.get_size() / Vector2(s.peg_people + 1, Row.size())
	var size := one * tall / (one.y * s.peg_filled)
	var column := s.peg_people
	if who.x > 0:
		column = absi(look) % s.peg_people
		var wide := tall * s.peg_width
		on.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(1.0, 0.3), 0.0, foot))
		on.draw_circle(Vector2.ZERO, wide * 0.75, s.shadow)
	var lean := 0.0
	var side := 1.0   # how wide he looks while he turns
	if manner:
		var mine := clampf((manner.wave - n * s.wave_gap) / (1.0 - s.wave_gap * 3.0), 0.0, 1.0)
		lean = 0.0 if manner.one and n > 0 else sin(mine * TAU * s.waves) * s.wave_tilt
		side = maxf(absf(cos(manner.away * PI)), 0.15)
	on.draw_set_transform_matrix(base * Transform2D(lean, Vector2(side, 1.0), 0.0, foot))
	var row := Row.OLD if manner else (Row.HAT if who.y > 1 else Row.PLAIN)
	on.draw_texture_rect_region(s.peg_sheet,
			Rect2(-Vector2(size.x / 2.0, size.y * s.peg_foot), size),
			Rect2(one * Vector2(column, row), one), Color(1, 1, 1, 1.0 - pale.a))
	if manner and manner.away > 0.5 and who.x > 0:
		var back := Vector2(0.0, -tall * s.back_at)
		on.draw_circle(back, tall * s.back_wide, s.back_color, true, -1.0, true)
		on.draw_circle(back - Vector2.ONE * tall * s.back_wide * 0.22, tall * s.back_wide * 0.62,
				s.back_color.lightened(0.35), true, -1.0, true)
	on.draw_set_transform_matrix(base)
