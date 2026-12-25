class_name HeadCards
extends RefCounted
## Whoever City Hall has out in the street, as the player sees them from high up (DeskFrame.is_high): only their heads
## on a small white card with a red foot, on a short stick to their rings. Those who stand close together share one. A
## card looks for a place where it lies on nobody's ring, and keeps its side as long as that is free. InspectorSigns
## has them; the player's own Fixer (PeopleMarks) finds his place here too.

const S: UiSettings = preload("res://data/ui.tres")

class Card:
	var men: Array[Inspector] = []
	var rect := Rect2()


var cards: Array[Card] = []
## Where the ring of everybody lies who has one, the player's own too.
var rings: Array[Rect2] = []

var _frame: DeskFrame
var _camera: Camera3D
var _sides: Dictionary[int, int] = {}   # instance id of who stands there -> the side of him his card is on


func _init(frame: DeskFrame, camera: Camera3D) -> void:
	_frame = frame
	_camera = camera


## Give all of `men`, who are in sight, a place on a card.
func place(men: Array[Inspector]) -> void:
	cards.clear()
	for man in men:
		var at := foot_of(man)
		var near: Array[Card] = cards.filter(func(one: Card) -> bool: return one.men.any(func(other: Inspector) -> bool:
				return foot_of(other).distance_to(at) < S.high_near))
		var card: Card = near[0] if not near.is_empty() else Card.new()
		if near.is_empty():
			cards.append(card)
		card.men.append(man)
		for other in near.slice(1):   # he stands between them
			card.men.append_array(other.men)
			cards.erase(other)
	for card in cards:
		_sort(card.men)
		var middle := Vector2.ZERO
		for man in card.men:
			middle += foot_of(man) / card.men.size()
		var others: Array[Rect2] = []
		for other in cards:
			if other != card and other.rect.has_area():
				others.append(other.rect)
		card.rect = beside(middle, Vector2(S.high_head * card.men.size() + 8.0, S.high_head + S.high_foot + 4.0),
				card.men[0].get_instance_id(), others)


## From left to right as they stand, but those after one house together.
func _sort(men: Array[Inspector]) -> void:
	var first: Dictionary[Node3D, float] = {}
	for man in men:
		first[man.building] = minf(first.get(man.building, INF), foot_of(man).x)
	men.sort_custom(func(a: Inspector, b: Inspector) -> bool:
		if a.building != b.building:
			return first[a.building] < first[b.building]
		if has_plate(a) != has_plate(b):
			return has_plate(a)
		return foot_of(a).x < foot_of(b).x)


## Does he need a plate with the house he is after: not at its door, asleep, giving up on the way, or the clerk.
static func has_plate(man: Inspector) -> bool:
	return not (man is Clerk or man.arrived or man.is_asleep or man.gives_up())


## Do `a` and `b` share one plate.
static func are_alike(a: Inspector, b: Inspector) -> bool:
	return has_plate(a) and has_plate(b) and a.building == b.building


## Forget who isn't there any more.
func forget() -> void:
	cards.clear()
	_sides.clear()


## The place for a card of `room` that says who stands at `foot`, off everybody's ring and the papers `but`: a `stick` from
## a ring of `radius`.
func beside(foot: Vector2, room: Vector2, who: int, but: Array[Rect2], radius := S.high_ring, stick := S.high_stick) -> Rect2:
	var out := Vector2(radius, radius * flatness(_camera)) + Vector2.ONE * stick + room / 2.0
	var ways: Array[Vector2] = [Vector2(0.0, -1.0), Vector2(0.8, -0.9), Vector2(-0.8, -0.9), Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)]
	var best := Rect2()
	var least := INF
	var side := 0
	for k in ways.size():
		var at := Rect2(foot + ways[k] * out - room / 2.0, room)
		var r := _frame.inside(at, Vector2.INF)
		var harm := r.position.distance_to(at.position) * room.y + k * 4.0
		for other: Rect2 in rings + but + [_frame.appeal_label.rect()]:
			harm += r.intersection(other).get_area() * 3.0
		if _sides.get(who, -1) == k:
			harm -= room.x * room.y * S.open_stays
		if harm < least:
			least = harm
			best = r
			side = k
	_sides[who] = side
	return best


## `r` moved the shortest way off every ring.
func off_rings(r: Rect2) -> Rect2:
	var best := r
	var least := INF
	if not _is_on_ring(r):
		return r
	for ring in rings:
		for at: Vector2 in [Vector2(r.position.x, ring.position.y - r.size.y - 2.0), Vector2(r.position.x, ring.end.y + 2.0),
				Vector2(ring.position.x - r.size.x - 2.0, r.position.y), Vector2(ring.end.x + 2.0, r.position.y)]:
			var far := at.distance_squared_to(r.position)
			if far < least and not _is_on_ring(Rect2(at, r.size)):
				least = far
				best = Rect2(at, r.size)
	return best


func _is_on_ring(r: Rect2) -> bool:
	return rings.any(func(ring: Rect2) -> bool: return ring.intersects(r))


## The card at `at` on the screen, or null.
func card_at(at: Vector2) -> Card:
	for card in cards:
		if card.rect.has_point(at):
			return card
	return null


func card_of(man: Inspector) -> Card:
	for card in cards:
		if card.men.has(man):
			return card
	return null


func foot_of(man: Node3D) -> Vector2:
	return _camera.unproject_position(man.global_position)


func ring_of(man: Node3D, radius: float) -> Rect2:
	var half := Vector2(radius, radius * flatness(_camera))
	return Rect2(foot_of(man) - half, half * 2.0)


## How flat a ring on the ground looks from `camera`.
static func flatness(camera: Camera3D) -> float:
	return maxf(absf(camera.global_basis.z.y), 0.2)


## The short stick from card `r` to the ring round `foot`.
static func draw_stick(on: Control, camera: Camera3D, r: Rect2, foot: Vector2) -> void:
	var from := foot.clamp(r.position, r.end)
	var to := on_ring(camera, r, foot, S.high_ring)
	draw_pole(on, from, to, S.high_pole)


## A pole from `from` to `to`, under all paper, with a dot of radius `dot` at its foot.
static func draw_pole(on: Control, from: Vector2, to: Vector2, wide: float, dot := 0.0) -> void:
	UnderPaper.add(on, func(low: CanvasItem) -> void:
		low.draw_line(from, to, S.ink, wide + 3.0, true)
		low.draw_line(from, to, S.sign_pole, wide, true)
		if dot > 0.0:
			low.draw_circle(to, dot + 1.5, S.ink, true, -1.0, true)
			low.draw_circle(to, dot, S.sign_pole, true, -1.0, true))


## Where the ring of `radius` round `foot` is nearest to card `r`.
static func on_ring(camera: Camera3D, r: Rect2, foot: Vector2, radius: float) -> Vector2:
	var flat := Vector2(1.0, flatness(camera))
	return foot + ((foot.clamp(r.position, r.end) - foot) / flat).normalized() * radius * flat


## Card `r` with these `heads` on it, those of `gone` grey: `foot` is the colour of its foot.
static func draw_card(on: CanvasItem, r: Rect2, heads: Array[Texture2D], paper: Color, foot: Color, hot: bool,
		gone: Array[int] = []) -> void:
	if hot:
		on.draw_rect(r.grow(5.0), S.ink)
		on.draw_rect(r.grow(4.0), S.yellow)
	on.draw_rect(r, paper)
	on.draw_rect(Rect2(r.position.x, r.end.y - S.high_foot, r.size.x, S.high_foot), foot)
	on.draw_rect(r, S.ink, false, 2.0)
	for k in heads.size():
		on.draw_texture_rect(heads[k], Rect2(r.position + Vector2(4.0 + S.high_head * k, 2.0), Vector2.ONE * S.high_head), false,
				S.gone_head if gone.has(k) else Color.WHITE)
