class_name FloorNumber
extends RefCounted
## The number of a floor in its circle, beside the house in the planner; and on the card of a room
## that must stand on the ground floor a small house with that floor lit.

const U: UiSettings = preload("res://data/ui.tres")


static func draw(on: CanvasItem, at: Vector2, words: String, radius: float, paper: Color, font: Font, ink := U.ink) -> void:
	on.draw_circle(at, radius, ink, true, -1.0, true)
	on.draw_circle(at, radius - 1.5, paper, true, -1.0, true)
	var px := maxi(roundi(radius * 1.2), 16)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
	on.draw_string(font, at + Vector2(-wide / 2.0, px * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, ink)


## A house `tall` pixels high round `at`, its lowest floor lit.
static func draw_ground(on: CanvasItem, at: Vector2, tall: float, lit: Color) -> void:
	var box := Rect2(at - Vector2(tall * 0.42, tall * 0.22), Vector2(tall * 0.84, tall * 0.72))
	var roof := PackedVector2Array([box.position, Vector2(at.x, at.y - tall * 0.5), Vector2(box.end.x, box.position.y)])
	on.draw_colored_polygon(roof, U.note_paper)
	on.draw_rect(box, U.note_paper)
	on.draw_rect(Rect2(Vector2(box.position.x, box.get_center().y), box.size * Vector2(1.0, 0.5)), lit)
	on.draw_line(Vector2(box.position.x, box.get_center().y), Vector2(box.end.x, box.get_center().y), U.ink, 1.5)
	on.draw_rect(box, U.ink, false, 1.5)
	on.draw_polyline(roof, U.ink, 1.5, true)
