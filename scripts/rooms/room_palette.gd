class_name RoomPalette
extends Control
## The rooms on offer in the room editor, a paper card each: its shape, name, price and
## what it gives, or that nobody here could work in it. A card that can't be had is faded
## and says why; when nothing fits any more, one line over the cards says so for all.

## The player took the room `kind`.
signal picked(kind: RoomKind)

const U: UiSettings = preload("res://data/ui.tres")
const NAME_SIZE := 18
const TEXT_SIZE := 16
const FULL := "Full. Take a room out, or add floors."

var settings: DollhouseSettings
var rooms: Rooms
var economy: Economy

## The room in the hand, if any.
var in_hand: RoomKind

var _index := -1
var _cards: Array[RoomKind] = []
var _no_place: Array[String] = []    # per card, why it fits nowhere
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
	_cards = kinds.duplicate()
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
		_why[k] = _no_place[k] if _no_place[k] != "" else rooms.why_not_have(_index, _cards[k])
	queue_redraw()


func _why_no_place(kind: RoomKind) -> String:
	if rooms.has_place(_index, kind):
		return ""
	match kind.ground:
		RoomKind.Ground.ON: return "no place on the ground floor"
		RoomKind.Ground.OFF: return "no place off the ground floor"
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
	if card >= 0:
		picked.emit(_cards[card])


# --- Layout ---

func _step() -> float:
	return minf(settings.card_most + settings.card_gap, (size.y - _top()) / maxi(_cards.size(), 1))


## Room for the line that says the building is full.
func _top() -> float:
	return settings.full_line if _full else 0.0


func _card_rect(card: int) -> Rect2:
	var slide := settings.card_shift if in_hand and _cards[card] == in_hand else 0.0
	return Rect2(slide, _top() + card * _step(), size.x - settings.card_shift, _step() - settings.card_gap)


func _card_at(at: Vector2) -> int:
	for k in _cards.size():
		if _card_rect(k).has_point(at):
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
	var held := in_hand != null and _cards[card] == in_hand
	var kind := _cards[card]
	var can := _why[card] == ""
	var paper := U.yellow if card == _hover else settings.paper
	if can or held:
		draw_rect(Rect2(r.position + Vector2(3, 4), r.size), settings.shadow)
	draw_rect(r, paper if can else Color(paper, settings.poor_alpha))
	draw_rect(r, U.ink if held else settings.paper_edge, false, 2.5 if held else 1.0)
	_draw_shape(kind, Rect2(r.position + Vector2(8.0, 0.0), Vector2(settings.chips_width, r.size.y)))
	var x := r.position.x + settings.chips_width + 20.0
	var top := r.position.y + r.size.y / 2.0 - 5.0
	draw_string(_head, Vector2(x, top), kind.title,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE, U.ink)
	var note := kind.note
	var asking := economy.homes_asking_for(_index, kind.id)
	if asking > 0:
		note = "%d home%s here need%s it" % [asking, "" if asking == 1 else "s", "s" if asking == 1 else ""]
	var hands := economy.hands_for(_index, kind)
	if hands < kind.workers:
		note = "%d of %d workers here" % [hands, kind.workers]
	var warning := _warning(kind) if can else ""
	if warning != "":
		note = warning
	var poor := warning != "" and economy.runs_dry(_index, kind)
	var clear := _draw_upkeep(kind, Vector2(r.end.x - 10.0, top + 21.0)) if can else r.end.x
	draw_string(_body, Vector2(x, top + 21.0), note if can else _why[card],
			HORIZONTAL_ALIGNMENT_LEFT, clear - x - 6.0, TEXT_SIZE,
			U.red if poor else U.ink if can else (U.muted.darkened(0.25) if _no_place[card] != "" else U.red))
	_draw_price(kind, Vector2(r.end.x - 10.0, top), U.red if poor else U.ink)


## What would be left a second, where that is hardly any money or less than no paperwork.
func _warning(kind: RoomKind) -> String:
	if economy.leaves_little(_index, kind):
		return settings.left_over % PayScrap.money_a_second(economy.money_after(_index, kind))
	return settings.left_over % PayScrap.paperwork_a_second(economy.paperwork_after(_index, kind)) \
			if economy.runs_dry(_index, kind) else ""


## What it costs a second, written from the right end `at` back; returns where it starts.
func _draw_upkeep(kind: RoomKind, at: Vector2) -> float:
	if kind.upkeep_paperwork > 0.0:
		at.x -= TEXT_SIZE - 3.0
		UiIcon.draw_on(self, UiIcon.Kind.PAPERWORK,
				Rect2(at + Vector2(0.0, -TEXT_SIZE * 0.85), Vector2.ONE * TEXT_SIZE))
		at.x = _number_left("-%.1f" % kind.upkeep_paperwork, at, TEXT_SIZE) - 6.0
	return _number_left("-$%.1f" % kind.upkeep, at, TEXT_SIZE) if kind.upkeep > 0.0 else at.x


## The price in `ink`, written from the right end `at` back: money, then sheets of paperwork.
func _draw_price(kind: RoomKind, at: Vector2, ink: Color) -> void:
	var paperwork := rooms.paperwork_of(kind)
	if paperwork > 0.0:
		at.x -= NAME_SIZE - 4.0
		UiIcon.draw_on(self, UiIcon.Kind.PAPERWORK,
				Rect2(at + Vector2(0.0, -NAME_SIZE * 0.8), Vector2.ONE * NAME_SIZE))
		at.x = _number_left("+%d" % roundi(paperwork), at) - 6.0
	_number_left("$%d" % roundi(kind.money), at, NAME_SIZE, ink)


func _number_left(text: String, at: Vector2, tall := NAME_SIZE, ink := U.ink) -> float:
	var x := at.x - _number.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall).x
	draw_string(_number, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall, ink)
	return x


func _draw_shape(kind: RoomKind, r: Rect2) -> void:
	var box := Vector2(RoomPictures.box_of(kind))
	var side := minf(settings.chip, minf((r.size.x - 6.0) / box.x, (r.size.y - 10.0) / box.y))
	var corner := r.get_center() + Vector2(-box.x, box.y) * side / 2.0
	for c in kind.cells:
		var cell := Rect2(corner + Vector2(c.x, -c.y - 1) * side, Vector2(side, side))
		draw_rect(cell, kind.color.darkened(0.12))
		draw_rect(cell, U.ink, false, 2.0)
