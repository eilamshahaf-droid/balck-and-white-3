class_name TwoWays
extends Control
## The two ways to win a block, on the minutes: two white cards with a plus between them,
## each with its own bar. Both may fill at once; the first full one wins. Under each way is a small
## picture of what it leaves you with, with as many houses as the block really has: neighbours
## who stay free, with their pennants and crooked strips, or gold roofs and straight tape. A
## click on one goes where it goes on.

signal asked(way: int)

const S: UiSettings = preload("res://data/ui.tres")
const PICTURE_SIZE := 30
const TITLE_SIZE := 18
const LINE_SIZE := 16
const LINE_HIGH := 18.0
const HEIGHTS: Array[float] = [26.0, 20.0, 14.0, 22.0, 17.0, 24.0, 16.0, 21.0]   # of the small houses, left to right
const GROUND := 58.0   # where they stand, under the top of the lower part
const MARGIN := 12.0

var _done := PackedFloat32Array([0.0, 0.0])
var _would := PackedFloat32Array([0.0, 0.0])
var _houses := 0
var _hot := -1   # the card under the hand


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS   # the slip opens under the hand
	custom_minimum_size.y = S.ways_height
	mouse_exited.connect(_point.bind(-1))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_point(0 if _card(0).has_point(event.position) else (1 if _card(1).has_point(event.position) else -1))
	if _hot >= 0 and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		asked.emit(_hot)


func _point(way: int) -> void:
	if way != _hot:
		_hot = way
		queue_redraw()


func _card(way: int) -> Rect2:
	var wide := (size.x - S.ways_gap) / 2.0
	return Rect2(way * (wide + S.ways_gap), 2.0, wide, S.ways_height - 8.0)


## How far each way is (the neighbours, the Fixer), and how far it will get by itself, in a
## block of so many `houses`.
func refresh(done: PackedFloat32Array, would: PackedFloat32Array, houses: int) -> void:
	if done != _done or would != _would or houses != _houses:
		_houses = houses
		_done = done
		_would = would
		queue_redraw()


func _draw() -> void:
	for i in 2:
		_draw_card(i, _card(i))
	var mid := Vector2(size.x / 2.0, S.ways_upper / 2.0)
	var arm := S.ways_plus_size * 0.6
	draw_circle(mid, S.ways_plus_size, Color.WHITE, true, -1.0, true)
	draw_arc(mid, S.ways_plus_size, 0.0, TAU, 32, S.ink, 1.5, true)
	draw_line(mid - Vector2(arm, 0.0), mid + Vector2(arm, 0.0), S.ways_plus, 4.0)
	draw_line(mid - Vector2(0.0, arm), mid + Vector2(0.0, arm), S.ways_plus, 4.0)


func _draw_card(i: int, r: Rect2) -> void:
	r = Ink.button(self, r, S.yellow if i == _hot else Color.WHITE, i == _hot)
	var head := get_theme_font(&"font", &"Heading")
	var body := get_theme_font(&"font", &"Label")
	_centred(r, 38.0, S.way_picture(i), body, PICTURE_SIZE)
	_centred(r, 66.0, S.way_title(i), head, TITLE_SIZE)
	_centred(r, 86.0, S.way_line(i), body, LINE_SIZE)
	Ink.bar(self, Rect2(r.position + Vector2(10.0, S.ways_upper - 18.0), Vector2(r.size.x - 20.0, 12.0)),
			_done[i], _would[i], S.freedom if i == 0 else S.ink)
	var lower := Rect2(r.position + Vector2(0.0, S.ways_upper), r.size - Vector2(0.0, S.ways_upper))
	draw_rect(lower, S.way_paper(i))
	draw_line(lower.position, Vector2(lower.end.x, lower.position.y), S.ink, 1.5)
	draw_rect(r, S.ink, false, 1.5)
	_draw_block(lower, i == 0)
	var lines := S.way_leaves(i, _houses).split("\n")
	for k in lines.size():
		_centred(lower, lower.size.y - 8.0 - (lines.size() - 1 - k) * LINE_HIGH, lines[k], body, LINE_SIZE)


## The small houses in the lower part `r`: `free`, or yours.
func _draw_block(r: Rect2, free: bool) -> void:
	var room := r.size.x - MARGIN * 2.0 - (22.0 if free else 0.0)   # and somebody who waves
	var step := room / _houses
	var foot := r.position + Vector2(MARGIN, GROUND)
	for k in _houses:
		var high := HEIGHTS[k % HEIGHTS.size()] + (0.0 if free else 8.0)
		var house := Rect2(foot + Vector2(k * step + 2.0, -high), Vector2(step - 4.0, high))
		draw_rect(house, S.way_wall(k))
		draw_rect(house, S.ink, false, 1.5)
		if free:
			var top := Vector2(house.get_center().x, house.position.y)
			draw_line(top, top - Vector2(0.0, 16.0), S.ink, 1.2, true)
			draw_colored_polygon(PackedVector2Array([top - Vector2(0.0, 16.0), top + Vector2(minf(step * 0.45, 13.0), -11.5),
					top - Vector2(0.0, 7.0)]), S.free_color(k + 1))
		else:
			var leaf := Rect2(house.position + Vector2(2.0, -4.0), Vector2(house.size.x - 4.0, 6.0))
			draw_rect(leaf, S.taken_gold)
			draw_rect(leaf, S.taken_edge, false, 1.2)
	if not free:
		draw_rect(Rect2(foot + Vector2(-4.0, 1.0), Vector2(room + 8.0, 6.0)), S.taken_gold)
		draw_line(foot + Vector2(-4.0, 7.0), foot + Vector2(room + 4.0, 7.0), S.taken_edge, 1.2)
		return
	var strips := 9
	for k in strips:
		draw_set_transform(foot + Vector2((k + 0.5) * room / strips, 5.0 + (2.0 if k % 2 == 0 else -1.0)),
				deg_to_rad(4.0 if k % 2 == 1 else -4.0))
		draw_rect(Rect2(-room / strips / 2.0, -3.5, room / strips + 1.0, 7.0), S.free_color(k))
	draw_set_transform(Vector2.ZERO)
	var who := foot + Vector2(room + 13.0, 6.0)
	draw_line(who - Vector2(0.0, 18.0), who + Vector2(-9.0, -30.0), S.free_color(2), 4.0, true)
	draw_line(who - Vector2(0.0, 19.0), who - Vector2(0.0, 4.0), S.free_color(2), 11.0, true)
	draw_circle(who - Vector2(0.0, 28.0), 6.0, S.way_skin, true, -1.0, true)
	draw_arc(who - Vector2(0.0, 28.0), 6.0, 0.0, TAU, 20, S.ink, 1.0, true)


func _centred(r: Rect2, y: float, text: String, font: Font, px: int) -> void:
	var fits := px
	while IconText.width(text, font, fits) > r.size.x - 8.0:
		fits -= 1
	IconText.draw(self, Vector2(r.get_center().x - IconText.width(text, font, fits) / 2.0, r.position.y + y),
			text, font, fits, S.ink)
