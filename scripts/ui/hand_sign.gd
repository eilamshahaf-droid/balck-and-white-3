class_name HandSign
extends RefCounted
## A question the neighbours have written by hand on a piece of paper, held by two scraps of their
## own tape: over the neighbour of a house that asks you in (NeedFlags), and on an empty lawn
## (PlotPapers).

const S: UiSettings = preload("res://data/ui.tres")
const LINE := 0.86   # from one line to the next, of the size of the letters
const D: DistrictSettings = preload("res://data/districts.tres")


## Draw it over `card`: `words` in lines, `px` high; `n` picks the colours of the tape.
static func draw(on: Control, card: Rect2, paper: Color, words: String, px: int, n: int) -> void:
	card = Ink.button(on, card, paper)
	var pen := on.get_theme_font(&"font", &"Handwriting")
	var lines := words.split("\n")
	for k in lines.size():
		var wide := pen.get_string_size(lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
		on.draw_string(pen, Vector2(card.get_center().x - wide / 2.0, card.position.y + px * (0.95 + LINE * k) + 2.0),
				lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, S.ask_ink)
	for side in 2:
		var at := Vector2(card.position.x + 6.0 if side == 0 else card.end.x - 6.0, card.position.y + 5.0)
		on.draw_colored_polygon(Transform2D(deg_to_rad(-28.0 if side == 0 else 28.0), at)
				* PackedVector2Array([Vector2(-19, -7), Vector2(19, -7), Vector2(19, 7), Vector2(-19, 7)]),
				Color(D.free_color(n + side), 0.92))


## The card that `words` take, `px` high.
static func size_of(on: Control, words: String, px: int) -> Vector2:
	var pen := on.get_theme_font(&"font", &"Handwriting")
	var lines := words.split("\n")
	var wide := 0.0
	for line in lines:
		wide = maxf(wide, pen.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x)
	return Vector2(wide, px * LINE * lines.size()) + S.ask_card_room


## The room `words` take folded to one line.
static func line_size(on: Control, words: String) -> Vector2:
	return on.get_theme_font(&"font", &"Handwriting").get_string_size(words.replace("\n", " "), HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			S.ask_fold_font) + S.ask_fold_room


## That line over `r`, in the same hand, a little askew.
static func draw_line_on(on: Control, r: Rect2, words: String, hot: bool) -> void:
	on.draw_set_transform(r.get_center(), deg_to_rad(S.picket_tilt * 0.5))
	var card := Rect2(-r.size / 2.0, r.size)
	card = Ink.button(on, card, S.yellow if hot else S.note_paper.lightened(0.6), hot)
	on.draw_string(on.get_theme_font(&"font", &"Handwriting"), Vector2(card.position.x, card.get_center().y + S.ask_fold_font * 0.33), words.replace("\n", " "),
			HORIZONTAL_ALIGNMENT_CENTER, card.size.x, S.ask_fold_font, S.ask_ink)
	on.draw_set_transform(Vector2.ZERO)
