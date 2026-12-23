class_name OfficeSign
extends Control
## The card in the window of the office that gives up: it says when it is open, and is turned
## over once (Farewell). The brother of the sign that hangs while the city stands still.

const F: FarewellSettings = preload("res://data/farewell.tres")
const S: UiSettings = preload("res://data/ui.tres")

var _lines := F.sign_open
var _font_size := F.sign_open_font

@onready var _font: Font = get_theme_font(&"font", &"Heading")


func _init() -> void:
	size = F.sign_size
	pivot_offset = size / 2.0
	rotation_degrees = F.sign_tilt
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Round its upright middle, to the other side.
func turn_over() -> void:
	var tween := create_tween()
	tween.tween_property(self, ^"scale:x", 0.0, F.turn_takes / 2.0).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		_lines = F.sign_closed
		_font_size = F.sign_closed_font
		queue_redraw())
	tween.tween_property(self, ^"scale:x", 1.0, F.turn_takes / 2.0).set_ease(Tween.EASE_OUT)


## The two corners its strings are tied to, in the parent's space.
func corner(side: float) -> Vector2:
	return get_transform() * Vector2(size.x * (0.5 + side * 0.4), F.sign_edge)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	for k in 4:
		draw_rect(Rect2(Vector2(3.0, 4.0 + 4.0 * k), size), Color(S.paper_shadow, 0.12))
	draw_rect(r, S.ink)
	draw_rect(r.grow(-F.sign_edge), S.note_paper)
	var tall := _font_size * 1.1
	var y := (size.y - tall * _lines.size()) / 2.0 + _font_size * 0.92
	for line in _lines:
		draw_string(_font, Vector2(0.0, y), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, _font_size, S.ink)
		y += tall
