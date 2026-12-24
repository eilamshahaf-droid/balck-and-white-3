class_name PeopleNames
extends RefCounted
## Who the peg under the hand is: a scrap of tape over the head with a name and one line of what they do.
## The family that signs a house's petition (Population.head_of) lives in its first home; everybody else is
## called what their place in the house says, so nobody changes names between two looks. Whoever stands in a shop
## is somebody of the homes above it.

const S: PeopleSettings = preload("res://data/people.tres")
const U: UiSettings = preload("res://data/ui.tres")
const RANKS: UnitSettings = preload("res://data/units.tres")

## Somebody who stands on the picture: in the `seat` of a room, or on a crate where `piece` is null.
class Stood:
	var piece: BuildingLayout.Piece
	var seat := 0
	var body := Rect2()

## What the tape says; `at_house` with the plate of the house behind it.
class Who:
	var name := ""
	var line := ""
	var at_house := false

var rooms: Rooms
var population: Population
var head: Font
var body: Font
## The one under the hand, or null.
var hot: Stood

var _on: Control
var _index := -1
var _all: Array[Stood] = []


func _init(on: Control) -> void:
	_on = on


## The house is drawn anew.
func begin(index: int) -> void:
	_index = index
	_all.clear()


## The people of `piece` stand at `feet` (PegPeople), as tall as z says; an empty seat has nobody (PegPeople.seats_of).
func stand(piece: BuildingLayout.Piece, feet: Array[Vector3], seats: Array[Vector2i], wide: float) -> void:
	for k in feet.size():
		if seats[k].x == 0:   # still missing
			continue
		var one := Stood.new()
		one.piece = piece
		one.seat = k
		one.body = _body_at(feet[k], wide)
		_all.append(one)


## They sit on a crate; so many sit on others already.
func sit(feet: Array[Vector3], before: int, wide: float) -> void:
	for k in feet.size():
		var one := Stood.new()
		one.seat = before + k
		one.body = _body_at(feet[k], wide)
		_all.append(one)


func _body_at(foot: Vector3, wide: float) -> Rect2:
	var across := maxf(foot.z * wide, S.name_reach)
	return Rect2(foot.x - across / 2.0, foot.y - foot.z, across, foot.z)


## The hand is at `at`, or off everybody where it `is_busy`; true when it is on somebody else now.
func point_to(at: Vector2, is_busy: bool) -> bool:
	var now: Stood = null
	if not is_busy:
		for one in _all:
			if one.body.has_point(at) and (now == null
					or absf(one.body.get_center().x - at.x) < absf(now.body.get_center().x - at.x)):
				now = one
	var is_still := now == hot or now != null and hot != null and now.piece == hot.piece and now.seat == hot.seat
	hot = now
	return not is_still


## The tape over the head of whoever is under the hand, beside whatever is `over` the house there.
func draw(over: Rect2) -> void:
	if hot == null:
		return
	var who := who_is(hot.piece, hot.seat)
	var number := rooms.districts.number_of(_index) if who.at_house else 0
	var pad := S.name_pad
	var line_wide := body.get_string_size(who.line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.line_font).x
	var wide := maxf(head.get_string_size(who.name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.name_font).x,
			line_wide + (U.plate_size.x + 6.0 if number > 0 else 0.0))
	var paper := Rect2(Vector2.ZERO, Vector2(wide, S.name_font + U.plate_size.y + 2.0) + pad * 2.0)
	paper.position = Vector2(hot.body.get_center().x - paper.size.x / 2.0, hot.body.position.y - paper.size.y - S.name_over)
	paper.position.x = clampf(paper.position.x, 0.0, maxf(_on.size.x - paper.size.x, 0.0))
	paper.position.y = maxf(paper.position.y, 0.0)
	if paper.intersects(over):
		paper.position.x = over.position.x - paper.size.x if paper.get_center().x < over.get_center().x else over.end.x
	Ink.paper(_on, paper, U.note_paper)
	var left := paper.position.x + pad.x
	_on.draw_string(head, Vector2(left, paper.position.y + pad.y + S.name_font * 0.85), who.name,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.name_font, U.ink)
	var plate := Rect2(Vector2(left + line_wide + 6.0, paper.end.y - pad.y - U.plate_size.y), U.plate_size)
	_on.draw_string(body, Vector2(left, plate.get_center().y + S.line_font * 0.35), who.line,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.line_font, U.ink)
	if number > 0:
		HousePlate.draw_on(_on, plate, str(number))


## Who is in the `seat` of `piece`, or number `seat` of those who have no room yet.
func who_is(piece: BuildingLayout.Piece, seat: int) -> Who:
	var at := Vector2i(-1, seat)   # which home, by its number among the rooms, and who in it
	var pieces := rooms.layout_of(_index).pieces
	if piece and (piece.kind.residents > 0 or piece.tenant and seat == 0):
		at.x = pieces.find(piece)
	elif piece:
		at = _worker(pieces, piece, seat)
	var home: BuildingLayout.Piece = pieces[at.x] if at.x >= 0 else null
	var who := Who.new()
	var is_home := piece == null or piece == home
	if home and home.tenant:
		var last := S.last_name(hash([_index, home.origin]))
		who.name = "%s %s" % [S.address(hash([_index, home.origin, at.y])), last]
		if is_home:
			who.line = S.came_with_it if rooms.districts.is_guest(_index) else S.not_moving
			return who
	else:
		var family := _family_in(pieces, home)
		if at.y < family.size():
			who.name = family[at.y].full_name()
			if family[at.y].rank > Resident.Rank.BELIEVER:
				who.line = S.of_yours % RANKS.title(family[at.y].rank)
				return who
		elif home:
			var first := hash([_index, home.origin])
			who.name = "%s %s" % [S.first_name(first + at.y * 7), family[0].last_name if family else S.last_name(first)]
		else:
			who.name = "%s %s" % [S.first_name(hash([_index, at.y])), S.last_name(hash([at.y, _index]))]
	if home == null:
		who.line = S.no_room
	elif rooms.districts.is_gift(_index):
		who.line = S.lights_candles
	else:
		var job := _job_of(pieces, at)
		who.line = job.job if job else S.no_work
		who.at_house = job != null
	return who


## The family of the petition, where it is `home` to them: the first home of the house, or the crates without one.
func _family_in(pieces: Array[BuildingLayout.Piece], home: BuildingLayout.Piece) -> Array[Resident]:
	var theirs: BuildingLayout.Piece = null
	for piece in pieces:
		if theirs == null and piece.kind.residents > 0 and not piece.tenant:
			theirs = piece
	var out: Array[Resident] = []
	return population.family_of(rooms.districts.buildings[_index]) if home == theirs else out


## Everybody of the homes in the order they are put to work, as home and seat: those of level 2 (`skilled`) or the
## others, the tenants last.
func _hands(pieces: Array[BuildingLayout.Piece], skilled: bool) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for tenants: bool in [false, true]:
		for n in pieces.size():
			var kind := pieces[n].kind
			if pieces[n].tenant == tenants and kind.residents > 0 and (kind.level > 1) == skilled:
				for k in pieces[n].living:
					out.append(Vector2i(n, k))
	return out


## Who works in the `seat` of `shop`, as home and seat.
func _worker(pieces: Array[BuildingLayout.Piece], shop: BuildingLayout.Piece, seat: int) -> Vector2i:
	var low := _hands(pieces, false)
	var high := _hands(pieces, true)
	for piece in pieces:
		for k in piece.kind.seats():
			var one := _next(piece, k, low, high)
			if piece == shop and k == seat:
				return one
	return Vector2i(-1, seat)


## The room `whom` works in, or null.
func _job_of(pieces: Array[BuildingLayout.Piece], whom: Vector2i) -> RoomKind:
	var low := _hands(pieces, false)
	var high := _hands(pieces, true)
	for piece in pieces:
		for k in piece.kind.seats():
			if _next(piece, k, low, high) == whom:
				return piece.kind
	return null


## Takes whoever works in the seat `k` of `piece` off the lists; (-1, k) for an empty one.
func _next(piece: BuildingLayout.Piece, k: int, low: Array[Vector2i], high: Array[Vector2i]) -> Vector2i:
	var is_skilled := k >= piece.kind.workers
	var is_there := k - piece.kind.workers < piece.skilled if is_skilled else k < piece.working - piece.skilled
	if not is_there:
		return Vector2i(-1, k)
	var first := high if is_skilled or low.is_empty() else low
	return first.pop_front() if not first.is_empty() else Vector2i(-1, k)
