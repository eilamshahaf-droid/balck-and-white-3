class_name FormSheet
extends VBoxContainer
## A sheet of a City Hall form, filled from the top down: its header over a ruled line,
## labels, gaps and a tape button to go back.

var s: TitleSettings = load("res://data/title.tres")


func _init() -> void:
	add_theme_constant_override(&"separation", 0)


## The form's name over a ruled line.
func header(text: String) -> void:
	label(self, text, &"FormHeader")
	var line := Control.new()
	line.custom_minimum_size.y = 6.0
	line.draw.connect(func() -> void:
		line.draw_line(Vector2(0.0, 3.0), Vector2(line.size.x, 3.0), s.ink, 2.0, true))
	add_child(line)


func label(parent: Control, text: String, look: StringName) -> Label:
	var made := Label.new()
	made.text = text
	made.theme_type_variation = look
	parent.add_child(made)
	return made


func space(height: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	add_child(gap)


func back_button(action: Callable) -> void:
	var button := Button.new()
	button.text = s.back
	button.theme_type_variation = &"TapeButton"
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.pressed.connect(action)
	add_child(button)
