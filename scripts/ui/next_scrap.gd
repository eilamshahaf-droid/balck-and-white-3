class_name NextScrap
extends Control
## What is built next (Pencil.next), in the row under the money: the picture of the room, its house, how much of
## its price there is, and a thin bar of that. Under the hand its house has a line round it and the two after it
## hang below; a click opens the house. No drawing, no scrap. While the player spends on something else (Pencil.is_held)
## it says that it waits.

## Open the house of building `index`.
signal asked(index: int)
## The hand is on it, or off it again (-1).
signal pointed(index: int)

const S: UiSettings = preload("res://data/ui.tres")

var pencil: Pencil
var editor: RoomEditor
var sheet: LastName   # it lies where the next ones would hang

var _plan: Pencil.Plan
var _then: Array[Pencil.Plan] = []
var _sum := ""
var _share := 0.0
var _hot := false

@onready var _font: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	top_level = true
	visible = false
	size.y = S.money_row_high
	mouse_entered.connect(_warm.bind(true))
	mouse_exited.connect(_warm.bind(false))


## Look again at what is next and what there is for it.
func refresh() -> void:
	var before := _plan
	_plan = null if pencil.line.is_empty() or pencil.is_asking(pencil.next()) else pencil.next()
	visible = _plan != null
	if not visible:
		if before and _hot:
			_warm(false)
		return
	var cost := pencil.price(_plan)
	_sum = pencil.sum_so_far(_plan) if not pencil.is_held else "$%d" % roundi(cost.x) if cost.x > 0.0 else "{paper}%d" % roundi(cost.y)
	_share = pencil.wait(_plan).share
	_then = pencil.line.filter(func(plan: Pencil.Plan) -> bool: return plan != _plan and not pencil.is_asking(plan))
	_then.resize(mini(_then.size(), S.next_then))
	size.x = _write(false)
	if _hot and before != _plan:
		pointed.emit(_plan.index)
	queue_redraw()


func _warm(on: bool) -> void:
	_hot = on and not pencil.is_held
	pointed.emit(_plan.index if _hot and _plan else -1)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT and _plan and not pencil.is_held:
		accept_event()
		asked.emit(_plan.index)


func _draw() -> void:
	if _plan == null:
		return
	Ink.hang(self, Vector2(S.money_row_pad * 2.0, 0.0), S.money_row_down)
	if pencil.is_held:
		Ink.paper(self, Rect2(Vector2.ZERO, size), S.tape_color)
	else:
		Ink.button(self, Rect2(Vector2.ZERO, size), S.yellow if _hot else S.tape_color, _hot)
	_write(true)
	if pencil.is_held:
		return
	var bar := Rect2(0.0, size.y - S.next_bar, size.x, S.next_bar)
	draw_rect(bar, S.note_paper.lightened(0.6))
	draw_rect(Rect2(bar.position, bar.size * Vector2(_share, 1.0)), S.freedom)
	draw_rect(bar, S.ink, false, 1.5)
	if _hot and not _then.is_empty() and not sheet.visible:
		_draw_then(Vector2(0.0, size.y + 12.0))


## The scrap's own line; returns how wide the scrap is.
func _write(on: bool) -> float:
	var x := _draw_house(on, _plan, S.next_words, Vector2(8.0, S.money_row_base)) + 10.0
	if on:
		IconText.draw(self, Vector2(x, S.money_row_base), _sum, _number, S.money_row_font, S.ink)
	x += IconText.width(_sum, _number, S.money_row_font) + S.money_row_pad
	if not pencil.is_held:
		return x
	var wide := _font.get_string_size(S.next_waits, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.money_row_font).x + 16.0
	if on:
		var box := Rect2(x, 4.0, wide, size.y - 8.0)
		draw_rect(box, S.note_paper.lightened(0.6))
		draw_rect(box, S.ink, false, 1.5)
		draw_string(_font, Vector2(x + 8.0, S.money_row_base), S.next_waits, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.money_row_font, S.ink)
	return x + wide + 4.0


## The picture of the room of `plan`, and `words` with its house, from `at` on; returns where that ends.
func _draw_house(on: bool, plan: Pencil.Plan, words: String, at: Vector2) -> float:
	var frame := Rect2(at + Vector2(0.0, -S.next_picture.y + 5.0), S.next_picture)
	var x := frame.end.x + 10.0
	var number := pencil.districts.number_of(plan.index)
	if on:
		_draw_room(frame, plan.drawing.kind)
	if number == 0:   # it has none before its first room stands
		words += " " + pencil.districts.city.address_of(plan.index)
	if on:
		draw_string(_font, Vector2(x, at.y), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.money_row_font, S.ink)
	x += _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.money_row_font).x
	if number == 0:
		return x
	x += 6.0
	if on:
		HousePlate.draw_on(self, Rect2(Vector2(x, at.y - S.plate_size.y + 6.0), S.plate_size), str(number))
	return x + S.plate_size.x


## The middle of the room's picture, as large as `frame`; a room in its colour while it is being taken.
func _draw_room(frame: Rect2, kind: RoomKind) -> void:
	var picture := editor.picture_of(kind)
	if picture:
		var whole := picture.get_size()
		var cut := frame.size * minf(whole.x / frame.size.x, whole.y / frame.size.y)
		draw_texture_rect_region(picture, frame, Rect2((whole - cut) / 2.0, cut))
	else:
		draw_rect(frame, kind.color)
	draw_rect(frame, S.ink, false, 1.5)


## The next ones after it, each with its price.
func _draw_then(at: Vector2) -> void:
	var wide := size.x
	var rows: Array[String] = []
	for plan in _then:
		var cost := pencil.price(plan)
		rows.append("$%d" % roundi(cost.x) if cost.x > 0.0 else "{paper}%d" % roundi(cost.y))
		wide = maxf(wide, _draw_house(false, plan, S.next_house, Vector2(12.0, 0.0)) + IconText.width(rows[-1], _number, S.money_row_font) + 40.0)
	Ink.paper(self, Rect2(at, Vector2(wide, 30.0 + S.next_row * _then.size())), S.tape_color)
	draw_string(_font, at + Vector2(12.0, 21.0), S.next_then_words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.muted.darkened(0.3))
	for k in _then.size():
		var base := at.y + 30.0 + S.next_row * k + 23.0
		_draw_house(true, _then[k], S.next_house, Vector2(12.0, base))
		IconText.draw_back(self, Vector2(wide - S.money_row_pad, base), rows[k], _number, S.money_row_font, S.ink)
