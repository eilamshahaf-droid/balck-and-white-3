class_name NearCards
extends RefCounted
## Men of City Hall's whose signs would lie on each other share one white card, from near: a head for each of them, the
## number of the house they are after under those who go there, and one glove for all. Every head is a handle, and the
## glove takes the first of them; under the hand a head stands higher, on yellow. Those at the door of one house have a
## card over its roof, their heads in dark doorways. InspectorSigns has them; from high up there are HeadCards instead.

const S: UiSettings = preload("res://data/ui.tres")

class Card:
	var men: Array[Inspector] = []
	var runs := PackedInt32Array()   # which run of heads each belongs to: those after one house, or asleep
	var rect := Rect2()
	var house: Node3D   # at whose door they stand; null in the street


var cards: Array[Card] = []

var _frame: DeskFrame
var _camera: Camera3D
var _heads: HeadCards
var _before: Array[Card] = []


func _init(frame: DeskFrame, camera: Camera3D, heads: HeadCards) -> void:
	_frame = frame
	_camera = camera
	_heads = heads


func clear() -> void:
	_before = cards
	cards = []


## The card at the door of `house` with these `men`, on the post over its roof `roof`.
func hang(house: Node3D, men: Array, roof: Vector2) -> void:
	var card := _new_card(men)
	card.house = house
	var room := _room_of(card)
	card.rect = _frame.posts.at(house, RoofPosts.Rank.MAN, Rect2(roof - Vector2(room.x / 2.0, S.pin_string + room.y), room), roof)
	_frame.posts.hang(house, RoofPosts.Rank.MAN, card.rect)


## Whoever of `men`, on their way, would have a sign on another's (`alone` is where each would stand) goes on a card. Returns
## the others.
func gather(men: Array[Inspector], alone: Dictionary[Inspector, Rect2]) -> Array[Inspector]:
	var groups: Array[Array] = []
	for man in men:
		var near := groups.filter(func(those: Array) -> bool: return those.any(func(other: Inspector) -> bool:
				return alone[other].grow(S.near_stays if _were_together(man, other) else 0.0).intersects(alone[man])))
		var all: Array = [man]
		for those: Array in near:   # he stands between them
			all.append_array(those)
			groups.erase(those)
		groups.append(all)
	var out: Array[Inspector] = []
	for group in groups:
		if group.size() == 1:
			out.append(group[0])
			continue
		var card := _new_card(group)
		var middle := Vector2.ZERO
		for man in card.men:
			middle += _heads.foot_of(man) / card.men.size()
		var others: Array[Rect2] = []
		others.assign(cards.filter(func(other: Card) -> bool: return other.rect.has_area()).map(func(other: Card) -> Rect2: return other.rect))
		card.rect = _heads.beside(middle, _room_of(card), card.men[0].get_instance_id(), others, S.alert_ring, S.near_stick)
		var held := _under_mouse(card.men)
		if held:
			card.rect = held.rect
	return out


func card_at(at: Vector2) -> Card:
	for card in cards:
		if card.rect.has_point(at):
			return card
	return null


## Where the head of `man` is; empty when he has a sign of his own.
func cell_of(man: Inspector) -> Rect2:
	for card in cards:
		var k := card.men.find(man)
		if k >= 0:
			return _cell(card, k)
	return Rect2()


## Whom a press at `at` takes, or null: the man whose head is there, and beside the heads the first one.
func man_at(at: Vector2) -> Inspector:
	var card := card_at(at)
	if card == null:
		return null
	for k in card.men.size():
		if is_instance_valid(card.men[k]) and _cell(card, k).has_point(at):
			return card.men[k]
	return card.men[0] if is_instance_valid(card.men[0]) else null


## Everybody's card on `on`; `caught` is the man under the hand, `plate` says what is written of the house one is after.
func draw(on: Control, caught: Node3D, plate: Callable, clock: String) -> void:
	for card in cards:
		_draw_stick(on, card, caught)
	for card in cards:
		_draw_card(on, card, caught, plate, clock)


func _were_together(a: Inspector, b: Inspector) -> bool:
	return _before.any(func(card: Card) -> bool: return card.men.has(a) and card.men.has(b))


## Those after one house stand together, the first to be there first, and whoever sleeps comes last.
func _new_card(men: Array) -> Card:
	var card := Card.new()
	card.men.assign(men)
	var held := _under_mouse(card.men)
	if held:
		card.men.assign(held.men)
	else:
		_sort(card.men)
	for k in card.men.size():
		var goes_on := k > 0 and card.men[k].is_asleep == card.men[k - 1].is_asleep \
				and (card.men[k].is_asleep or card.men[k].building == card.men[k - 1].building) \
				and card.men[k].gives_up() == card.men[k - 1].gives_up()
		card.runs.append(0 if k == 0 else card.runs[k - 1] + int(not goes_on))
	cards.append(card)
	return card


## The card of just these `men` that the hand is on: it stands still, and so does everybody on it.
func _under_mouse(men: Array[Inspector]) -> Card:
	var mouse := _frame.outline.get_local_mouse_position()
	for card in _before:
		if card.rect.has_point(mouse) and card.men.size() == men.size() and men.all(card.men.has):
			return card
	return null


func _sort(men: Array[Inspector]) -> void:
	var first: Dictionary[Node3D, float] = {}
	for man in men:
		first[man.building] = minf(first.get(man.building, INF), _comes_in(man))
	men.sort_custom(func(a: Inspector, b: Inspector) -> bool:
		if a.is_asleep != b.is_asleep:
			return b.is_asleep
		if a.building != b.building:
			return first[a.building] < first[b.building]
		return _comes_in(a) < _comes_in(b))


func _comes_in(man: Inspector) -> float:
	return 0.0 if man.arrived else man.seconds_away()


func _room_of(card: Card) -> Vector2:
	return Vector2(S.near_edge * 2.0 + S.near_cell.x * card.men.size() + S.near_break * card.runs[-1] + S.near_glove,
			S.near_edge * 2.0 + S.near_cell.y)


func _cell(card: Card, k: int) -> Rect2:
	return Rect2(card.rect.position + Vector2(S.near_edge + S.near_cell.x * k + S.near_break * card.runs[k], S.near_edge), S.near_cell)


## A short stick with a dot at its end: to the ring of the man under the hand, or of the one nearest to the card.
func _draw_stick(on: Control, card: Card, caught: Node3D) -> void:
	var foot := Vector2.INF
	if card.house:
		foot = _frame.posts.foot_of(card.house, RoofPosts.Rank.MAN, _camera.unproject_position(
				card.house.global_position + Vector3.UP * BuildingBox.size_of(card.house).y / 2.0))
	else:
		var to := caught as Inspector   # it may be a house, or anybody
		if not card.men.has(to):
			to = card.men[0]
			for man in card.men:
				if _far_from(card, man) < _far_from(card, to):
					to = man
		foot = HeadCards.on_ring(_camera, card.rect, _heads.foot_of(to), S.alert_ring)
	var from := foot.clamp(card.rect.position, card.rect.end)
	HeadCards.draw_pole(on, from, foot, S.alert_pole, S.near_dot)


func _far_from(card: Card, man: Inspector) -> float:
	return _heads.foot_of(man).distance_squared_to(card.rect.get_center())


func _draw_card(on: Control, card: Card, caught: Node3D, plate: Callable, clock: String) -> void:
	on.draw_rect(card.rect.grow(1.5), S.ink)
	on.draw_rect(card.rect, S.red)
	on.draw_rect(card.rect.grow(-S.near_edge), Color.WHITE)
	for k in card.men.size():
		var man := card.men[k]
		var cell := _cell(card, k)
		var head := Rect2(cell.get_center() - S.near_head / 2.0, S.near_head)
		if man.is_asleep:
			on.draw_rect(cell, S.god_paper)
		elif man == caught:
			on.draw_rect(cell, S.yellow)
		elif man.gives_up():
			on.draw_rect(cell, S.gone_paper)
		elif man.arrived:
			on.draw_rect(cell.grow_individual(-3.0, -5.0, -3.0, 0.0), S.near_doorway)
		if man == caught:
			head.position.y -= S.near_rise
		on.draw_texture_rect(S.head_of(man.wears()), head, false, S.gone_head if man.gives_up() else Color.WHITE)
		if k > 0 and card.runs[k] != card.runs[k - 1]:
			var x := cell.position.x - S.near_break / 2.0
			on.draw_dashed_line(Vector2(x, cell.position.y + 4.0), Vector2(x, cell.end.y - 4.0), S.ink, 2.0, 4.0)
	_draw_glove(on, Rect2(card.rect.end.x - S.near_edge - S.near_glove, card.rect.position.y + S.near_edge, S.near_glove, S.near_cell.y))
	for run in card.runs[-1] + 1:
		_draw_plate(card, run, plate, clock)


## They can be lifted: the glove, and a red arrow up to it.
func _draw_glove(on: Control, r: Rect2) -> void:
	var tall := r.size.y * 0.5
	UiIcon.draw_on(on, UiIcon.Kind.HAND, Rect2(r.position.x + 2.0, r.position.y + 2.0, r.size.x - 4.0, tall))
	var tip := Vector2(r.get_center().x, r.position.y + tall + 3.0)
	on.draw_line(tip + Vector2(0.0, 8.0), Vector2(tip.x, r.end.y - 3.0), S.red, 6.0)
	on.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(9.0, 11.0), tip + Vector2(-9.0, 11.0)]), S.red)


## Under heads number `run`: the house they are after, or how long they sleep; at a door neither.
func _draw_plate(card: Card, run: int, plate: Callable, clock: String) -> void:
	var first := card.runs.find(run)
	var man := card.men[first]
	var both := _cell(card, first).merge(_cell(card, card.runs.rfind(run)))
	var foot := Vector2(both.get_center().x, card.rect.end.y)
	if man.is_asleep:
		plate.call(null, Rect2(foot - S.sleep_plate * Vector2(0.5, 0.45), S.sleep_plate), clock)
	elif not man.arrived and not man is Clerk and not man.gives_up():
		plate.call(man, Rect2(foot - S.plate_size * Vector2(0.5, 0.45), S.plate_size), "")
