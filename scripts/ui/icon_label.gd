class_name IconLabel
extends Control
## A label whose words may have little pictures between them (IconText), one line under
## another. It takes the look of any label in the theme by its `theme_type_variation`.

const LINE_GAP := 5.0

## Room left free under the first line, for a picture.
var gap_under_first := 0.0:
	set(v):
		if v != gap_under_first:
			gap_under_first = v
			update_minimum_size()
			queue_redraw()

## And under the last one.
var foot_gap := 0.0:
	set(v):
		if v != foot_gap:
			foot_gap = v
			update_minimum_size()
			queue_redraw()

var text := "":
	set(v):
		if v != text:
			text = v
			update_minimum_size()
			queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		update_minimum_size()
		queue_redraw()


func _get_minimum_size() -> Vector2:
	var font := get_theme_font(&"font")
	var tall := get_theme_font_size(&"font_size")
	var wide := 0.0
	var lines := text.split("\n")
	for line in lines:
		wide = maxf(wide, IconText.width(line, font, tall))
	var paper := get_theme_stylebox(&"normal")
	return Vector2(wide, lines.size() * _step(font, tall) - LINE_GAP + gap_under_first + foot_gap) + paper.get_minimum_size()


func _draw() -> void:
	var paper := get_theme_stylebox(&"normal")
	draw_style_box(paper, Rect2(Vector2.ZERO, size))
	var font := get_theme_font(&"font")
	var tall := get_theme_font_size(&"font_size")
	var step := _step(font, tall)
	var lines := text.split("\n")
	var inside := size.y - paper.get_minimum_size().y
	var y := paper.get_margin(SIDE_TOP) + (inside - lines.size() * step + LINE_GAP - gap_under_first - foot_gap) / 2.0 + font.get_ascent(tall)
	for k in lines.size():
		var line := lines[k]
		IconText.draw(self, Vector2(paper.get_margin(SIDE_LEFT), y), line, font, tall, get_theme_color(&"font_color"))
		y += step + (gap_under_first if k == 0 else 0.0)


func _step(font: Font, tall: int) -> float:
	return font.get_height(tall) + LINE_GAP
