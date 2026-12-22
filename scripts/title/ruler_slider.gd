class_name RulerSlider
extends VBoxContainer
## A setting from 0 to 100% as a yellow ruler with a brass drawing pin on it: the name and
## the percent above, a hint beside them.

signal changed(value: float)

const STEP := 0.05
const RULER_TOP := 24.0   # the pin's head stands above the ruler
const MARK := 10.0        # pixels between two marks, every fifth one long

var _s: TitleSettings
var _slider := HSlider.new()
var _ruler := Control.new()
var _percent := Label.new()


func _init(settings: TitleSettings, id: StringName, value: float) -> void:
	_s = settings
	var words: Array = _s.rows[id]
	var line := HBoxContainer.new()
	add_child(line)
	var label := Label.new()
	label.text = words[0]
	label.theme_type_variation = &"FormText"
	line.add_child(label)
	_percent.theme_type_variation = &"Number"
	_percent.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_percent)
	var hint := Label.new()
	hint.text = words[1]
	hint.theme_type_variation = &"FormHint"
	line.add_child(hint)
	_slider.max_value = 1.0
	_slider.step = STEP
	_slider.value = value
	_slider.custom_minimum_size.y = RULER_TOP + _s.ruler_height
	_slider.theme_type_variation = &"Ruler"
	_slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_slider.value_changed.connect(_on_changed)
	add_child(_slider)
	_ruler.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ruler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ruler.draw.connect(_draw_ruler)
	_slider.add_child(_ruler)
	_show_percent()


func _on_changed(value: float) -> void:
	_show_percent()
	_ruler.queue_redraw()
	changed.emit(value)


func _show_percent() -> void:
	_percent.text = "%d%%" % roundi(_slider.value * 100.0)


func _draw_ruler() -> void:
	var strip := Rect2(0.0, RULER_TOP, _ruler.size.x, _s.ruler_height)
	_ruler.draw_rect(strip, _s.ruler_color)
	_ruler.draw_rect(strip, _s.ruler_edge, false, 1.5, true)
	for i in floori(strip.size.x / MARK) + 1:
		_ruler.draw_rect(Rect2(i * MARK, RULER_TOP, 1.5, 15.0 if i % 5 == 0 else 9.0), _s.ruler_ink)
	var pin := _s.tack.get_size() / 2.0   # drawn at twice its size on screen
	var x := _slider.value * (_ruler.size.x - pin.x)
	_ruler.draw_texture_rect(_s.tack, Rect2(Vector2(x, 0.0), pin), false)
