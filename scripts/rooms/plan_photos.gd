class_name PlanPhotos
extends Control
## "Like one of these?": beside an empty house in the room editor lie photographs of up to three
## of yours that would go into it (HousePlan), each with what it is the best at. The one
## under the hand lies large and yellow over the rest, as it would stand in this house, and its rooms
## stand there in pencil; a click sends the builders, who put them up one by one (Pencil). From then
## on a button to stop them lies in the same place. The photographs go when a room of the player's
## own stands in the house.

## The hand is on `plan` now (null: on none).
signal pointed(plan: HousePlan)
signal chosen(plan: HousePlan)

const U: UiSettings = preload("res://data/ui.tres")
const TITLE := 40.0
const TEXT := 16

var settings: DollhouseSettings
var rooms: Rooms
var economy: Economy
var pencil: Pencil

var _index := -1
var _plans: Array[HousePlan] = []
var _hot := -1
var _built := Vector2i.ZERO
var _stop := Button.new()
var _title := Label.new()
var _large := Control.new()   # over the papers above

@onready var _number: Font = get_theme_font(&"font", &"Number")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _pen: Font = get_theme_font(&"font", &"Handwriting")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(_point.bind(-1))
	size = Vector2(settings.card_width, _tall())
	_title.theme_type_variation = &"MatTitle"
	_title.add_theme_font_size_override(&"font_size", 26)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size = Vector2(size.x, TITLE)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_stop.theme_type_variation = &"TapeButton"
	_stop.text = settings.plan_stop
	_stop.focus_mode = Control.FOCUS_NONE
	_stop.pressed.connect(func() -> void: pencil.stop_builders(_index))
	add_child(_stop)
	_large.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_large.size = settings.plan_large
	_large.position = Vector2((size.x - _large.size.x) / 2.0, TITLE - 8.0 - _large.size.y)
	_large.draw.connect(_draw_large)
	add_child(_large)
	visible = false


## Look again at what building `index` could be like.
func look(index: int) -> void:
	_index = index
	_plans.clear()
	_built = pencil.built_in(index)
	var layout := rooms.layout_of(index)
	if rooms.reached >= rooms.settings.plans_from and layout.is_untouched() and layout.drawings.is_empty() \
			and rooms.undo_rooms(index).is_empty():   # those lie in the same place
		_plans = HousePlan.all_for(index, rooms, economy)
	_stop.visible = _built.y > 0
	_stop.position = Vector2((size.x - _stop.get_combined_minimum_size().x) / 2.0, TITLE + 8.0)
	_title.text = settings.plan_built % [_built.x, _built.y] if _stop.visible else settings.plan_title
	visible = _stop.visible or not _plans.is_empty()
	size.y = _tall()
	_hot = -1
	_large.visible = false
	queue_redraw()


## The photographs, or only the button.
func _tall() -> float:
	return TITLE + (settings.plan_small.y + 12.0 if _built.y == 0 else _stop.get_combined_minimum_size().y + 8.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_point(_at((event as InputEventMouse).position))
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _hot >= 0:
		accept_event()
		chosen.emit(_plans[_hot])


func _at(at: Vector2) -> int:
	for k in _plans.size():
		if photo(k).has_point(at):
			return k
	return -1


func _point(k: int) -> void:
	if k == _hot:
		return
	_hot = k
	_large.visible = k >= 0
	_large.queue_redraw()
	pointed.emit(_plans[k] if k >= 0 else null)
	queue_redraw()


## Where photograph `k` lies.
func photo(k: int) -> Rect2:
	var step := settings.plan_small.x + settings.plan_gap
	var left := (size.x - step * _plans.size() + settings.plan_gap) / 2.0
	return Rect2(Vector2(left + k * step, TITLE + 6.0), settings.plan_small)


func _draw() -> void:
	for k in _plans.size():
		var r := photo(k)
		var plan := _plans[k]
		draw_set_transform(r.get_center(), deg_to_rad(settings.plan_tilt(k)))
		var paper := Rect2(-r.size / 2.0, r.size)
		_draw_paper(self, paper, k == _hot)
		var x := paper.position.x + settings.plan_edge
		var y := paper.position.y
		draw_string(_pen, Vector2(x, y + 19.0), settings.plan_reason(plan.why), HORIZONTAL_ALIGNMENT_LEFT, -1.0,
				_fitting(settings.plan_reason(plan.why), paper.size.x - settings.plan_edge * 2.0), U.blue)
		_draw_house(self, Rect2(x + 3.0, y + 26.0, paper.size.x - settings.plan_edge * 2.0 - 6.0, settings.plan_house), plan)
		y += 26.0 + settings.plan_house
		IconText.draw(self, Vector2(x, y + 22.0), PayScrap.money_a_second(plan.earns()), _number, TEXT, U.ink)
		IconText.draw(self, Vector2(x, y + 45.0), "{pull}+%d" % roundi(plan.sum.points), _number, TEXT, U.ink)
		_write_back(self, Vector2(paper.end.x - settings.plan_edge, y + 45.0), _name_of(plan), _number, settings.plan_number)
		_write_back(self, Vector2(paper.end.x - settings.plan_edge, y + 22.0), "$%d" % roundi(plan.money), _number, U.ink)
	draw_set_transform(Vector2.ZERO)


## The one under the hand, with all there is to know before the click.
func _draw_large() -> void:
	if _hot < 0:
		return
	var plan := _plans[_hot]
	var paper := Rect2(Vector2.ZERO, _large.size)
	_draw_paper(_large, paper, true)
	var left := settings.plan_edge + 6.0
	var right := paper.end.x - left
	_large.draw_string(_number, Vector2(left, 27.0), _name_of(plan), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 22, settings.plan_number)
	_write_back(_large, Vector2(right, 27.0), settings.plan_reason(plan.why), _pen, U.blue, 22)
	_draw_house(_large, Rect2(left + 3.0, 38.0, right - left - 6.0, settings.plan_house_large), plan)
	var y := 38.0 + settings.plan_house_large
	IconText.draw(_large, Vector2(left, y + 28.0), PayScrap.money_a_second(plan.earns()), _number, 18, U.ink)
	_write_back(_large, Vector2(right, y + 28.0), "{pull}+%d" % roundi(plan.sum.points), _number, U.ink, 18)
	_large.draw_line(Vector2(left, y + 40.0), Vector2(right, y + 40.0), U.ink, 1.5)
	var count := plan.to_build().size()
	IconText.draw(_large, Vector2(left, y + 64.0), settings.plan_price_money % roundi(plan.money) if plan.paperwork <= 0.0
			else settings.plan_price % [roundi(plan.money), roundi(plan.paperwork)], _number, 18, U.ink)
	_write_back(_large, Vector2(right, y + 64.0), settings.plan_room if count == 1 else settings.plan_rooms % count,
			_number, U.ink, 18)
	var now := plan.built_now(economy.treasury.money, economy.faith.belief_pool, rooms)
	_write_back(_large, Vector2(right, y + 90.0), settings.plan_all_now if now == count
			else settings.plan_now % [now, count - now], _body, U.ink, 17)


func _draw_paper(on: CanvasItem, r: Rect2, hot: bool) -> void:
	on.draw_rect(Rect2(r.position + Vector2(4, 6), r.size), settings.shadow)
	on.draw_rect(r, U.yellow if hot else Color.WHITE)
	if hot:
		on.draw_rect(r, U.ink, false, 2.5)


func _draw_house(on: CanvasItem, r: Rect2, plan: HousePlan) -> void:
	HousePicture.draw(on, r, plan.layout, true)
	HousePicture.cross_out(on, r, plan.layout, plan.crossed())


## The number of its house; nothing for one that has none.
func _name_of(plan: HousePlan) -> String:
	var n := rooms.districts.number_of(plan.source)
	return str(n) if n > 0 else ""


func _fitting(words: String, wide: float) -> int:
	var px := 20
	while px > TEXT and _pen.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x > wide:
		px -= 1
	return px


func _write_back(on: CanvasItem, at: Vector2, words: String, font: Font, color: Color, px := TEXT) -> void:
	IconText.draw_back(on, at, words, font, px, color)
