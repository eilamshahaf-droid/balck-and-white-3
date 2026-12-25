class_name PayButton
extends RefCounted
## The yellow button behind which a hundred papers do one thing at once: sign for a neighbour
## (Petition) or bury a file (BuryButton); and the one for another floor (NextFloor). Grey and flat while it can't be had. Drawn by
## whoever has one, so that both look the same.

const S: UiSettings = preload("res://data/ui.tres")
const TEXT_SIZE := 18


## The same in two lines: `text` with its `price`, and `under` them what it is good for.
static func draw_two(on: Control, r: Rect2, text: String, price: String, under: String, hot: bool) -> void:
	r = Ink.button(on, r, S.yellow.lightened(0.35) if hot else S.yellow, hot)
	var font := on.get_theme_font(&"font", &"Label")
	var y := r.get_center().y
	IconText.draw(on, Vector2(r.position.x + 14.0, y - 5.0), text, font, TEXT_SIZE, S.ink)
	IconText.draw_back(on, Vector2(r.end.x - 14.0, y - 5.0), price, font, TEXT_SIZE, S.ink)
	IconText.draw(on, Vector2(r.position.x + 14.0, y + 18.0), under, font, TEXT_SIZE - 2, S.ink)


## Draw it over `r` with `text` (IconText) in its middle, on `paper` when nothing urges it.
static func draw(on: Control, r: Rect2, text: String, ready: bool, hot: bool, paper := S.yellow) -> void:
	if ready:
		r = Ink.button(on, r, paper.lightened(0.35) if hot else paper, hot)
	else:
		Ink.paper(on, r, S.button_off, S.muted)
	var font := on.get_theme_font(&"font", &"Label")
	var px := TEXT_SIZE
	while IconText.width(text, font, px) > r.size.x - 16.0:
		px -= 1
	var x := r.get_center().x - IconText.width(text, font, px) / 2.0
	IconText.draw(on, Vector2(x, r.get_center().y + px * 0.34), text, font, px, S.ink if ready else S.muted.darkened(0.3))
