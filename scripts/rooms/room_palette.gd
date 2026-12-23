class_name RoomPalette
extends Control
## The rooms on offer in the room editor, a paper card each: its shape, name, price and, in
## little pictures (RoomSigns), what it gives and who it needs; the words are on a yellow note
## under the hand. A card that is only too dear still says all that: its price is red, and a
## coin beside it fills up while the money comes in. One that can't be had for another reason
## is paler and says why; when nothing fits any more, one line over the cards says so for all.
## The rooms that a block won opens are one tied parcel under the cards, and one that waits
## for another room or the first house has a small parcel of its own; the first time they can be had they slide
## in, and each has a scrap "new" on it until the hand has been there.

## The player took the room `kind`.
signal picked(kind: RoomKind)

const U: UiSettings = preload("res://data/ui.tres")
const NAME_SIZE := 18
const TEXT_SIZE := 16

var settings: DollhouseSettings
var rooms: Rooms
var economy: Economy

## The room in the hand, if any.
var in_hand: RoomKind

var _index := -1
var _cards: Array[RoomKind] = []
var _waiting: Array[RoomKind] = []   # locked until a house or another room is there: a small parcel each
var _locked: Array[RoomKind] = []    # locked until a block is won: one parcel
var _coming := {}   # RoomKind -> how far its card has slid in, 0..1
var _no_place: Array[String] = []    # per card, why it fits nowhere
var _why: Array[String] = []         # per card, why it can't be had now, but for its price
var _jumping := 0.0                  # 1 when a click couldn't be paid, back to 0
var _dear: Array[bool] = []          # per card: there isn't enough for it yet
var _hover := -1
var _over_parcel := false
var _words := Label.new()

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(_point_at.bind(Vector2(-1, -1)))
	_words.theme_type_variation = &"YellowNote"
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.z_index = 1   # over the house
	_words.visible = false
	add_child(_words)


## Offer `kinds` for building `index`; `locked` are those it could have later.
func offer(index: int, kinds: Array[RoomKind], locked: Array[RoomKind]) -> void:
	_index = index
	_cards = kinds.duplicate()
	_no_place.resize(_cards.size())
	_why.resize(_cards.size())
	_why.fill("")
	_dear.resize(_cards.size())
	in_hand = null
	_waiting = locked.filter(func(k: RoomKind) -> bool: return k.after_blocks == 0)
	_locked = locked.filter(func(k: RoomKind) -> bool: return k.after_blocks > 0)
	_hover = -1
	_over_parcel = false
	_say(-1)
	find_places()


## The cards of `kinds` come in from the side, one after another, the first time they are here.
func slide_in(kinds: Array[RoomKind]) -> void:
	var step: Tween = null
	var after := 0.0
	for kind in _cards:
		if not kinds.has(kind) or _coming.has(kind):
			continue
		if step == null:
			step = create_tween().set_parallel()
		_coming[kind] = 0.0
		step.tween_method(func(far: float) -> void:
			_coming[kind] = far
			queue_redraw(), 0.0, 1.0, settings.slide_seconds) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(after)
		after += settings.slide_gap


## Look again for where each room could go (the building's rooms changed).
func find_places() -> void:
	for k in _cards.size():
		_no_place[k] = _why_no_place(_cards[k])
	refresh()


## Look again at what can be paid for.
func refresh() -> void:
	for k in _cards.size():
		_dear[k] = rooms.is_too_dear(_cards[k])
		_why[k] = _no_place[k] if _no_place[k] != "" else ("" if _dear[k] else rooms.why_not_have(_index, _cards[k]))
	queue_redraw()


func _why_no_place(kind: RoomKind) -> String:
	if not rooms.offers(_index, kind):
		return settings.elsewhere_words
	if rooms.has_place(_index, kind) or rooms.has_swap(_index, kind):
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
	var parcel := not _locked.is_empty() and _parcel_rect().has_point(at)
	if now == _hover and parcel == _over_parcel:
		return
	if _hover >= 0:
		rooms.unseen.erase(_cards[_hover])
	_hover = now
	_over_parcel = parcel
	_say(now)
	queue_redraw()


func _click(at: Vector2) -> void:
	var card := _card_at(at)
	if card >= 0:
		picked.emit(_cards[card])


# --- Layout ---

func _step() -> float:
	return minf(settings.card_most + settings.card_gap, (size.y - _foot()) / maxi(_cards.size(), 1))


## Room for the parcel of rooms still to be opened.
func _foot() -> float:
	return _waiting.size() * (settings.small_parcel + settings.card_gap) \
			+ (0.0 if _locked.is_empty() else settings.parcel_height + settings.card_gap)


func _parcel_rect() -> Rect2:
	return Rect2(0.0, _small_parcel_rect(_waiting.size()).position.y, size.x - settings.card_shift,
			settings.parcel_height)


## The parcel of the room `_waiting[k]`.
func _small_parcel_rect(k: int) -> Rect2:
	return Rect2(0.0, _cards.size() * _step() + k * (settings.small_parcel + settings.card_gap),
			size.x - settings.card_shift, settings.small_parcel)


func _card_rect(card: int) -> Rect2:
	var slide := settings.card_shift if in_hand and _cards[card] == in_hand else 0.0
	slide -= (1.0 - _coming.get(_cards[card], 1.0)) * (size.x + global_position.x)
	return Rect2(slide, card * _step(), size.x - settings.card_shift, _step() - settings.card_gap)


func _card_at(at: Vector2) -> int:
	for k in _cards.size():
		if _card_rect(k).has_point(at):
			return k
	return -1


# --- Drawing ---

func _draw() -> void:
	for k in _cards.size():
		_draw_card(k)
	for k in _waiting.size():
		_draw_small_parcel(_waiting[k], _small_parcel_rect(k))
	if not _locked.is_empty():
		_draw_parcel()


## Before the first block the rooms it opens are one parcel, their shapes showing through.
func _draw_parcel() -> void:
	var r := _parcel_rect()
	_wrap(r)
	var part := r.size.x / _locked.size()
	for k in _locked.size():
		_draw_shape(_locked[k], Rect2(r.position + Vector2(part * k, 0.0), Vector2(part, r.size.y * 0.66)),
				settings.parcel_chip, U.kraft_edge)
	var knot := r.position + r.size * Vector2(0.5, 0.66)
	for ends: PackedVector2Array in [PackedVector2Array([Vector2(r.position.x, knot.y), Vector2(r.end.x, knot.y)]),
			PackedVector2Array([Vector2(knot.x, r.position.y), Vector2(knot.x, r.end.y)])]:
		draw_line(ends[0], ends[1], U.string_color, 4.0, true)
	for side: float in [-1.0, 1.0]:
		draw_arc(knot + Vector2(15.0 * side, -6.0), 11.0, 0.0, TAU, 20, U.string_color, 4.0, true)
		draw_line(knot, knot + Vector2(20.0 * side, 18.0), U.string_color, 4.0, true)


## A room that waits for another one: tied up, with its name and what it waits for on it.
func _draw_small_parcel(kind: RoomKind, r: Rect2) -> void:
	_wrap(r)
	_draw_shape(kind, Rect2(r.position + Vector2(8.0, 0.0), Vector2(settings.chips_width, r.size.y - 14.0)),
			settings.parcel_chip, U.kraft_edge)
	var x := r.position.x + settings.chips_width + 24.0
	for ends: PackedVector2Array in [PackedVector2Array([Vector2(x - 8.0, r.position.y), Vector2(x - 8.0, r.end.y)]),
			PackedVector2Array([Vector2(r.position.x, r.end.y - 10.0), Vector2(r.end.x, r.end.y - 10.0)])]:
		draw_line(ends[0], ends[1], U.string_color, 4.0, true)
	draw_string(_head, Vector2(x + 6.0, r.position.y + 26.0), kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			NAME_SIZE, U.ink)
	draw_string(_body, Vector2(x + 6.0, r.position.y + 50.0), kind.locked_words, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			TEXT_SIZE, U.ink)


func _wrap(r: Rect2) -> void:
	draw_rect(Rect2(r.position + Vector2(3, 6), r.size), settings.shadow)
	draw_texture_rect(U.kraft_texture, r, true, U.kraft_tint)
	draw_rect(r, U.kraft_edge, false, 1.5)


## A click with the room in the hand couldn't be paid: its price jumps.
func jump_price() -> void:
	create_tween().tween_method(func(left: float) -> void:
		_jumping = left
		queue_redraw(), 1.0, 0.0, settings.price_jump_seconds)


func _draw_card(card: int) -> void:
	var r := _card_rect(card)
	var kind := _cards[card]
	var held := in_hand != null and kind == in_hand
	var goes := _why[card] == ""
	var can := goes and not _dear[card]
	var fresh := rooms.unseen.has(kind)
	var paper := U.yellow if card == _hover else (settings.paper_new if fresh else settings.paper)
	if can or held:
		draw_rect(Rect2(r.position + Vector2(3, 4), r.size), settings.shadow)
	draw_rect(r, paper if can or card == _hover else settings.paper_pale)
	draw_rect(r, U.ink if held else settings.paper_edge, false, 2.5 if held else 1.0)
	_draw_shape(kind, Rect2(r.position + Vector2(8.0, 0.0), Vector2(settings.chips_width, r.size.y)))
	var x := r.position.x + settings.chips_width + 12.0
	var top := r.position.y + r.size.y / 2.0 - 7.0
	draw_string(_head, Vector2(x, top), kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE, U.ink)
	var line := Vector2(x, top + 25.0)
	var poor := economy.runs_dry(_index, kind)
	if goes:
		var hands := economy.hands_for(_index, kind)
		IconText.draw(self, line, RoomSigns.of(kind, hands.plain, hands.skilled, _cards), _number, TEXT_SIZE, U.ink)
		if can:
			IconText.draw_back(self, Vector2(r.end.x - 10.0, line.y), _upkeep_of(kind), _number, TEXT_SIZE,
					U.red if poor or economy.leaves_little(_index, kind) else U.muted.darkened(0.25))
		else:
			_draw_wait(kind, Vector2(r.end.x - 10.0, line.y))
	else:
		draw_string(_body, line, _why[card], HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE, U.muted.darkened(0.25))
	if kind.ground == RoomKind.Ground.ON:
		UiIcon.draw_on(self, UiIcon.Kind.GROUND, Rect2(
				x + _head.get_string_size(kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE).x + 8.0,
				top + 5.0 - settings.ground_sign, settings.ground_sign, settings.ground_sign))
	var paperwork := roundi(rooms.paperwork_of(kind))
	if not rooms.offers(_index, kind):
		return
	var jump := sin(_jumping * TAU * 2.0) * settings.price_jump if kind == in_hand else 0.0
	IconText.draw_back(self, Vector2(r.end.x - 10.0 + jump, top), "$%d" % roundi(kind.money)
			+ (settings.price_paper % paperwork if paperwork > 0 else ""), _number, NAME_SIZE,
			U.red if _dear[card] else U.ink)
	if fresh:
		draw_set_transform(r.position + Vector2(-24.0, 2.0), deg_to_rad(-7.0))
		var scrap := Rect2(0.0, -8.0, 50.0, 23.0)
		draw_rect(Rect2(scrap.position + Vector2(1, 2), scrap.size), U.paper_shadow)
		draw_rect(scrap, U.tape_color)
		draw_string(_body, Vector2(9.0, 9.0), settings.new_word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE, U.ink)
		draw_set_transform(Vector2.ZERO)


## Under a price there isn't enough for: a coin (or a sheet) as full as what there is, and
## how long the rest still takes at what comes in now; without words when nothing does.
func _draw_wait(kind: RoomKind, at: Vector2) -> void:
	var wait := rooms.wait_for(kind, economy.money_rate, economy.paperwork_rate)
	if wait.seconds < INF:
		at.x = IconText.draw_back(self, at, settings.wait_words % ceili(wait.seconds) if wait.seconds < 90.0
				else settings.wait_words_long % ceili(wait.seconds / 60.0), _number, TEXT_SIZE, U.muted.darkened(0.25)) - 5.0
	var picture := U.icon(UiIcon.Kind.PAPERWORK if wait.for_paper else UiIcon.Kind.MONEY)
	var shape := picture.get_size()
	if kind == in_hand and _jumping > 0.0:   # a click too early: it blinks once
		draw_circle(Vector2(at.x - shape.x / shape.y * settings.wait_coin / 2.0, at.y - 5.0), settings.wait_coin * 0.7,
				Color(U.red, sin(_jumping * PI) * 0.6))
	var box := Rect2(Vector2(at.x, at.y - 5.0) - Vector2(shape.x / shape.y, 0.5) * settings.wait_coin,
			Vector2(shape.x / shape.y, 1.0) * settings.wait_coin)
	draw_texture_rect(picture, box, false, Color(1.0, 1.0, 1.0, 0.3))
	var part := Vector2(1.0, wait.share)
	draw_texture_rect_region(picture, Rect2(box.position + box.size * (Vector2(0.0, 1.0 - wait.share)), box.size * part),
			Rect2(shape * Vector2(0.0, 1.0 - wait.share), shape * part))


## What it costs a second.
func _upkeep_of(kind: RoomKind) -> String:
	var parts := PackedStringArray()
	if kind.upkeep > 0.0:
		parts.append("−$%.1f" % kind.upkeep)
	if kind.upkeep_paperwork > 0.0:
		parts.append("−%.1f{paper}" % kind.upkeep_paperwork)
	return "" if parts.is_empty() else " ".join(parts) + "/s"


## The words for card `card`, on a yellow note beside it.
func _say(card: int) -> void:
	_words.visible = card >= 0 or _over_parcel
	if _over_parcel:
		_put_words(settings.parcel_words, _parcel_rect())
	if card < 0:
		return
	var kind := _cards[card]
	var lines := PackedStringArray([kind.note])
	var asking := economy.homes_asking_for(_index, kind.id)
	if asking > 0:
		lines.append("%d home%s here need%s it." % [asking, "" if asking == 1 else "s", "s" if asking == 1 else ""])
	elif economy.warning_for(_index, kind) != "":
		lines.append(economy.warning_for(_index, kind) + ".")
	if economy.leaves_little(_index, kind):
		lines.append(settings.left_over % PayScrap.money_a_second(economy.money_after(_index, kind)))
	elif kind.upkeep_paperwork > 0.0:
		var spare := economy.paperwork_rate
		lines.append(settings.uses_paper % [String.num(kind.upkeep_paperwork, 1).trim_suffix(".0"),
				settings.paper_spare % spare if spare > 0.0 else settings.paper_short])
	elif economy.runs_dry(_index, kind):
		lines.append(settings.left_over % PayScrap.paperwork_a_second(economy.paperwork_after(_index, kind)))
	_put_words("\n".join(lines), _card_rect(card))


func _put_words(text: String, beside: Rect2) -> void:
	_words.text = text
	_words.reset_size()
	_words.position = Vector2(size.x - settings.card_shift + 10.0, beside.position.y + 4.0)


func _draw_shape(kind: RoomKind, r: Rect2, most := settings.chip, through := Color.TRANSPARENT) -> void:
	var box := Vector2(RoomPictures.box_of(kind))
	var side := minf(most, minf((r.size.x - 6.0) / box.x, (r.size.y - 10.0) / box.y))
	var corner := r.get_center() + Vector2(-box.x, box.y) * side / 2.0
	for c in kind.cells:
		var cell := Rect2(corner + Vector2(c.x, -c.y - 1) * side, Vector2(side, side))
		draw_rect(cell, Color(through, 0.3) if through.a > 0.0 else kind.color.darkened(0.12))
		draw_rect(cell, through if through.a > 0.0 else U.ink, false, 1.5)
