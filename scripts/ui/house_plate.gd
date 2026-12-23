class_name HousePlate
extends Control
## The number of a house of yours as it is on its roof, on a small gold plate: on City Hall's
## cards.

const D: DistrictSettings = preload("res://data/districts.tres")
const S: UiSettings = preload("res://data/ui.tres")

var number := 0:
	set(v):
		number = v
		visible = v > 0
		queue_redraw()


func _init(p_number := 0) -> void:
	number = p_number
	custom_minimum_size = S.plate_size
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), D.roof_color)
	draw_rect(Rect2(Vector2.ZERO, size), D.number_edge_color, false, 2.0)
	var font := get_theme_font(&"font", &"Heading")
	var wide := font.get_string_size(str(number), HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.plate_font).x
	draw_string(font, Vector2((size.x - wide) / 2.0, size.y / 2.0 + S.plate_font * 0.36), str(number),
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.plate_font, S.ink)
