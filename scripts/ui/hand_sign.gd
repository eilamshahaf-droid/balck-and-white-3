class_name HandSign
extends RefCounted
## A question the neighbours have written by hand on a piece of paper, held by two scraps of their
## own tape: over the neighbour of a house that asks you in (NeedFlags), and on an empty lawn
## (PlotPapers).

const S: UiSettings = preload("res://data/ui.tres")
const D: DistrictSettings = preload("res://data/districts.tres")


## Draw it over `card`: `words` in lines, `px` high; `n` picks the colours of the tape.
static func draw(on: Control, card: Rect2, paper: Color, words: String, px: int, n: int) -> void:
	Ink.paper(on, card, paper, S.ink)
	var pen := on.get_theme_font(&"font", &"Handwriting")
	var lines := words.split("\n")
	for k in lines.size():
		var wide := pen.get_string_size(lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
		on.draw_string(pen, Vector2(card.get_center().x - wide / 2.0, card.position.y + px * (0.95 + 0.86 * k) + 2.0),
				lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, S.ask_ink)
	for side in 2:
		var at := Vector2(card.position.x + 6.0 if side == 0 else card.end.x - 6.0, card.position.y + 5.0)
		on.draw_colored_polygon(Transform2D(deg_to_rad(-28.0 if side == 0 else 28.0), at)
				* PackedVector2Array([Vector2(-19, -7), Vector2(19, -7), Vector2(19, 7), Vector2(-19, 7)]),
				Color(D.free_color(n + side), 0.92))
