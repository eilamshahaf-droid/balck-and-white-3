class_name PinkSlip
extends PanelContainer
## One of City Hall's pink cards under the exposure dial: a head at the left, who and where
## and how soon typed over it, then whole sentences, and at its foot what a click on the card does.
## Folded, it is the first line. AuditForm (one inspector) and NeighbourSlip fill it in.

## A click on it.
signal pressed

const I: InspectorSettings = preload("res://data/inspectors.tres")
const S: UiSettings = preload("res://data/ui.tres")

## What it is about is over: it slides away.
var leaving := false
## The camera is where the last click took it: the next one brings the old view back.
var is_shown := false

var _is_hot := false
var _is_folded := false
var _hides_glove := false   # in the city: the glove is under it, so the pointer shows
var _link_words := ""
var _face := TextureRect.new()
var _title := Label.new()
var _plate := HousePlate.new()
var _line := Label.new()
var _clock_label := Label.new()
var _wants := IconLabel.new()
var _cost := Label.new()       # what it means for the player
var _advice := Label.new()
var _link := Label.new()


func _init(link: String, hides_glove: bool) -> void:
	_link_words = link
	_hides_glove = hides_glove


func _ready() -> void:
	theme_type_variation = &"PinkForm"
	custom_minimum_size.x = S.form_width
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	add_child(row)
	_face.custom_minimum_size = S.form_face
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_face)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)
	_title.theme_type_variation = &"FormHeader"
	_line.theme_type_variation = &"SlipText"
	_clock_label.theme_type_variation = &"Number"
	_clock_label.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_clock_label.size_flags_stretch_ratio = 0.01   # a long name takes what it needs
	_wants.theme_type_variation = &"SlipText"
	_cost.theme_type_variation = &"SlipText"
	_advice.theme_type_variation = &"SlipText"
	for label: Label in [_title, _advice]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_link.theme_type_variation = &"SlipText"
	_link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_link.draw.connect(_draw_link)
	for line: Control in [_side_by_side([_title, _plate, _clock_label]), _line, _wants, _cost, _advice, _link]:
		box.add_child(line)
	for part: Control in [row, _face, box, _title, _line, _clock_label, _wants, _cost, _advice, _link]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_entered.connect(_on_pointed.bind(true))
	mouse_exited.connect(_on_pointed.bind(false))
	tree_exiting.connect(_on_pointed.bind(false))


func _side_by_side(parts: Array[Control]) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in parts:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(part)
	return row


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		accept_event()
		if not leaving:
			pressed.emit()


func _on_pointed(on: bool) -> void:
	_is_hot = on
	queue_redraw()
	if _hides_glove:
		Pointer.ask(self, on)


## Under the hand the card has a yellow edge.
func _draw() -> void:
	if _is_hot and not leaving:
		draw_rect(Rect2(Vector2.ZERO, size), S.yellow, false, S.form_edge)


func _draw_link() -> void:
	_link.draw_line(Vector2(0.0, _link.size.y - 1.0), Vector2(_link.size.x, _link.size.y - 1.0), S.ink, 1.5)


## Only its first line, or all of it.
func fold(on: bool) -> void:
	_is_folded = on
	_fit()


## Lines with nothing to say take no room.
func _fit() -> void:
	_say(_link, I.form_back if is_shown else _link_words)
	_clock_label.visible = _clock_label.text != ""
	_face.custom_minimum_size = S.form_face * (S.form_folded if _is_folded else 1.0)
	for label: Control in [_line, _wants, _cost, _advice]:
		label.visible = label.get(&"text") != "" and not _is_folded
	_link.visible = not _is_folded and not leaving and _link.text != ""
	reset_size()


static func _say(label: Label, words: String) -> void:
	if label.text != words:
		label.text = words


static func _clock(seconds: float) -> String:
	var whole := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [floori(whole / 60.0), whole % 60]
