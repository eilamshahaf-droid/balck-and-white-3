class_name TwoWays
extends Control
## The two ways to win a block, on the minutes: two white cards with "or" between them,
## each with its own bar. Both may fill; the first full one wins.

const S: UiSettings = preload("res://data/ui.tres")
const PICTURE_SIZE := 30
const TITLE_SIZE := 18
const LINE_SIZE := 16

var _done := PackedFloat32Array([0.0, 0.0])
var _would := PackedFloat32Array([0.0, 0.0])


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = S.ways_height


## How far each way is (the neighbours, the Fixer), and how far it will get by itself.
func refresh(done: PackedFloat32Array, would: PackedFloat32Array) -> void:
	if done != _done or would != _would:
		_done = done
		_would = would
		queue_redraw()


func _draw() -> void:
	var wide := (size.x - S.ways_gap) / 2.0
	for i in 2:
		_draw_card(i, Rect2(i * (wide + S.ways_gap), 2.0, wide, S.ways_height - 8.0))
	var font := get_theme_font(&"font", &"Heading")
	var across := font.get_string_size(S.tag_or, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 22).x
	draw_string(font, Vector2((size.x - across) / 2.0, S.ways_height / 2.0 + 4.0), S.tag_or,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 22, S.ways_or)


func _draw_card(i: int, r: Rect2) -> void:
	Ink.paper(self, r, Color.WHITE, S.ink)
	var head := get_theme_font(&"font", &"Heading")
	var body := get_theme_font(&"font", &"Label")
	_centred(r, 38.0, S.way_picture(i), body, PICTURE_SIZE)
	_centred(r, 66.0, S.way_title(i), head, TITLE_SIZE)
	_centred(r, 86.0, S.way_line(i), body, LINE_SIZE)
	Ink.bar(self, Rect2(r.position + Vector2(10.0, r.size.y - 22.0), Vector2(r.size.x - 20.0, 12.0)),
			_done[i], _would[i], S.freedom if i == 0 else S.ink)


func _centred(r: Rect2, y: float, text: String, font: Font, px: int) -> void:
	var fits := px
	while IconText.width(text, font, fits) > r.size.x - 8.0:
		fits -= 1
	IconText.draw(self, Vector2(r.get_center().x - IconText.width(text, font, fits) / 2.0, r.position.y + y),
			text, font, fits, S.ink)
