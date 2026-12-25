class_name HousePlate
extends Control
## The number of a house of yours as it is on its roof, on a small gold plate: on City Hall's
## cards, and over the house in the room editor.

const D: DistrictSettings = preload("res://data/districts.tres")
const S: UiSettings = preload("res://data/ui.tres")

var letters := S.plate_font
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
	draw_on(self, Rect2(Vector2.ZERO, size), str(number), false, letters)


## The plate over `r` on any Control: gold with a house's number, or with a `name` on kraft; grey when nothing will come of it (`gone`).
static func draw_on(on: Control, r: Rect2, words: String, is_name := false, large := S.plate_font, gone := false) -> void:
	on.draw_rect(r, S.gone_paper if gone else S.help_kraft if is_name else D.roof_color)
	on.draw_rect(r, S.muted if gone else D.number_edge_color, false, 2.0)
	var font := on.get_theme_font(&"font", &"Number")
	var tall := 16 if is_name else large
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall).x
	on.draw_string(font, Vector2(r.get_center().x - wide / 2.0, r.get_center().y + tall * 0.3), words,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall, S.muted if gone else S.ink)
