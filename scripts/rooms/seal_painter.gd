class_name SealPainter
extends RefCounted
## Draws City Hall's paper over the sealed floor of the dollhouse: brown paper from wall to wall
## with a hole in it, behind that the room as it was left, under dust, the wax, and two slips with
## the ways in. A pull at the paper anywhere is one of them. When the seal is off the paper goes: a
## long rip, or down in one piece once the wax has cracked. Says what the hand is on; RoomEditor
## does it.

enum On { NOTHING, PAPER, PAPERS_SLIP, TEAR_SLIP }

const S: SealSettings = preload("res://data/seals.tres")
const U: UiSettings = preload("res://data/ui.tres")
const TEXT := 16
const PAD := 8.0
## The hole, the wax and City Hall's columns, as they were drawn for a floor `S.drawn_for` high.
const HOLE: Array[Vector2] = [Vector2(8, 16), Vector2(22, 9), Vector2(36, 13), Vector2(52, 6), Vector2(70, 12),
		Vector2(92, 7), Vector2(112, 13), Vector2(128, 9), Vector2(134, 24), Vector2(128, 40), Vector2(135, 54),
		Vector2(126, 66), Vector2(108, 62), Vector2(92, 69), Vector2(74, 63), Vector2(54, 70), Vector2(36, 64),
		Vector2(18, 68), Vector2(8, 58), Vector2(13, 40)]
const WAX: Array[Vector2] = [Vector2(-2, -36), Vector2(14, -36), Vector2(27, -27), Vector2(34, -14), Vector2(37, 1),
		Vector2(33, 16), Vector2(24, 27), Vector2(11, 34), Vector2(-7, 35), Vector2(-20, 30), Vector2(-32, 21),
		Vector2(-38, 7), Vector2(-36, -8), Vector2(-32, -22), Vector2(-20, -32)]
const COLUMNS: Array[Vector2] = [Vector2(-14, 13), Vector2(14, 13), Vector2(-12, 9), Vector2(-12, -3), Vector2(-4, 9),
		Vector2(-4, -3), Vector2(4, 9), Vector2(4, -3), Vector2(12, 9), Vector2(12, -3), Vector2(-16, -6), Vector2(16, -6),
		Vector2(-16, -6), Vector2(0, -16), Vector2(0, -16), Vector2(16, -6)]
const CRACK: Array[Vector2] = [Vector2(-8, -38), Vector2(2, -14), Vector2(-8, 2), Vector2(6, 16), Vector2(-2, 38)]


## Where everything on the paper is.
class Sheet:
	var paper: Rect2
	## How much larger the hole is than it was drawn, and the wax.
	var scale: float
	var wax_scale: float
	var wax: Vector2
	## With papers, and by hand.
	var slips: Array[Rect2] = []


var rooms: Rooms
var pictures: RoomPictures
var head: Font
var body: Font
var number: Font
## Where the two slips have their place beside the house (SideColumn), in the house's own pixels; empty for none.
var beside: Callable

## What the hand is on.
var hot := On.NOTHING
## What tearing it would make City Hall do from then on; "" for nothing new (ExposureDial.warning).
var warn := ""

var _on: Control
var _slot: Callable     # a place -> its picture with the edge of the floor
var _place: Callable    # a place -> where its picture is
var _held := Vector2.ZERO   # where the paper was taken hold of
var _pull := Vector2.ZERO   # how far it was pulled from there
var _is_held := false
var _gone: FloorSeal     # the one that is coming off
var _gone_from := -1     # and its house
var _torn := false
var _far := 0.0          # how far off it is, 0 to 1
var _move: Tween


func _init(on: Control, slot: Callable, place: Callable) -> void:
	_on = on
	_slot = slot
	_place = place


## Is the hand pulling at the paper.
func is_held() -> bool:
	return _is_held


## The hand is at `at` now, over the house `index`; true when that changes what is shown.
func point_to(index: int, at: Vector2) -> bool:
	var before := hot
	hot = On.NOTHING
	var seal := _seal_of(index)
	if seal:
		var sheet := _sheet(index, seal)
		if sheet.slips[0].has_point(at):
			hot = On.PAPERS_SLIP
		elif sheet.slips[1].has_point(at):
			hot = On.TEAR_SLIP
		else:
			for r in _papers(index, seal):
				if r.has_point(at):
					hot = On.PAPER
	return hot != before


## Take hold of the paper at `at`.
func take(at: Vector2) -> void:
	if _move:
		_move.kill()
	_is_held = true
	_held = at
	_pull = Vector2.ZERO


## The hand pulls it to `at`; true once it tears.
func pull_to(index: int, at: Vector2) -> bool:
	_pull = at - _held
	_on.queue_redraw()
	return _peel(index) >= S.tear_at


## The hand let go before it tore: it falls back.
func let_go() -> void:
	_is_held = false
	_move = _on.create_tween()
	_move.tween_method(func(left: Vector2) -> void:
		_pull = left
		_on.queue_redraw(), _pull, Vector2.ZERO, S.fall_back_seconds)


## The seal of house `index` is off: the paper goes.
func come_off(index: int, seal: FloorSeal, torn: bool) -> void:
	if _move:
		_move.kill()
	_gone = seal
	_gone_from = index
	_torn = torn
	var from := _peel_of(index, seal) if torn else 0.0
	if torn and _pull == Vector2.ZERO:
		_pull = Vector2.RIGHT
	_is_held = false
	hot = On.NOTHING
	_move = _on.create_tween()
	_move.tween_method(func(far: float) -> void:
		_far = far
		_on.queue_redraw(), from, 1.0, (S.tear_seconds if torn else S.open_seconds) * (1.0 - from))
	_move.tween_callback(func() -> void:
		_gone = null
		_pull = Vector2.ZERO
		_on.queue_redraw())


## Over the house `index`; of a house only `shown` like it, no way in.
func draw(index: int, shown := false) -> void:
	var seal := _seal_of(index)
	if seal:
		_draw_seal(index, seal, shown)
	elif _gone and _gone_from == index:
		_draw_going(index)


func _seal_of(index: int) -> FloorSeal:
	return rooms.layout_of(index).seal if index >= 0 else null


# --- Where things are ---

## The sheets of paper on that floor, one on each side of the stairs.
func _papers(index: int, seal: FloorSeal) -> Array[Rect2]:
	var layout := rooms.layout_of(index)
	var out: Array[Rect2] = []
	for sheet in FloorSeal.sheets(layout.columns, layout.stairs[seal.row]):
		out.append((_slot.call(Vector2i(sheet.x, seal.row)) as Rect2).merge(
				_slot.call(Vector2i(sheet.x + sheet.y - 1, seal.row))))
	return out


func _sheet(index: int, seal: FloorSeal) -> Sheet:
	var out := Sheet.new()
	for r in _papers(index, seal):
		if r.intersects(_slot.call(seal.origin)):
			out.paper = r
	out.scale = minf((_place.call(seal.origin) as Rect2).size.y / S.drawn_for, S.largest)
	out.wax_scale = minf(out.scale, 1.0) * S.wax_scale
	var hole_end := out.paper.position.x + HOLE[10].x * out.scale + PAD
	var wax_wide := WAX[4].x * 2.0 * out.wax_scale
	out.wax = Vector2(hole_end + clampf((out.paper.end.x - hole_end) / 2.0, wax_wide / 2.0, wax_wide),
			out.paper.position.y + (_place.call(seal.origin) as Rect2).size.y * 0.48)
	out.slips = _places_of_slips(index, out)
	return out


## Where the two slips would lie: beside the house, one over the other at the height of the seal. Empty without one.
func wanted(index: int) -> Rect2:
	var seal := _seal_of(index)
	if seal == null:
		return Rect2()
	var slip := Vector2(_slip_wide(index), S.slip.y)
	var last := _slot.call(Vector2i(rooms.layout_of(index).columns - 1, seal.row)) as Rect2
	return Rect2(last.end.x + S.slip_beside, last.get_center().y - slip.y - S.slip_gap / 2.0, slip.x, slip.y * 2.0 + S.slip_gap)


## The two slips lie in the place they were given beside the house; where there is none, side by side under
## the sealed floor.
func _places_of_slips(index: int, sheet: Sheet) -> Array[Rect2]:
	var slip := Vector2(_slip_wide(index), S.slip.y)
	var both := beside.call() as Rect2
	var step := Vector2(0.0, slip.y + S.slip_gap)
	if not both.has_area():
		step = Vector2(slip.x + S.slip_gap, 0.0)
		both.position = Vector2(clampf(sheet.wax.x - slip.x - S.slip_gap / 2.0, PAD, _on.size.x - slip.x * 2.0 - S.slip_gap - PAD),
				sheet.paper.end.y + S.slip_gap)
	return [Rect2(both.position, slip), Rect2(both.position + step, slip)]


## The slips are as wide as the longer of their lines wants.
func _slip_wide(index: int) -> float:
	var open := IconText.width(_price_line(index), number, TEXT + 1) \
			+ body.get_string_size(S.open_words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT).x + 6.0
	var tear := maxf(IconText.width("{eye} " + rooms.seals.why_not_tear(index), body, TEXT),
			body.get_string_size(warn, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT).x)
	return maxf(S.slip.x, maxf(open, tear) + S.slip_pad * 2.0)


## "{paper} 60", or "{paper} 41 of 60" when that is all there is.
func _price_line(index: int) -> String:
	var price := roundi(rooms.seals.price())
	return "{paper} %d" % price if rooms.seals.why_not_open(index) == "" \
			else "{paper} %d of %d" % [floori(rooms.seals.faith.belief_pool), price]


## How much of the floor's width the paper was pulled off it.
func _peel(index: int) -> float:
	return _peel_of(index, _seal_of(index)) if _seal_of(index) else 0.0


func _peel_of(index: int, seal: FloorSeal) -> float:
	return clampf(_pull.length() / _whole(index, seal), 0.0, 1.0)


func _whole(index: int, seal: FloorSeal) -> float:
	var wide := 0.0
	for r in _papers(index, seal):
		wide += r.size.x
	return wide


# --- Drawing ---

func _draw_seal(index: int, seal: FloorSeal, shown: bool) -> void:
	var sheet := _sheet(index, seal)
	var peel := _peel(index)
	if peel > 0.0:
		_draw_behind(seal, S.dusty)
		_draw_peeled(index, seal, sheet, peel)
		if _is_held:
			_draw_number(_held + _pull + S.beside_glove, _watched())
		return
	for r in _papers(index, seal):
		_draw_paper(r)
	_draw_hole(seal, sheet)
	_draw_dashes(seal, sheet)
	_draw_words(seal, sheet)
	draw_wax(_on, sheet.wax, sheet.wax_scale)
	if shown:
		return
	_draw_slips(index, sheet)
	if hot != On.NOTHING:
		_draw_label(Vector2(sheet.paper.position.x + PAD, sheet.paper.position.y - S.label_up), S.reason)
	match hot:
		On.PAPERS_SLIP:
			_draw_number(_under(sheet), "{paper} %d → " % rooms.seals.faith.belief_pool,
					str(roundi(rooms.seals.faith.belief_pool - rooms.seals.price())) if rooms.seals.why_not_open(index) == "" else "")
		On.TEAR_SLIP:
			if rooms.seals.why_not_tear(index) == "":
				_draw_number(_under(sheet), _watched())


## The paper on its way off, over the room that is yours now.
func _draw_going(index: int) -> void:
	var sheet := _sheet(index, _gone)
	if _torn:
		_draw_behind(_gone, Color(S.dusty, 1.0 - _far))
		_draw_peeled(index, _gone, sheet, _far)
		return
	var crack := clampf(_far / S.crack_share, 0.0, 1.0)
	var slid := clampf((_far - S.crack_share) / (1.0 - S.crack_share), 0.0, 1.0)
	_draw_behind(_gone, Color(S.dusty, 1.0 - slid))
	for r in _papers(index, _gone):
		var down := r.size.y * slid * slid
		_draw_paper(r.grow_individual(0.0, -down, 0.0, 0.0))
	if slid == 0.0:
		_draw_hole(_gone, sheet)
	_draw_dust(sheet.paper, slid)
	for half: float in [-1.0, 1.0]:
		draw_wax(_on, sheet.wax + Vector2(half * S.crack_wide * crack, S.wax_falls * slid * slid), sheet.wax_scale,
				half, half * crack * 0.12 + half * slid)


## All of the paper but the `peel` that is off: the edge follows the hand, and the wax goes with it.
func _draw_peeled(index: int, seal: FloorSeal, sheet: Sheet, peel: float) -> void:
	var right := _pull.x >= 0.0
	for r in _papers(index, seal):
		var off := r.size.x * minf(peel, 1.0)
		var left := r.grow_side(SIDE_LEFT, -off) if right else r.grow_side(SIDE_RIGHT, -off)
		if left.size.x <= 1.0:
			continue
		_draw_paper(left)
		_draw_curl(left, right)
	if seal == _gone:
		draw_wax(_on, sheet.wax + Vector2(signf(_pull.x) * peel, -sin(peel * PI)) * S.wax_flies, sheet.wax_scale, 0.0, peel * TAU)
		_draw_dust(sheet.paper, peel)
	elif absf(sheet.wax.x - (sheet.paper.position.x if right else sheet.paper.end.x)) > sheet.paper.size.x * peel:
		draw_wax(_on, sheet.wax, sheet.wax_scale)


## The torn edge of what is left of the paper, rolled up.
func _draw_curl(paper: Rect2, at_left: bool) -> void:
	var x := paper.position.x if at_left else paper.end.x
	var way := 1.0 if at_left else -1.0
	var roll := PackedVector2Array()
	for k in 9:
		roll.append(Vector2(x - way * (2.0 + 5.0 * (k % 2) + 3.0 * (k % 3)), paper.position.y + paper.size.y * k / 8.0))
	roll.append(Vector2(x + way * S.curl, paper.end.y))
	roll.append(Vector2(x + way * S.curl * 0.7, paper.position.y))
	_on.draw_set_transform(Vector2(way * 5.0, 3.0))
	_on.draw_colored_polygon(roll, U.paper_shadow)
	_on.draw_set_transform(Vector2.ZERO)
	_on.draw_colored_polygon(roll, S.torn_edge)


func _draw_paper(r: Rect2) -> void:
	if r.size.y < 2.0:
		return
	_on.draw_rect(r, S.paper)
	_on.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.22)), S.paper_dark)
	var step := 0
	while step * 60.0 < r.size.x - 30.0:   # old folds, always the same ones
		var from := r.position + Vector2(step * 60.0 + 12.0, fposmod(step * 43.0, r.size.y))
		var line := PackedVector2Array([from, from + Vector2(40.0 + step % 4 * 7.0, (18.0 + step % 5 * 2.0) * (-1.0 if step % 2 else 1.0))])
		line.append(line[1] + Vector2(26.0, (step % 3 - 1) * 22.0))
		for k in line.size():
			line[k] = line[k].clamp(r.position, r.end)
		_on.draw_polyline(line, S.fold_dark if step % 2 else S.fold_light, 1.5, true)
		step += 1
	var bays := maxi(roundi(r.size.x / S.sheet), 1)
	for k in range(1, bays):
		var x := r.position.x + r.size.x * k / bays
		_on.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), S.seam, 1.5)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]:
		var size := S.old_tape.min(r.size)
		_on.draw_rect(Rect2(r.position + (r.size - size) * corner, size), S.old_tape_color)
	_on.draw_rect(r, S.edge, false, 2.0)


## The torn place at the left of the paper, and the room in it.
func _draw_hole(seal: FloorSeal, sheet: Sheet) -> void:
	var hole := PackedVector2Array()
	for p in HOLE:
		hole.append(sheet.paper.position + p * sheet.scale)
	_on.draw_set_transform(Vector2(3.0, 4.0))
	_on.draw_colored_polygon(hole, S.torn_edge)
	_on.draw_set_transform(Vector2.ZERO)
	var picture := pictures.picture(seal.kind)
	if picture == null:
		_on.draw_colored_polygon(hole, seal.kind.color.darkened(0.4))
		return
	var room := _room(seal)
	room.position.x = sheet.paper.position.x   # the hole shows its near end, wherever it stands
	var low := DraftPainter.lowered(room, picture.get_size())
	var at := PackedVector2Array()
	for p in hole:
		var q := (p - room.position) / room.size
		at.append(Vector2(q.x, low + q.y * (1.0 - low)))
	_on.draw_colored_polygon(hole, S.dusty, at, picture)


## All of the room behind the paper; beside it is the bare wall that is drawn there anyway.
func _draw_behind(seal: FloorSeal, tint: Color) -> void:
	var picture := pictures.picture(seal.kind)
	if picture == null:
		return
	var room := _room(seal)
	var low := DraftPainter.lowered(room, picture.get_size())
	var whole := picture.get_size()
	_on.draw_texture_rect_region(picture, room, Rect2(0.0, low * whole.y, whole.x, (1.0 - low) * whole.y), tint)


func _room(seal: FloorSeal) -> Rect2:
	return (_place.call(seal.origin) as Rect2).merge(_place.call(seal.origin + Vector2i(seal.kind.cells.size() - 1, 0)))


## Which places the room takes, where that isn't all of them.
func _draw_dashes(seal: FloorSeal, sheet: Sheet) -> void:
	var r := (_slot.call(seal.origin) as Rect2).merge(_slot.call(seal.origin + Vector2i(seal.kind.cells.size() - 1, 0)))
	if absf(r.size.x - sheet.paper.size.x) < 2.0:
		return
	r = r.grow(-4.0)
	var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for k in 4:
		_on.draw_dashed_line(corners[k], corners[(k + 1) % 4], S.dashes, 2.0, 8.0)


## Under the hole: the room's name and what it gives.
func _draw_words(seal: FloorSeal, sheet: Sheet) -> void:
	var at := Vector2(sheet.paper.position.x + PAD * 1.5, sheet.paper.end.y - S.words_up)
	_on.draw_string(head, at, seal.kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, U.ink)
	at.x += head.get_string_size(seal.kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT).x + 6.0
	IconText.draw(_on, at, gives_of(seal.kind), number, TEXT - 1, U.ink)


## What a room gives, as short as it can be said.
static func gives_of(kind: RoomKind) -> String:
	return "+%d{person}+%d{pull}" % [kind.residents, roundi(kind.points)] if kind.residents > 0 else RoomSigns.made(kind)


## City Hall's wax on `on`; `half` -1 or 1 is one side of it where it cracked, 0 the whole.
static func draw_wax(on: CanvasItem, at: Vector2, large: float, half := 0.0, turn := 0.0) -> void:
	var round_it := PackedVector2Array(WAX)
	if half != 0.0:
		var crack := PackedVector2Array(CRACK)   # from the top down; round the right side it comes back up
		if half > 0.0:
			crack.reverse()
		round_it = PackedVector2Array(WAX.slice(1, 8) if half > 0.0 else WAX.slice(8))
		round_it.append_array(crack)
	on.draw_set_transform(at + Vector2(3.0, 5.0) * large, turn, Vector2.ONE * large)
	on.draw_colored_polygon(round_it, Color(0.0, 0.0, 0.0, 0.4))
	on.draw_set_transform(at, turn, Vector2.ONE * large)
	on.draw_colored_polygon(round_it, S.wax_planner)
	if half == 0.0:
		on.draw_circle(Vector2.ZERO, 24.0, S.wax_planner_dark)
		on.draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 32, S.wax_planner_ring, 2.0, true)
		on.draw_polyline(PackedVector2Array([Vector2(-28, -16), Vector2(-20, -26), Vector2(-8, -31), Vector2(6, -31)]),
				Color(S.wax_planner_light, 0.8), 4.0, true)
	for k in range(0, COLUMNS.size(), 2):
		if half == 0.0 or (COLUMNS[k].x + COLUMNS[k + 1].x) * half > 0.0:
			on.draw_line(COLUMNS[k], COLUMNS[k + 1], S.wax_planner_light, 2.6, true)
	on.draw_set_transform(Vector2.ZERO)


## The dust that blows out as the paper goes.
func _draw_dust(r: Rect2, far: float) -> void:
	if far <= 0.0 or far >= 1.0:
		return
	for k in S.puffs:
		var side := fposmod(k * 0.37, 1.0)
		var at := Vector2(lerpf(r.position.x, r.end.x, side), r.end.y - r.size.y * 0.3 * fposmod(k * 0.61, 1.0))
		at += Vector2((side - 0.5) * 60.0, -30.0 * fposmod(k * 0.83, 1.0)) * far
		_on.draw_circle(at, (8.0 + 14.0 * far) * (0.7 + 0.6 * fposmod(k * 0.29, 1.0)), Color(S.dust, S.dust.a * (1.0 - far)))


# --- The slips and the numbers ---

func _draw_slips(index: int, sheet: Sheet) -> void:
	var seals := rooms.seals
	for slip in sheet.slips:
		_draw_string(slip, sheet)
	var short := seals.why_not_open(index) != ""
	var ink := _draw_slip(sheet.slips[0], short, hot == On.PAPERS_SLIP)
	var y := sheet.slips[0].get_center().y + TEXT * 0.36
	var x := IconText.draw(_on, Vector2(sheet.slips[0].position.x + S.slip_pad, y), _price_line(index), number, TEXT + 1, ink)
	_on.draw_string(body, Vector2(x + 6.0, y), S.open_words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, ink)
	var watched := seals.why_not_tear(index) != ""
	ink = _draw_slip(sheet.slips[1], watched, hot == On.TEAR_SLIP)
	y = sheet.slips[1].get_center().y + TEXT * 0.36
	x = sheet.slips[1].position.x + S.slip_pad
	if watched:
		IconText.draw(_on, Vector2(x, y - 9.0), "{eye} " + seals.why_not_tear(index), body, TEXT, ink)
		_on.draw_string(number, Vector2(x, y + 10.0), S.watched_until % roundi(S.tear_gate * 100.0),
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, ink)
		return
	if warn != "":
		y -= 9.0
		_on.draw_string(body, Vector2(x, y + 19.0), warn, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, ink)
	x = IconText.draw(_on, Vector2(x, y), "{hand} %s {eye}" % S.tear_words, body, TEXT, ink)
	_on.draw_string(number, Vector2(x + 2.0, y), "+%d%%" % roundi(S.tear_exposure * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT + 1, U.red)


## The string from a slip to the seal it is about.
func _draw_string(slip: Rect2, sheet: Sheet) -> void:
	var is_beside := slip.position.x > sheet.paper.end.x
	var from := Vector2(slip.position.x if is_beside else slip.get_center().x, slip.get_center().y if is_beside else slip.position.y)
	Ink.tie(_on, from, sheet.wax + sheet.wax.direction_to(from) * WAX[4].x * sheet.wax_scale)


## A slip of paper; returns the ink for it.
func _draw_slip(r: Rect2, grey: bool, is_hot: bool) -> Color:
	_on.draw_rect(Rect2(r.position + Vector2(2.0, 4.0), r.size), U.paper_shadow)
	_on.draw_rect(r, S.slip_grey if grey else U.yellow if is_hot else S.slip_paper)
	_on.draw_rect(r, S.slip_grey_edge if grey else U.ink, false, 2.0)
	return S.slip_grey_ink if grey else U.ink


## "{eye} 35% → 65%", the first part of it.
func _watched() -> String:
	return "{eye} %d%% → " % roundi(rooms.seals.faith.exposure * 100.0)


## Under the second slip, at its right end.
func _under(sheet: Sheet) -> Vector2:
	return sheet.slips[1].end + Vector2(0.0, 8.0)


## A number of the player's and what it becomes: the exposure, in red, where nothing else is said.
## At `at` is its upper right corner, or while the paper is pulled its left one.
func _draw_number(at: Vector2, before: String, after := "?") -> void:
	if after == "":
		return
	var ink := U.ink
	if after == "?":
		after = "%d%%" % roundi(minf(rooms.seals.faith.exposure + S.tear_exposure, 1.0) * 100.0)
		ink = U.red
	var wide := IconText.width(before, number, TEXT) + number.get_string_size(after, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT).x
	var r := Rect2(at - Vector2(0.0 if _is_held else wide + PAD * 2.0, 0.0), Vector2(wide + PAD * 2.0, 28.0))
	r.position = r.position.clamp(Vector2.ZERO, _on.size.max(at) - r.size)   # or with the slips beside the house
	_on.draw_rect(Rect2(r.position + Vector2(3.0, 4.0), r.size), U.paper_shadow)
	_on.draw_rect(r, U.note_paper)
	var x := IconText.draw(_on, Vector2(r.position.x + PAD, r.position.y + 20.0), before, number, TEXT, U.ink)
	_on.draw_string(number, Vector2(x, r.position.y + 20.0), after, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, ink)


func _draw_label(at: Vector2, words: String) -> void:
	var r := Rect2(at, Vector2(body.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT).x + PAD * 2.0, 24.0))
	_on.draw_rect(Rect2(r.position + Vector2(2.0, 3.0), r.size), U.paper_shadow)
	_on.draw_rect(r, U.yellow)
	_on.draw_rect(r, U.ink, false, 1.5)
	_on.draw_string(body, r.position + Vector2(PAD, 18.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, U.ink)
