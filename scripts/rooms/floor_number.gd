class_name FloorNumber
extends RefCounted
## The number of a floor in its circle: beside the house in the planner, and on the card of a
## room that must stand on that floor.

const U: UiSettings = preload("res://data/ui.tres")


static func draw(on: CanvasItem, at: Vector2, number: int, radius: float, paper: Color, font: Font) -> void:
	on.draw_circle(at, radius, U.ink, true, -1.0, true)
	on.draw_circle(at, radius - 1.5, paper, true, -1.0, true)
	var px := maxi(roundi(radius * 1.2), 16)
	var words := str(number)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
	on.draw_string(font, at + Vector2(-wide / 2.0, px * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, U.ink)
