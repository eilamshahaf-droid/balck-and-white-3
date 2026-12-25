class_name RoomPalette
extends Control
## The rooms on offer in the room editor, a paper card each: its shape, name, price and, in
## little pictures (RoomSigns), what it gives and who it needs, or how many of its workers are still to be found (whoever works
## elsewhere in the house isn't free); the words are on a yellow note
## under the hand. A card that is only too dear offers the pencil (Pencil): a small one before its
## price, and until the player has drawn a room the words for it. One that can't be had for
## another reason is paler and says why. A room that can't stand in the house is one low line, with
## the reason where its price was; none changes its height under the hand.
## The rooms that can't be had yet are low cards with a lock under these (ClosedRooms); the
## first time they can be had they slide in, and each has a scrap "new" on it until the hand
## has been there.

## The player took the room `kind`.
signal picked(kind: RoomKind)
## A click on a room that `office` (a building index) holds: where is that?
signal asked_where(office: int)

const U: UiSettings = preload("res://data/ui.tres")
const NAME_SIZE := 18
const TEXT_SIZE := 16
const NO_SHAPE := "no place for this shape"

var settings: DollhouseSettings
var rooms: Rooms
var economy: Economy
var pencil: Pencil

## The room in the hand, if any.
var in_hand: RoomKind

var _index := -1
var _cards: Array[RoomKind] = []
var _closed := ClosedRooms.new()
var _coming := {}   # RoomKind -> how far its card has slid in, 0..1
var _no_place: Array[String] = []    # per card, why it fits nowhere
var _why: Array[String] = []         # per card, why it can't be had now, but for its price
var _jumping := 0.0                  # 1 when a click couldn't be paid, back to 0
var _dear: Array[bool] = []          # per card: there isn't enough for it yet
var _hover := -1
var _pitch := 0.0                    # from one card to the next, where both are whole
var _low: Array[float] = []          # per card, how far it is down to its one line, 0..1
var _folding: Tween
var _note := PanelContainer.new()   # what there is to say about the card under the hand
var _words := Label.new()
var _alarm := Label.new()           # and in red what would run dry

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func() -> void:
		_point_at(Vector2(-1, -1))
		_fold(true))
	_note.theme_type_variation = &"YellowSheet"
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.z_index = 1   # over the house
	_note.visible = false
	add_child(_note)
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.add_child(lines)
	_alarm.theme_type_variation = &"Alarm"
	for line: Label in [_words, _alarm]:
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_child(line)
	_closed.settings = settings
	_closed.rooms = rooms
	_closed.said.connect(_put_words)
	_closed.asked_where.connect(asked_where.emit)
	add_child(_closed)
	resized.connect(_measure)


## Offer `kinds` for building `index`; `locked` are those it could have later. With `still`
## the cards there stay where they are, so that none slides under a click, and new ones come
## under them.
func offer(index: int, kinds: Array[RoomKind], locked: Array[RoomKind], still := false) -> void:
	_index = index
	var before := _cards
	_cards = kinds.duplicate()
	if still:
		_cards = before.filter(func(k: RoomKind) -> bool: return kinds.has(k))
		_cards.append_array(kinds.filter(func(k: RoomKind) -> bool: return not before.has(k)))
	_no_place.resize(_cards.size())
	_why.resize(_cards.size())
	_why.fill("")
	_dear.resize(_cards.size())
	_low.resize(_cards.size())
	in_hand = null
	_closed.offer(locked)
	if still:
		_lay_out()
	else:
		_measure()
	_hover = -1
	_say(-1)
	find_places()
	_fold(false)


## The cards of `kinds` come in from the side, one after another, the first time they are here.
func slide_in(kinds: Array[RoomKind]) -> void:
	var step: Tween = null
	var after := 0.0
	for kind in _cards:
		if not kinds.has(kind) or _coming.has(kind):
			continue
		if step == null:
			step = create_tween().set_parallel()
			_closed.drop_lock(_card_rect(_cards.find(kind)))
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
	if not Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()):
		_fold(true)


## Look again at what can be paid for.
func refresh() -> void:
	for k in _cards.size():
		_dear[k] = rooms.is_too_dear(_cards[k])
		_why[k] = _no_place[k] if _no_place[k] != "" else rooms.why_not_another(_index, _cards[k])
	queue_redraw()


## Those that can't stand in the house go down to one line, the others up again; `slowly`, or at once.
func _fold(slowly: bool) -> void:
	var from := _low.duplicate()
	var to := _why.map(func(why: String) -> float: return 0.0 if why == "" else 1.0)
	if from == to:
		return
	if _folding:
		_folding.kill()
	var step := func(far: float) -> void:
		for k in mini(from.size(), _low.size()):
			_low[k] = lerpf(from[k], to[k], far)
		_lay_out()
	if not slowly:
		step.call(1.0)
		return
	_folding = create_tween()
	_folding.tween_method(step, 0.0, 1.0, settings.card_low_seconds).set_trans(Tween.TRANS_SINE)


## The reason `why` on a low card.
func _in_short(kind: RoomKind, why: String) -> String:
	if not rooms.offers(_index, kind):
		return settings.low_elsewhere
	if _no_place[_cards.find(kind)] == "" or why == settings.nobody_waits % String(kind.id):
		return settings.low_there
	return settings.low_ground if kind.ground == RoomKind.Ground.ON else settings.low_shape


func _why_no_place(kind: RoomKind) -> String:
	if not rooms.offers(_index, kind):
		return settings.elsewhere_words
	if kind.sort == RoomKind.Sort.UTILITY and rooms.layout_of(_index).has_open(kind.id):
		return settings.nobody_waits % String(kind.id)   # one is enough for the whole house
	if rooms.has_place(_index, kind) or rooms.has_swap(_index, kind):
		return ""
	match kind.ground:
		RoomKind.Ground.ON: return "no place on the ground floor"
		RoomKind.Ground.OFF: return "no place off the ground floor"
	return NO_SHAPE


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point_at((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton and event.pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_click((event as InputEventMouseButton).position)
		accept_event()


func _point_at(at: Vector2) -> void:
	var now := _card_at(at)
	if now == _hover:
		return
	if _hover >= 0:
		rooms.unseen.erase(_cards[_hover])
	_hover = now
	_say(now)
	queue_redraw()


func _click(at: Vector2) -> void:
	var card := _card_at(at)
	if card >= 0:
		picked.emit(_cards[card])


# --- Layout ---

func _measure() -> void:
	_pitch = minf(settings.card_most + settings.card_gap, (size.y - _closed.height()) / maxi(_cards.size(), 1))
	_lay_out()


## The closed ones go under the last card.
func _lay_out() -> void:
	_closed.position = Vector2(0.0, _top_of(_cards.size()))
	_closed.size.x = size.x
	queue_redraw()


## How far down card `card` begins.
func _top_of(card: int) -> float:
	var out := 0.0
	for k in card:
		out += _high(k) + settings.card_gap
	return out


func _high(card: int) -> float:
	var whole := _pitch - settings.card_gap
	return lerpf(whole, minf(settings.card_low, whole), _low[card])


func _card_rect(card: int) -> Rect2:
	var slide := settings.card_shift if in_hand and _cards[card] == in_hand else 0.0
	slide -= (1.0 - _coming.get(_cards[card], 1.0)) * (size.x + global_position.x)
	return Rect2(slide, _top_of(card), size.x - settings.card_shift, _high(card))


func _card_at(at: Vector2) -> int:
	for k in _cards.size():
		if _card_rect(k).has_point(at):
			return k
	return -1


# --- Drawing ---

func _draw() -> void:
	for k in _cards.size():
		_draw_card(k)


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
	var waits := goes and _dear[card]
	var fresh := rooms.unseen.has(kind)
	var paper := U.yellow if card == _hover else (settings.paper_new if fresh else settings.paper)
	if can or waits or held:
		r = Ink.button(self, r, paper, card == _hover)
		if held:
			draw_rect(r, U.ink, false, 2.5)
	else:
		Ink.paper(self, r, paper if card == _hover else settings.paper_pale)
	RoomSigns.draw_shape(self, kind, Rect2(r.position + Vector2(8.0, 0.0), Vector2(settings.chips_width, r.size.y)),
			settings.chip)
	var x := r.position.x + settings.chips_width + 12.0
	if _low[card] > 0.5:
		_draw_low(card, r, x)
		return
	var top := r.position.y + r.size.y / 2.0 - 7.0
	draw_string(_head, Vector2(x, top), kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE, U.ink)
	var line := Vector2(x, top + 25.0)
	var given := rooms.is_given(kind)
	var full := waits and pencil.why_not_wait() != ""
	var needs := economy.words.needs_of(_index, kind) if held else ""
	if goes and needs != "":
		draw_string(_body, line, settings.needs_too % needs, HORIZONTAL_ALIGNMENT_LEFT, r.end.x - x - 10.0, TEXT_SIZE, U.ink)
	elif goes:
		var idle := economy.hands_for(_index, kind, [], true)
		var signs := RoomSigns.to_find(kind, idle.plain, idle.skilled) if kind.sort in [RoomKind.Sort.SHOP, RoomKind.Sort.OFFICE] and idle.all() < kind.seats() \
				else RoomSigns.of(kind, idle.plain, idle.skilled, _cards)
		var gain := economy.words.gain_line(_index, kind)
		if gain != "":
			signs = gain
		var words := settings.line_full if full else (settings.draw_words if waits and not pencil.has_drawn else "")
		if given:
			words = settings.given_words
		if words == settings.draw_words and x + IconText.width(signs, _number, TEXT_SIZE) \
				> r.end.x - 18.0 - IconText.width(words, _number, TEXT_SIZE):
			words = ""   # the pencil beside the price says it too
		var from := IconText.draw_back(self, Vector2(r.end.x - 10.0, line.y), words,
				_number, TEXT_SIZE, U.muted.darkened(0.25))
		if words != "" and x + IconText.width(signs, _number, TEXT_SIZE) > from - 8.0:   # what it makes can wait, or who runs it
			signs = signs.get_slice("{arrow}", int(kind.sort == RoomKind.Sort.UTILITY)).strip_edges()
		IconText.draw(self, line, signs, _number, TEXT_SIZE, U.ink)
	else:
		draw_string(_body, line, _why[card], HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE, U.muted.darkened(0.25))
	if kind.ground == RoomKind.Ground.ON:
		FloorNumber.draw_ground(self, Vector2(x + _head.get_string_size(kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE).x
				+ settings.ground_mark / 2.0 + 7.0, top - 6.0), settings.ground_mark, settings.ground_lit)
	var paperwork := roundi(rooms.paperwork_of(kind))
	if not rooms.offers(_index, kind):
		return
	var jump := sin(_jumping * TAU * 2.0) * settings.price_jump if kind == in_hand else 0.0
	IconText.draw_back(self, Vector2(r.end.x - 10.0 + jump, top),
			settings.given_price % kind.upkeep_paperwork if given else ("{pencil}" if waits and not full else "") + "$%d" % roundi(kind.money)
			+ (settings.price_paper % paperwork if paperwork > 0 else ""), _number, NAME_SIZE,
			U.red if full or goes and (economy.runs_dry(_index, kind) or economy.leaves_little(_index, kind)) else U.ink)
	if fresh:
		draw_set_transform(r.position + Vector2(-24.0, 2.0), deg_to_rad(-7.0))
		var scrap := Rect2(0.0, -8.0, 50.0, 23.0)
		draw_rect(scrap, U.tape_color)
		draw_string(_body, Vector2(9.0, 9.0), settings.new_word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_SIZE, U.ink)
		draw_set_transform(Vector2.ZERO)


## Its name, and why it can't stand here.
func _draw_low(card: int, r: Rect2, x: float) -> void:
	var base := r.get_center().y + 6.0
	var ink := U.muted.darkened(0.25)
	draw_string(_head, Vector2(x, base), _cards[card].title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE, ink)
	IconText.draw_back(self, Vector2(r.end.x - 10.0, base), _in_short(_cards[card], _why[card]), _body, TEXT_SIZE, ink)


## The words for card `card`, on a yellow note beside it.
func _say(card: int) -> void:
	_note.visible = card >= 0
	if card < 0:
		return
	var kind := _cards[card]
	var lines := PackedStringArray([kind.note])
	if _why[card] != "" and _why[card] != NO_SHAPE:   # the line itself says that
		lines.append(_why[card].left(1).to_upper() + _why[card].substr(1) + ".")
	var alarm := ""
	var asking := economy.homes_asking_for(_index, kind.id)
	if asking > 0:
		lines.append("%d home%s here need%s it." % [asking, "" if asking == 1 else "s", "s" if asking == 1 else ""])
	elif economy.words.warning_for(_index, kind) != "":
		lines.append(economy.words.warning_for(_index, kind) + ".")
	if economy.leaves_little(_index, kind):
		lines.append(settings.left_over % PayScrap.money_a_second(economy.money_after(_index, kind)))
	elif kind.upkeep_paperwork == 0.0 and economy.runs_dry(_index, kind):
		lines.append(settings.left_over % PayScrap.paperwork_a_second(economy.paperwork_after(_index, kind)))
	if kind.upkeep_paperwork > 0.0 and economy.paperwork_after(_index, kind) < 0.0:
		alarm = settings.paper_short % -economy.paperwork_after(_index, kind)
	_put_words("\n".join(lines), _card_rect(card), alarm)


func _put_words(text: String, beside: Rect2, alarm := "") -> void:
	_note.visible = text != ""
	_words.text = text
	_alarm.text = alarm
	_alarm.visible = alarm != ""
	_note.reset_size()
	_note.position = Vector2(size.x - settings.card_shift + 10.0, beside.position.y + 4.0)
