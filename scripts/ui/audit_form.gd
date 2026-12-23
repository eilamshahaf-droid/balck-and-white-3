class_name AuditForm
extends PanelContainer
## City Hall's pink card about one inspector on his way: the number of the house he is after
## (or the name of the office), when he gets there and what he takes of what there is; the
## first one also what to do about it. The whole card is a button that goes to him. Folded, it
## is one line.

## A click on it: go to him.
signal pressed

const I: InspectorSettings = preload("res://data/inspectors.tres")
const S: UiSettings = preload("res://data/ui.tres")

var inspector: Inspector
## He is gone: the form slides away.
var leaving := false

var _advises := false
var _hides_glove := false   # in the city: the glove is under it, so the pointer shows
var _link := Label.new()
var _head := HBoxContainer.new()
var _target := Label.new()
var _before := Label.new()
var _plate := HousePlate.new()
var _after := Label.new()
var _clock_label := Label.new()
var _wants := IconLabel.new()
var _advice := Label.new()


## About `p_inspector`, who is after the house of yours with `number`, or with 0 the office
## called `target`.
func _init(p_inspector: Inspector, number: int, target: String, advise: bool, hides_glove: bool) -> void:
	inspector = p_inspector
	_advises = advise
	_hides_glove = hides_glove
	_plate.number = number
	_target.text = target
	_target.visible = number == 0


func _ready() -> void:
	theme_type_variation = &"PinkForm"
	custom_minimum_size.x = S.form_width
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var header := Label.new()
	header.theme_type_variation = &"PinkHeader"
	header.text = I.form_title
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_link.theme_type_variation = &"FormHeader"
	_link.text = I.form_link
	_link.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_link.draw.connect(_draw_link)
	_head.add_child(header)
	_head.add_child(_link)
	_target.theme_type_variation = &"FormHeader"
	_target.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	for part: Control in [_before, _plate, _after, _clock_label]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(part)
	_before.theme_type_variation = &"SlipText"
	_after.theme_type_variation = &"SlipText"
	_clock_label.theme_type_variation = &"Number"
	_wants.theme_type_variation = &"SlipText"
	_advice.theme_type_variation = &"PinkAdvice"
	_advice.text = I.form_advice
	_advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for line: Control in [_head, _target, row, _wants, _advice]:
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(line)
	mouse_entered.connect(_on_pointed.bind(true))
	mouse_exited.connect(_on_pointed.bind(false))
	tree_exiting.connect(_on_pointed.bind(false))


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		accept_event()
		pressed.emit()


func _on_pointed(on: bool) -> void:
	_link.set_meta(&"hot", on)
	_link.queue_redraw()
	if _hides_glove:
		Pointer.ask(self, on)


## The link is underlined, and yellow under the hand.
func _draw_link() -> void:
	if _link.get_meta(&"hot", false):
		_link.draw_rect(Rect2(Vector2.ZERO, _link.size).grow(4.0), S.yellow)
		_link.draw_string(_link.get_theme_font(&"font"), Vector2(0.0, _link.get_theme_font(&"font").get_ascent(16)),
				_link.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)
	_link.draw_line(Vector2(0.0, _link.size.y - 1.0), Vector2(_link.size.x, _link.size.y - 1.0), S.ink, 1.5)


## He wants `cost` paperwork and there is `have`.
func update(cost: float, have: float) -> void:
	var words := I.form_delayed
	var left := -1.0
	if inspector.arrived:
		words = I.form_watching
		left = inspector.inspecting_left
	elif inspector.is_walking():
		var away := inspector.seconds_away()
		var patience := inspector.patience_left()
		words = I.form_arrives if away < patience else I.form_gives_up
		left = minf(away, patience)
	_say(_before, words.get_slice("#", 0).strip_edges())
	_say(_after, words.get_slice("#", 1).strip_edges())
	_say(_clock_label, _clock(left) if left >= 0.0 else "")
	_wants.text = I.form_took % roundi(inspector.took) if inspector.asked else I.form_wants % [roundi(cost), floori(have)]
	_wants.theme_type_variation = &"PinkHeader" if have < cost and not inspector.asked else &"SlipText"
	_show_advice()


func _say(label: Label, words: String) -> void:
	if label.text != words:
		label.text = words


func fold(on: bool) -> void:
	_head.visible = not on
	_wants.visible = not on
	_show_advice()


func _show_advice() -> void:
	_advice.visible = _advises and _head.visible and not leaving and not inspector.asked
	reset_size()


static func _clock(seconds: float) -> String:
	var whole := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [floori(whole / 60.0), whole % 60]
