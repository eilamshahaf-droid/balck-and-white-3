class_name PayButton
extends RefCounted
## The yellow button behind which a hundred papers do one thing at once: sign for a neighbour
## (Petition) or bury a file (BuryButton); and the one for another floor (NextFloor). Grey and flat while it can't be had. Drawn by
## whoever has one, so that both look the same.

const S: UiSettings = preload("res://data/ui.tres")
const TEXT_SIZE := 18


## Draw it over `r` with `text` (IconText) in its middle, on `paper` when nothing urges it.
static func draw(on: Control, r: Rect2, text: String, ready: bool, hot: bool, paper := S.yellow) -> void:
	if ready:
		on.draw_rect(Rect2(r.position + Vector2(2.0, 4.0), r.size), S.paper_shadow)
	on.draw_rect(r, (paper.lightened(0.35) if hot else paper) if ready else S.button_off)
	on.draw_rect(r, S.ink if ready else S.muted, false, 2.5)
	var font := on.get_theme_font(&"font", &"Label")
	var px := TEXT_SIZE
	while IconText.width(text, font, px) > r.size.x - 16.0:
		px -= 1
	var x := r.get_center().x - IconText.width(text, font, px) / 2.0
	IconText.draw(on, Vector2(x, r.get_center().y + px * 0.34), text, font, px, S.ink if ready else S.muted.darkened(0.3))
