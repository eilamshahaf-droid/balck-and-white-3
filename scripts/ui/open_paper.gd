class_name OpenPaper
extends Node
## Which building of the city has its paper open: one at a time, beside the house and never on it, with an
## edge that points at it. That is the one under the hand (or under whose pin the hand is); with the hand on
## nothing the one City Hall wants back, then, unless its men are all over the place (DeskFrame.is_rush), the office where the Fixer waits for orders, then the last where
## something happened. Everything else is a pin on its roof. That one is never on the sign of a man who can be
## lifted, on another house's sign or on the roof of the headquarters: with no side free it stays folded. While a paper that the player opened
## lies on the desk (DeskFrame.is_open) there is none. Nor when the hand has just let somebody go, so that he can be seen
## fly or walk: the house the hand rests on then opens nothing until the hand was on another one or on a sign.
## A house has the hand only once the mouse moved onto it: what slides under a resting one opens nothing. And while the hand
## could lift a man every paper is folded, and City Hall's never lies on one.

signal changed

const S: UiSettings = preload("res://data/ui.tres")
const SIDES := 4

@export var frame: DeskFrame
@export var hand: GodHand
@export var districts: Districts
@export var economy: Economy
@export var marks: WorldMarks
@export var cases: KeyCases
@export var appeals: Appeals
@export var wishes: Wishes
@export var people: PeopleMarks

## Its house, or null.
var building: Node3D
## Because the hand is there, and not for want of anything better.
var by_hand := false

var _pin := Rect2()    # the pin the hand opened it from, which goes as it opens,
var _pin_seen := Transform3D()   # with the city seen like this
var _lies := Rect2()   # where the open paper lies,
var _side := -1   # on which side of its house, and as which of the rooms it can have,
var _room := Vector2.ZERO   # and how large it is; zero while nobody has asked for a place
var _blocked := false  # it would lie on something it must not
var _free_for := 0.0   # seconds it wouldn't any more
var _timer := 0.0
var _last: Node3D
var _next: Node3D
var _since := 0.0
var _is_hushed := false     # the hand let somebody go
var _hushed: Node3D         # and rests on this house, or on nothing
var _hushed_for := 0.0
var _fixer_waited: Node3D   # the office where he did then
var _laid_from := Transform3D()   # and how the city was seen then,
var _laid_with := Vector2.INF     # with the mouse there: while both stay it changes no side
var _rests_at := Vector2.INF   # where the mouse moved last,
var _asked: Node3D             # and the house it moved onto
var _lifts := false   # somebody could be lifted now,
var _lifts_not_for := INF   # or not for so many seconds


func _ready() -> void:
	frame.turned.connect(_close_from_above)
	hand.released.connect(_hush.unbind(2))
	hand.carried_to.connect(_hush.unbind(1))
	hand.building_clicked.connect(_speak.unbind(2))
	hand.own_building_clicked.connect(_speak.unbind(1))
	districts.house_asked.connect(func(index: int) -> void: _last = districts.buildings[index])
	wishes.granted.connect(func(block: int) -> void: _last = districts.buildings[districts.office_of(block)])


func _process(delta: float) -> void:
	var under := _moved_onto(_under_hand())
	if under and frame.surprise.hides(under):
		under = null
	_look_for_men(delta)
	if _is_hushed:
		_listen(under, delta)
	var here := under != null and not _is_hushed
	if _is_hushed:
		under = null
	elif under == null:
		under = _waiting()
	if under == building:
		_since = 0.0
		_set_by_hand(here)
		_look(delta)
		return
	if under != _next:
		_next = under
		_since = 0.0
	_since += delta
	if _since < _patience(here):
		return
	building = under
	_pin = frame.posts.board_at(under, marks.get_local_mouse_position()) if here else Rect2()
	_pin_seen = marks.camera.global_transform
	_lies = Rect2()
	_side = -1
	# Those come with a paper beside them; whether there is room for it has to be known before.
	_room = S.open_guess if under and (under == appeals.building() or districts.is_key(districts.index_of(under))) else Vector2.ZERO
	_blocked = (not here or under == appeals.building()) and _is_in_the_way()
	by_hand = here
	changed.emit()


## `under` the hand, if the mouse moved onto it.
func _moved_onto(under: Node3D) -> Node3D:
	var mouse := marks.get_local_mouse_position()
	if mouse.distance_to(_rests_at) > S.open_moves:
		_rests_at = mouse
		_asked = under
	return under if under == _asked else null


## Has the mouse moved onto `house`.
func has_asked(house: Node3D) -> bool:
	return house == _asked


## With a man in reach every paper folds, and opens again once there has been none for a moment.
func _look_for_men(delta: float) -> void:
	_lifts_not_for = 0.0 if hand.hovered is Inspector or hand.hovered is Citizen else _lifts_not_for + delta
	var now := _lifts_not_for < S.open_free_of_men
	if now != _lifts:
		_lifts = now
		changed.emit()


## Could the hand lift somebody.
func is_at_man() -> bool:
	return _lifts


## Whom the hand let go comes first.
func _hush() -> void:
	_is_hushed = true
	_hushed = null
	_hushed_for = 0.0
	_fixer_waited = cases.waiting()
	building = null
	_next = null
	_since = 0.0
	_lies = Rect2()
	_set_by_hand(false)
	changed.emit()


## The camera went up: the paper of a house the hand has left goes at once.
func _close_from_above() -> void:
	if by_hand and frame.is_high and hand.pointed_part != building:
		building = null
		_next = null
		_since = 0.0
		_lies = Rect2()
		_set_by_hand(false)
		changed.emit()


func _speak() -> void:
	_is_hushed = false


## Has the hand, which is on `under` now, asked for something new, or the Fixer. While it still swings after a
## throw it hasn't.
func _listen(under: Node3D, delta: float) -> void:
	_hushed_for += delta
	if _hushed_for < S.open_swings:
		_hushed = under
	elif under == null:
		_hushed = null   # it left that house: coming back is asking
	elif under != _hushed or hand.paper_at(marks.get_local_mouse_position()):
		_speak()
	if cases.waiting() and cases.waiting() != _fixer_waited:
		_speak()


## Has the hand let somebody go and asked for nothing since.
func is_hushed() -> bool:
	return _is_hushed


## Does the paper of `house` lie open.
func is_at(house: Node3D) -> bool:
	return house != null and house == building and (by_hand and house != appeals.building() or not _blocked) and not _lifts \
			and not frame.is_open()


## Where the paper of `house` lies, `room` large: beside it, on the side with the most room. One that can also be laid out
## as large as `or_as` gets the better of the two. While neither the mouse nor the city moves, or with the mouse on it, it
## stays on its side.
func place(house: Node3D, room: Vector2, or_as := Vector2.ZERO) -> Rect2:
	var screen := marks.get_rect()
	var box := marks.bounds_of(house)
	if not box.has_area():
		return Rect2(Vector2(S.frame_edge, S.frame_top), room)
	box = box.intersection(screen)
	if house == building:
		_room = room
	var kept_off := _kept_off(house)
	var best := Rect2()
	var least := INF
	var laid: Array[Vector2] = [room]
	if or_as != Vector2.ZERO:
		laid.append(or_as)
	var ways := laid.size() * SIDES
	var stays := house == building and by_hand and _side >= 0 and _side < ways and _is_at_rest()
	var side := -1
	for k in ways:
		if stays and k != _side:
			continue
		@warning_ignore("integer_division")
		room = laid[k / SIDES]
		var at := _beside(box, room, k % SIDES)
		var r := _kept_in(Rect2(at, room))
		var off := r.position.distance_to(at) * room.y + _shared(r, box) * 4.0
		for other: Rect2 in [frame.mission.get_global_rect() if frame.mission.visible else Rect2(), frame.outline.clear
				if frame.outline.clear.get_center().distance_to(box.get_center()) > 40.0 else Rect2(), frame.mission.said.taken(), frame.hanging.rect()]:
			off += _shared(r, other) * 2.0
		for other in kept_off:
			off += _shared(r, other) * 3.0
		if house == building and k == _side:   # it changes sides only when another is much better
			off -= room.x * room.y * S.open_stays
		if off < least:
			least = off
			best = r
			side = k
	if house == building:
		_lies = best
		_side = side
		_laid_from = marks.camera.global_transform
		_laid_with = marks.get_local_mouse_position()
	return best


## Do mouse and city stay as they were when the open paper was laid down, or is the mouse on it.
func _is_at_rest() -> bool:
	var mouse := marks.get_local_mouse_position()
	return _lies.has_point(mouse) or marks.camera.global_transform.is_equal_approx(_laid_from) and mouse.distance_to(_laid_with) <= S.open_moves


## The corner of a paper as large as `room` left of `box`, right of it, over or under it.
func _beside(box: Rect2, room: Vector2, side: int) -> Vector2:
	var middle := box.get_center() - room / 2.0
	match side:
		0: return Vector2(box.position.x - S.open_gap - room.x, middle.y)
		1: return Vector2(box.end.x + S.open_gap, middle.y)
		2: return Vector2(middle.x, box.position.y - S.open_gap - room.y)
	return Vector2(middle.x, box.end.y + S.open_gap)


## Whatever a paper that opens by itself beside `house` must leave to be seen and touched.
func _kept_off(house: Node3D) -> Array[Rect2]:
	var out := frame.signs.taken()
	out.append_array(people.taken())
	out.append_array(frame.signs.heads.rings)
	out.append(frame.favour.tag())
	out.append_array(frame.flags.cards_but(house))
	if house != districts.start_building():
		out.append(marks.roof_of(districts.start_building()))
	return out


## Would the paper of `building` lie on one of these, wherever it lay.
func _is_in_the_way() -> bool:
	if building == null or _room == Vector2.ZERO:
		return false
	var r := place(building, _room)
	return _kept_off(building).any(func(other: Rect2) -> bool: return r.intersects(other))


## Fold it as soon as something it must not hide comes under it, and open it again once that has been gone a while.
func _look(delta: float) -> void:
	_timer -= delta
	if by_hand and building != appeals.building() or _timer > 0.0:
		return
	_timer = S.refresh
	var was := _blocked
	_free_for = 0.0 if _is_in_the_way() else _free_for + S.refresh
	_blocked = _free_for < S.open_free_for if was else _free_for <= 0.0
	if _blocked != was:
		changed.emit()


## The edge of open paper `r` that points at `house`, in the colour of the paper.
func draw_tip(on: CanvasItem, r: Rect2, house: Node3D, color: Color) -> void:
	var box := marks.bounds_of(house)
	if not box.has_area() or box.intersects(r):
		return
	var to := box.get_center()
	var from := Vector2.ZERO
	var way := Vector2.ZERO
	if r.end.x <= box.position.x or r.position.x >= box.end.x:
		way = Vector2(1.0 if r.end.x <= box.position.x else -1.0, 0.0)
		from = Vector2(r.end.x if way.x > 0.0 else r.position.x, clampf(to.y, r.position.y + S.open_tip, r.end.y - S.open_tip))
	else:
		way = Vector2(0.0, 1.0 if r.end.y <= box.position.y else -1.0)
		from = Vector2(clampf(to.x, r.position.x + S.open_tip, r.end.x - S.open_tip), r.end.y if way.y > 0.0 else r.position.y)
	var side := way.orthogonal() * S.open_tip * 0.55
	on.draw_colored_polygon(PackedVector2Array([from + side, from + way * S.open_tip, from - side]), color)


## Where a pin of `room` stands on a roof at `roof` on the screen.
func pin(roof: Vector2, room := S.pin) -> Rect2:
	return frame.inside(Rect2(roof - Vector2(room.x / 2.0, S.pin_string + room.y), room), roof)


## Seconds until the hand's next house has its paper open: longer on the way from a house to its paper,
## and before the hand on nothing gives it back.
func _patience(here: bool) -> float:
	if is_instance_valid(building) and _lies.has_area() \
			and _lies.merge(marks.bounds_of(building)).has_point(marks.get_local_mouse_position()):
		return S.open_keeps
	return S.open_after if here or frame.is_high else S.open_keeps


func _set_by_hand(on: bool) -> void:
	if on != by_hand:
		by_hand = on
		changed.emit()


func _under_hand() -> Node3D:
	if not economy.in_city or marks.get_viewport().gui_get_hovered_control():
		return null
	var mouse := marks.get_local_mouse_position()
	if is_instance_valid(building) and by_hand and (_lies.has_point(mouse) or _is_on_pin(mouse)):
		return building
	if frame.outline.is_on_button(mouse):   # that says it all
		return null
	var paper := hand.paper_at(mouse)
	if paper:
		return paper if districts.index_of(paper) >= 0 else null
	if is_instance_valid(building) and by_hand and _is_on_way(mouse):
		return building
	return hand.pointed_part if hand.pointed_part and districts.index_of(hand.pointed_part) >= 0 else null


## Is `mouse` where the pin was from which the hand opened the paper: the place counts as long as the city lies still.
func _is_on_pin(mouse: Vector2) -> bool:
	return _pin.has_point(mouse) and marks.camera.global_transform.is_equal_approx(_pin_seen)


## Is `mouse` on its way from there to the paper.
func _is_on_way(mouse: Vector2) -> bool:
	if not (_pin.has_area() and _lies.has_area() and marks.camera.global_transform.is_equal_approx(_pin_seen)):
		return false
	var corners := PackedVector2Array()
	for r: Rect2 in [_pin, _lies]:
		corners.append_array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	return Geometry2D.is_point_in_polygon(mouse, Geometry2D.convex_hull(corners))


## The house to look at while the hand is on nothing.
func _waiting() -> Node3D:
	if not economy.in_city:
		return null
	if appeals.building() or frame.is_rush():
		return appeals.building()
	var office := cases.waiting()
	return office if office else null if frame.surprise.hides(_last) else _last


func _kept_in(r: Rect2) -> Rect2:
	var top := frame.top_over(r)
	r.position.y = clampf(r.position.y, top, maxf(top, marks.size.y - S.frame_edge - r.size.y))
	var furthest := frame.forms.clear_to(r.position.y, r.end.y) - S.frame_edge - r.size.x
	r.position.x = clampf(r.position.x, S.frame_edge, maxf(S.frame_edge, furthest))
	return r


static func _shared(a: Rect2, b: Rect2) -> float:
	return a.intersection(b).get_area()
