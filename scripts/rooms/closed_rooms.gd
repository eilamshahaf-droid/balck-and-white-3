class_name ClosedRooms
extends Control
## The rooms that can't be had yet, under the cards of the room editor's palette (RoomPalette):
## one low card for each thing that opens some, with their shapes in grey, a lock, and on a
## strip of white tape what opens them. White tape is always the player's own doing. The hand
## on a card says the rooms' names; when they open the lock drops off. A room that an office
## of City Hall's holds has a card of its own instead, with that office's name and City Hall's
## red tape; a click on it shows the office.

## The hand is on the card `beside` and `text` says what is in it; "" when it has left.
signal said(text: String, beside: Rect2)
## A click on the card of a room that `office` (a building index) holds.
signal asked_where(office: int)

const U: UiSettings = preload("res://data/ui.tres")
const TEXT_SIZE := 16

var settings: DollhouseSettings
var rooms: Rooms

var _cards: Array[Array] = []   # the rooms of each card, all opened by the same thing
var _hover := -1
var _lock := Vector2.ZERO       # the one dropping off now, and how far it has got, 0..1
var _dropped := 1.0

@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _print: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_exited.connect(_point_at.bind(Vector2(-1.0, -1.0)))


## Lay out a card for each thing that `locked` wait for, in that order.
func offer(locked: Array[RoomKind]) -> void:
	_cards.clear()
	var by := {}   # what opens them -> their card
	var held: Array[Array] = []
	for kind in locked:
		if rooms.holder_of(kind) >= 0:
			held.append([kind])
			continue
		if not by.has(kind.locked_words):
			by[kind.locked_words] = _cards.size()
			_cards.append([])
		_cards[by[kind.locked_words]].append(kind)
	_cards.sort_custom(func(a: Array, b: Array) -> bool: return a[0].after_blocks < b[0].after_blocks)
	_cards.append_array(held)
	_hover = -1
	size.y = height()
	queue_redraw()


## How much room the cards take.
func height() -> float:
	return _cards.size() * (settings.closed_card + settings.card_gap)


## The lock over the room card in the middle of `card` drops off: it is open.
func drop_lock(card: Rect2) -> void:
	_lock = Vector2(settings.closed_lock_at, card.get_center().y - position.y)
	create_tween().tween_method(func(far: float) -> void:
		_dropped = far
		queue_redraw(), 0.0, 1.0, settings.lock_seconds)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_point_at((event as InputEventMouse).position)
	var press := event as InputEventMouseButton
	if press and press.pressed and press.button_index == MOUSE_BUTTON_LEFT and _hover >= 0 and _office_of(_hover) >= 0:
		asked_where.emit(_office_of(_hover))
		accept_event()


## The office that holds the room of card `k`, or -1.
func _office_of(k: int) -> int:
	return rooms.holder_of(_cards[k][0])


func _point_at(at: Vector2) -> void:
	var now := -1
	for k in _cards.size():
		if _rect(k).has_point(at):
			now = k
	if now == _hover:
		return
	_hover = now
	queue_redraw()
	if now < 0 or _office_of(now) >= 0:
		said.emit("", Rect2())
		return
	var names := PackedStringArray()
	for kind: RoomKind in _cards[now]:
		names.append(kind.title)
	said.emit("\n".join(names), Rect2(_rect(now).position + position, _rect(now).size))


func _rect(card: int) -> Rect2:
	return Rect2(0.0, card * (settings.closed_card + settings.card_gap), size.x - settings.card_shift,
			settings.closed_card)


func _draw() -> void:
	for k in _cards.size():
		if _office_of(k) >= 0:
			_draw_held(_cards[k][0], _rect(k), k == _hover)
		else:
			_draw_card(_cards[k], _rect(k))
	if _dropped < 1.0:
		draw_set_transform(_lock + Vector2(14.0 * _dropped, settings.lock_falls * _dropped * _dropped), _dropped * 1.2)
		_draw_lock(Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)


func _draw_card(kinds: Array, r: Rect2) -> void:
	draw_rect(Rect2(r.position + Vector2(3, 4), r.size), settings.shadow)
	draw_rect(r, settings.paper_pale)
	draw_rect(r, settings.paper_edge, false, 1.0)
	var shapes := settings.closed_lock_at - settings.closed_lock
	var part := minf(shapes / kinds.size(), settings.chips_width)
	for k in kinds.size():
		RoomSigns.draw_shape(self, kinds[k], Rect2(r.position + Vector2(part * k + 4.0, 0.0), Vector2(part, r.size.y)),
				settings.chip, U.kraft_edge)
	_draw_lock(r.position + Vector2(settings.closed_lock_at, r.size.y / 2.0))
	var words: String = (kinds[0] as RoomKind).locked_words.trim_prefix(settings.locked_prefix)
	var wide := _body.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE).x + 18.0
	var tape := Rect2(r.end.x - wide + 8.0, r.get_center().y - 14.0, wide, 28.0)
	draw_set_transform(tape.get_center(), deg_to_rad(-1.2))
	tape.position = -tape.size / 2.0
	draw_rect(Rect2(tape.position + Vector2(1, 3), tape.size), U.paper_shadow)
	draw_rect(tape, settings.slab)
	draw_string(_body, tape.position + Vector2(9.0, 19.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE, U.ink)
	draw_set_transform(Vector2.ZERO)


func _draw_held(kind: RoomKind, r: Rect2, hot: bool) -> void:
	draw_rect(Rect2(r.position + Vector2(3, 4), r.size), settings.shadow)
	draw_rect(r, U.yellow if hot else settings.paper_pale)
	draw_rect(r, U.ink if hot else settings.paper_edge, false, 2.0 if hot else 1.0)
	RoomSigns.draw_shape(self, kind, Rect2(r.position + Vector2(8.0, 0.0), Vector2(settings.chips_width, r.size.y)),
			settings.chip)
	var x := r.position.x + settings.chips_width + 12.0
	draw_string(_head, Vector2(x, r.position.y + 21.0), kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, U.ink)
	draw_string(_body, Vector2(x, r.position.y + 41.0), rooms.districts.key_name(rooms.holder_of(kind)),
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE, U.ink)
	var tape := Rect2(-settings.held_tape / 2.0, settings.held_tape)
	draw_set_transform(Vector2(r.end.x - tape.size.x / 2.0 + 6.0, r.get_center().y), deg_to_rad(-3.0))
	draw_rect(Rect2(tape.position + Vector2(1, 3), tape.size), U.paper_shadow)
	draw_rect(tape, U.red)
	var wide := _print.get_string_size(U.held_tape_word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE).x
	draw_string(_print, Vector2(-wide / 2.0, 5.0), U.held_tape_word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE, U.note_paper)
	draw_set_transform(Vector2.ZERO)


func _draw_lock(at: Vector2) -> void:
	UiIcon.draw_on(self, UiIcon.Kind.LOCK, Rect2(at - Vector2.ONE * settings.closed_lock / 2.0,
			Vector2.ONE * settings.closed_lock))
