class_name RoomPalette
extends Control
## The rooms on offer in the room editor, a paper card each: its shape, name, price and
## what it gives. A room that comes in two shapes has one card with both; clicking a
## shape (or the picked card again) takes that one. A card that can't be had is faded and
## says why; when nothing fits any more, one line over the cards says so for all of them.

## The player took the room `kind`.
signal picked(kind: RoomKind)

const U: UiSettings = preload("res://data/ui.tres")
const NAME_SIZE := 18
const TEXT_SIZE := 16
const FULL := "Full. Take a room out, or add floors."

var settings: DollhouseSettings
var rooms: Rooms

## The room in the hand, if any.
var in_hand: RoomKind

var _index := -1
var _cards: Array[Array] = []        # each the shapes (RoomKinds) of one room
var _shape: Array[int] = []          # per card, the shape a click on it takes
var _no_place: Array[String] = []    # per card, why no shape of it fits anywhere
var _why: Array[String] = []         # per card, why it can't be had now
var _hover := -1
var _full := false

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(_point_at.bind(Vector2(-1, -1)))


## Offer `kinds` for building `index`.
func offer(index: int, kinds: Array[RoomKind]) -> void:
	_index = index
	_cards.clear()
	_shape.clear()
	for kind in kinds:
		var shapes := rooms.settings.shapes_of(kind)
		if shapes[0] == kind:
			_cards.append(shapes)
			_shape.append(0)
	_no_place.resize(_cards.size())
	_why.resize(_cards.size())
	_why.fill("")
	in_hand = null
	find_places()


## Look again for where each room could go (the building's rooms changed).
func find_places() -> void:
	for k in _cards.size():
		_no_place[k] = _why_no_place(_cards[k])
	_full = not _no_place.has("")
	refresh()


## Look again at what can be paid for.
func refresh() -> void:
	for k in _cards.size():
		var kind: RoomKind = _cards[k][0]
		_why[k] = _no_place[k] if _no_place[k] != "" else rooms.why_not_pay(_index, kind)
	queue_redraw()


func _why_no_place(shapes: Array) -> String:
	for kind: RoomKind in shapes:
		if rooms.has_place(_index, kind):
			return ""
	var needs := (shapes[0] as RoomKind).needs_next
	if needs != &"" and rooms.count_in(_index, needs) == 0:
		return "needs a %s beside it" % rooms.settings.kind(needs).title
	return "no place for it here"


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point_at((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton and event.pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_click((event as InputEventMouseButton).position)
		accept_event()


func _point_at(at: Vector2) -> void:
	var now := _card_at(at)
	if now != _hover:
		_hover = now
		queue_redraw()


func _click(at: Vector2) -> void:
	var card := _card_at(at)
	if card < 0:
		return
	var shapes := _cards[card]
	var chip := _chip_at(card, at)
	if chip >= 0:
		_shape[card] = chip
	elif in_hand == shapes[_shape[card]]:
		_shape[card] = (_shape[card] + 1) % shapes.size()
	picked.emit(shapes[_shape[card]])


# --- Layout ---

func _step() -> float:
	return minf(settings.card_most + settings.card_gap, (size.y - _top()) / maxi(_cards.size(), 1))


## Room for the line that says the building is full.
func _top() -> float:
	return settings.full_line if _full else 0.0


func _card_rect(card: int) -> Rect2:
	var slide := settings.card_shift if in_hand and _cards[card].has(in_hand) else 0.0
	return Rect2(slide, _top() + card * _step(), size.x - settings.card_shift, _step() - settings.card_gap)


func _card_at(at: Vector2) -> int:
	for k in _cards.size():
		if _card_rect(k).has_point(at):
			return k
	return -1


## The box each shape of `card` is drawn in, side by side.
func _chip_rect(card: int, shape: int) -> Rect2:
	var r := _card_rect(card)
	var wide := settings.chips_width / _cards[card].size()
	return Rect2(r.position + Vector2(8.0 + shape * wide, 0.0), Vector2(wide, r.size.y))


func _chip_at(card: int, at: Vector2) -> int:
	for k in _cards[card].size():
		if _chip_rect(card, k).has_point(at):
			return k
	return -1


# --- Drawing ---

func _draw() -> void:
	if _full:
		var strip := Rect2(0.0, 0.0, size.x - settings.card_shift, settings.full_line - settings.card_gap)
		draw_rect(strip, settings.paper)
		draw_string(_body, Vector2(12.0, strip.size.y / 2.0 + 6.0), FULL, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
				TEXT_SIZE, U.ink)
	for k in _cards.size():
		_draw_card(k)


func _draw_card(card: int) -> void:
	var r := _card_rect(card)
	var held := in_hand != null and _cards[card].has(in_hand)
	var kind: RoomKind = _cards[card][_shape[card]]
	var can := _why[card] == ""
	var paper := U.yellow if card == _hover else settings.paper
	if can or held:
		draw_rect(Rect2(r.position + Vector2(3, 4), r.size), settings.shadow)
	draw_rect(r, paper if can else Color(paper, settings.poor_alpha))
	draw_rect(r, U.ink if held else settings.paper_edge, false, 2.5 if held else 1.0)
	for k in _cards[card].size():
		_draw_shape(_cards[card][k], _chip_rect(card, k), k == _shape[card])
	var x := r.position.x + settings.chips_width + 20.0
	var top := r.position.y + r.size.y / 2.0 - 5.0
	draw_string(_head, Vector2(x, top), (_cards[card][0] as RoomKind).title,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE, U.ink)
	var note := kind.note
	if kind.upkeep > 0.0:
		note += ", $%d/min" % roundi(kind.upkeep)
	draw_string(_body, Vector2(x, top + 21.0), note if can else _why[card],
			HORIZONTAL_ALIGNMENT_LEFT, r.end.x - x - 6.0, TEXT_SIZE,
			U.ink if can else (U.muted.darkened(0.25) if _no_place[card] != "" else U.red))
	_draw_price(kind, Vector2(r.end.x - 10.0, top))


## The price, written from the right end `at` back: money, then sheets of paperwork.
func _draw_price(kind: RoomKind, at: Vector2) -> void:
	var paperwork := rooms.paperwork_of(_index, kind)
	if paperwork > 0.0:
		at.x -= NAME_SIZE - 4.0
		UiIcon.draw_on(self, UiIcon.Kind.PAPERWORK,
				Rect2(at + Vector2(0.0, -NAME_SIZE * 0.8), Vector2.ONE * NAME_SIZE))
		at.x = _number_left("+%d" % roundi(paperwork), at) - 6.0
	_number_left("$%d" % roundi(rooms.money_of(_index, kind)), at)


func _number_left(text: String, at: Vector2) -> float:
	var x := at.x - _number.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE).x
	draw_string(_number, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE, U.ink)
	return x


func _draw_shape(kind: RoomKind, r: Rect2, chosen: bool) -> void:
	var box := Vector2(RoomPictures.box_of(kind))
	var side := minf(settings.chip, minf((r.size.x - 6.0) / box.x, (r.size.y - 10.0) / box.y))
	var corner := r.get_center() + Vector2(-box.x, box.y) * side / 2.0
	for c in kind.cells:
		var cell := Rect2(corner + Vector2(c.x, -c.y - 1) * side, Vector2(side, side))
		draw_rect(cell, kind.color.darkened(0.12) if chosen else Color(kind.color, 0.35))
		draw_rect(cell, U.ink if chosen else U.muted, false, 1.0)
