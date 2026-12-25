class_name PlanPhotos
extends Control
## "Like one of these?": on a paper in an empty house in the room editor, or beside one with a room or two in
## it, lie photographs of up to three of yours that would go into it (HousePlan), each with what it is the best
## at. The one under the hand is yellow and lies large beside the house, as it would stand in this one, and its
## rooms stand there in pencil; a click sends the builders, who put them up one by one (Pencil). With a room in
## the hand the photographs lie beside the house, out of the way, and so does the button that stops the builders.
## In a new headquarters that button rubs out what is remembered of the last one, and one over it has all of it built and says
## what that comes to, with a pencil while there isn't enough for all.

## The hand is on `plan` now (null: on none).
signal pointed(plan: HousePlan)
signal chosen(plan: HousePlan)

const Sfx := preload("res://scripts/sfx.gd")
const U: UiSettings = preload("res://data/ui.tres")
const TITLE := 40.0
const TITLE_TWO := 74.0   # of two lines
const TEXT := 16
const PRICE_LINE := 24.0   # under the words on that button

var settings: DollhouseSettings
var rooms: Rooms
var economy: Economy
var pencil: Pencil

var _index := -1
var _plans: Array[HousePlan] = []
## The player clicked into the house beside them: from then on they lie there too.
var is_aside := false

var _hot := -1
var _in_house := false
var _aside := Vector2.ZERO   # its place beside the house
var _goal := Vector2.ZERO
var _built := Vector2i.ZERO
var _remembered := false
var _stop := Button.new()
var _all := Button.new()
var _title := Label.new()
var _large := Control.new()   # over the papers above

@onready var _number: Font = get_theme_font(&"font", &"Number")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _pen: Font = get_theme_font(&"font", &"Handwriting")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(_point.bind(-1))
	size = Vector2(settings.card_width, tall())
	_title.theme_type_variation = &"MatTitle"
	_title.add_theme_font_size_override(&"font_size", 26)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size = Vector2(size.x, TITLE)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.resized.connect(queue_redraw)
	add_child(_title)
	for button: Button in [_all, _stop]:
		button.theme_type_variation = &"TapeButton"
		button.focus_mode = Control.FOCUS_NONE
	_all.text = settings.plan_build_all + "\n "
	_all.draw.connect(_draw_price)
	_all.pressed.connect(func() -> void:
		Sfx.ui(get_tree(), &"pencil")
		pencil.take_up_all())
	add_child(_all)
	_stop.pressed.connect(func() -> void:
		if _remembered:
			Sfx.ui(get_tree(), &"room_removed")
			pencil.forget()
		else:
			pencil.stop_builders(_index))
	add_child(_stop)
	_large.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_large.size = settings.plan_large
	_large.draw.connect(_draw_large)
	add_child(_large)
	visible = false


## What of the house lies under them, on this board.
func covers() -> Rect2:
	return get_rect() if visible and _in_house else Rect2()


## Look again at what building `index` could be like.
func look(index: int) -> void:
	_index = index
	_plans.clear()
	_built = pencil.built_in(index)
	_remembered = pencil.is_remembered(index)
	var layout := rooms.layout_of(index)
	if _is_time() and layout.yours() <= rooms.settings.plan_begun and layout.drawings.is_empty() and not _remembered \
			and rooms.undo_rooms(index).is_empty():   # first what was taken out can come back
		_plans = HousePlan.all_for(index, rooms, economy)
	_stop.visible = _built.y > 0 or _remembered
	_stop.text = settings.plan_rub_out if _remembered else settings.plan_stop
	_stop.custom_minimum_size.x = 0.0
	_all.visible = _remembered
	_all.custom_minimum_size.x = IconText.width(_price(), _number, TEXT) + 32.0
	_all.reset_size()
	if _remembered:
		_stop.custom_minimum_size.x = _all.size.x
	_stop.reset_size()
	_all.position = Vector2((size.x - _all.size.x) / 2.0, _head() + 8.0)
	_stop.position = Vector2((size.x - _stop.size.x) / 2.0, (_all.get_rect().end.y if _remembered else _head()) + 8.0)
	_title.text = settings.plan_remembered if _remembered else _still_to_build(index) if _stop.visible \
			else settings.plan_title
	_title.size.y = _head()
	visible = _stop.visible or not _plans.is_empty()
	size.y = tall()
	_hot = -1
	_large.visible = false
	queue_redraw()


func _still_to_build(index: int) -> String:
	var rooms_left := pencil.still_in(index)
	return settings.plan_built_one if rooms_left == 1 else settings.plan_built % rooms_left


## Has the player won a block, or furnished a few houses by hand: whoever does the same again and again is asked.
func _is_time() -> bool:
	return rooms.reached >= rooms.settings.plans_from or rooms.districts.planned_buildings().filter(func(b: Node3D) -> bool:
		var there := rooms.districts.index_of(b)
		return not rooms.districts.is_guest(there) and not rooms.layout_of(there).is_untouched()).size() >= rooms.settings.plans_after


## They lie in the `house`, or at `aside` with a room in the hand; the button always lies there.
func lie(house: Rect2, aside: Vector2, is_busy: bool) -> void:
	var was := _in_house
	_in_house = not is_busy and not is_aside and rooms.layout_of(_index).is_untouched() and not _stop.visible and not _plans.is_empty()
	_aside = aside
	size.x = settings.plan_gap * 2.0 + (settings.plan_small.x + settings.plan_gap) * maxi(_plans.size(), 2) if _in_house else settings.card_width
	size.y = tall() + (settings.plan_gap if _in_house else 0.0)
	_goal = (house.get_center() - size / 2.0).floor() if _in_house else aside
	_title.size.x = size.x
	_title.theme_type_variation = &"Handwriting" if _in_house else &"MatTitle"
	if was == _in_house or not is_visible_in_tree():
		position = _goal
	set_process(position != _goal)
	_large.position = _aside - _goal + Vector2((settings.card_width - _large.size.x) / 2.0, tall() - _large.size.y)
	queue_redraw()


func _process(delta: float) -> void:
	position = position.lerp(_goal, 1.0 - exp(-settings.plan_slides * delta))
	if position.distance_to(_goal) < 1.0:
		position = _goal
		set_process(false)


func _head() -> float:
	return TITLE_TWO if _remembered else TITLE


## The photographs, or only the button.
func tall() -> float:
	return _head() + (settings.plan_small.y + 12.0 if not _stop.visible else _stop.get_combined_minimum_size().y + 8.0 \
			+ (_all.get_combined_minimum_size().y + 8.0 if _remembered else 0.0))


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
	if _in_house:
		Ink.paper(self, Rect2(Vector2.ZERO, size), Color.WHITE)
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
		IconText.draw(self, Vector2(x, y + 22.0), PayScrap.brings(plan.earns()), _number, TEXT, U.ink)
		IconText.draw(self, Vector2(x, y + 45.0), "{pull}+%d" % roundi(plan.sum.points), _number, TEXT, U.ink)
		draw_string(_body, Vector2(x, y + 67.0), _name_of(plan), HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, U.ink)
		_write_back(self, Vector2(paper.end.x - settings.plan_edge, y + 89.0), "$%d" % roundi(plan.money), _number, U.ink)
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
	IconText.draw(_large, Vector2(left, y + 28.0), PayScrap.brings(plan.earns()), _number, 18, U.ink)
	_write_back(_large, Vector2(right, y + 28.0), "{pull}+%d" % roundi(plan.sum.points), _number, U.ink, 18)
	_large.draw_line(Vector2(left, y + 40.0), Vector2(right, y + 40.0), U.ink, 1.5)
	var count := plan.to_build().size()
	IconText.draw(_large, Vector2(left, y + 64.0), settings.plan_price_money % roundi(plan.money) if plan.paperwork <= 0.0
			else settings.plan_price % [roundi(plan.money), roundi(plan.paperwork)], _number, 18, U.ink)
	_write_back(_large, Vector2(right, y + 64.0), settings.plan_room if count == 1 else settings.plan_rooms % count,
			_number, U.ink, 18)
	if not plan.hung.is_empty():
		_large.draw_string(_body, Vector2(left, y + 90.0), settings.plan_windows % roundi(Sills.price_of_all(plan.hung)),
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, U.ink)
	var now := plan.built_now(economy.treasury.money, economy.faith.belief_pool, rooms)
	_write_back(_large, Vector2(right, y + 90.0), settings.plan_all_now if now == count
			else settings.plan_now % [now, count - now], _body, U.ink, 17)


## All that is remembered, and what it comes to.
func _price() -> String:
	var sum := pencil.price_of_remembered()
	var words := settings.plan_all_price % roundi(sum.x) if sum.y <= 0.0 else settings.plan_all_price_paper % [roundi(sum.x), roundi(sum.y)]
	return words if economy.treasury.can_afford(sum.x) and economy.faith.belief_pool >= sum.y else "{pencil}" + words


func _draw_price() -> void:
	var words := _price()
	IconText.draw(_all, Vector2((_all.size.x - IconText.width(words, _number, TEXT)) / 2.0, _all.size.y / 2.0 + PRICE_LINE - 6.0),
			words, _number, TEXT, U.ink)


func _draw_paper(on: CanvasItem, r: Rect2, hot: bool) -> void:
	Ink.button(on, r, U.yellow if hot else Color.WHITE, hot)


func _draw_house(on: CanvasItem, r: Rect2, plan: HousePlan) -> void:
	HousePicture.draw(on, r, plan.layout, true)
	HousePicture.cross_out(on, r, plan.layout, plan.crossed())


## Which house it is like; nothing for one that has no number.
func _name_of(plan: HousePlan) -> String:
	if plan.source < 0:
		return settings.plan_before
	var n := rooms.districts.number_of(plan.source)
	return settings.plan_as % n if n > 0 else ""


func _fitting(words: String, wide: float) -> int:
	var px := 20
	while px > TEXT and _pen.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x > wide:
		px -= 1
	return px


func _write_back(on: CanvasItem, at: Vector2, words: String, font: Font, color: Color, px := TEXT) -> void:
	IconText.draw_back(on, at, words, font, px, color)
