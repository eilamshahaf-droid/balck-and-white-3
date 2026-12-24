class_name PinkSlip
extends PanelContainer
## One of City Hall's pink cards under the exposure dial, all of the same height: a head at the left, who or
## where and how soon typed beside it, and one line under that. AuditForm (one inspector), NeighbourSlip,
## TapeSlip and SleepSlip fill it in.

## A click on it.
signal pressed

const I: InspectorSettings = preload("res://data/inspectors.tres")
const S: UiSettings = preload("res://data/ui.tres")

## What it is about is over: it slides away.
var leaving := false

var _is_hot := false
var _hides_glove := false   # in the city: the glove is under it, so the pointer shows
var _face := TextureRect.new()
var _title := Label.new()
var _plate := HousePlate.new()
var _clock_label := Label.new()
var _line := IconLabel.new()
var _gap := Control.new()   # what the plate leaves free, so that the clock ends the line


func _init(hides_glove: bool) -> void:
	_hides_glove = hides_glove


func _ready() -> void:
	theme_type_variation = &"PinkForm"
	custom_minimum_size = S.form_size
	size = S.form_size
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	add_child(row)
	_face.custom_minimum_size = S.form_face
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_face)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(box)
	_title.theme_type_variation = &"FormHeader"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_clock_label.theme_type_variation = &"Number"
	_line.theme_type_variation = &"SlipText"
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 8)
	_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part: Control in [_title, _plate, _gap, _clock_label]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(part)
	box.add_child(top)
	box.add_child(_line)
	for part: Control in [row, _face, box, top, _gap, _title, _clock_label, _line]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_entered.connect(_on_pointed.bind(true))
	mouse_exited.connect(_on_pointed.bind(false))
	tree_exiting.connect(_on_pointed.bind(false))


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


## `title` typed over `line`, with `left` seconds on the clock; none of them while it is empty, or under 0.
func _write(title: String, line: String, left := -1.0) -> void:
	_say(_title, title)
	_title.visible = title != ""
	_gap.visible = title == ""
	_line.text = line
	_line.visible = line != ""
	_say(_clock_label, PayScrap.clock(left) if left >= 0.0 else "")
	_clock_label.visible = left >= 0.0


static func _say(label: Label, words: String) -> void:
	if label.text != words:
		label.text = words
