class_name HouseTitle
extends Control
## Over the house in the planner: its number as on its roof, its name, and an arrow to the house of yours
## before it and after it.

## The hand wants the house `building`.
signal asked(building: Node3D)

const S: DollhouseSettings = preload("res://data/dollhouse.tres")
const UI: UiSettings = preload("res://data/ui.tres")

var districts: Districts

var _index := -1
var _name := Label.new()
var _number := HousePlate.new()
var _longest := 0.0               # the longest name in the city, in pixels
var _arrows: Array[Button] = []   # to the house before and after


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.theme_type_variation = &"MatTitle"
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name)
	_number.letters = S.title_plate_font
	_number.size = S.title_plate
	add_child(_number)
	for step: int in [-1, 1]:
		var arrow := Button.new()
		arrow.theme_type_variation = &"TapeButton"
		arrow.focus_mode = Control.FOCUS_NONE
		arrow.custom_minimum_size = S.title_arrow
		arrow.draw.connect(_draw_arrow.bind(arrow, step))
		arrow.size = arrow.custom_minimum_size
		arrow.pressed.connect(func() -> void: asked.emit(_beside(step)))
		add_child(arrow)
		_arrows.append(arrow)


## Write it for the house `index`, or -1, in the middle of this strip. The arrows stand clear of the longest
## name in the city, so they are always in the same place.
func write(index: int) -> void:
	_index = index
	var size_in := _name.get_theme_font_size(&"font_size")
	var font := _name.get_theme_font(&"font")
	var number_wide := 0.0
	if _index >= 0:
		_name.text = districts.title_of(_index).to_upper()   # a plain house is its number
		_number.number = districts.number_of(_index)   # a house that only asked has none yet
		number_wide = _number.size.x + (S.title_gap if _name.text != "" else 0.0) if _number.visible else 0.0
	_name.reset_size()
	if _longest == 0.0:
		for i in districts.buildings.size():
			_longest = maxf(_longest, font.get_string_size(districts.title_of(i).to_upper(),
					HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_in).x)
	var middle := Vector2(size.x / 2.0, S.title_middle)
	var field := minf(_longest + S.title_number, size.x - (S.title_arrow.x + S.title_gap) * 2.0)
	_name.position = middle + Vector2((number_wide - _name.size.x) / 2.0, -_name.size.y / 2.0)
	_number.position = Vector2(_name.position.x - number_wide, middle.y - _number.size.y / 2.0)
	for k in _arrows.size():
		var arrow := _arrows[k]
		arrow.visible = _index >= 0 and districts.planned_buildings().size() > 1
		arrow.position = middle + Vector2((field / 2.0 + S.title_gap) * (1.0 if k == 1 else -1.0)
				- (0.0 if k == 1 else S.title_arrow.x), -S.title_arrow.y / 2.0)
		arrow.queue_redraw()


## The house of yours `step` numbers on from this one, round and round; one that has none yet (it only
## asked) comes last.
func _beside(step: int) -> Node3D:
	var all := districts.planned_buildings()
	var place := func(b: Node3D) -> int: return posmod(districts.number_of(districts.index_of(b)) - 1, 1000)
	all.sort_custom(func(a: Node3D, b: Node3D) -> bool: return place.call(a) < place.call(b))
	return all[posmod(all.find(districts.buildings[_index]) + step, all.size())]


## Which way, and the plate of the house there; one with no number yet is only a house.
func _draw_arrow(arrow: Button, step: int) -> void:
	if _index < 0:
		return
	var number := districts.number_of(districts.index_of(_beside(step)))
	var down := Vector2(0.0, 2.0 if arrow.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED] else -1.0)
	var middle := arrow.size / 2.0 + down
	var font := arrow.get_theme_font(&"font", &"Number")
	arrow.draw_string(font, middle + Vector2(S.title_arrow.x * 0.27 * step - 7.0, 9.0), "<" if step < 0 else ">",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 26, UI.ink)
	var plate := Rect2(middle - Vector2(S.title_arrow.x * 0.13 * step, 0.0) - UI.plate_size / 2.0, UI.plate_size)
	if number > 0:
		HousePlate.draw_on(arrow, plate, str(number))
	else:
		UiIcon.draw_on(arrow, UiIcon.Kind.HOUSE, plate)
