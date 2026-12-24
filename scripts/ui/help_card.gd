class_name HelpCard
extends Control
## What the hand can do, in four pictures on an index card (H), and under them the few keys
## that matter. Everything else is found by playing; the other keys are in the settings.

const S: UiSettings = preload("res://data/ui.tres")
const PICTURES := 4
const HEAD_SIZE := 22
const LINE_SIZE := 17

var _panel := Vector2.ZERO   # the corner of the picture being drawn


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = S.help_size
	custom_minimum_size = S.help_size


func _draw() -> void:
	draw_rect(Rect2(Vector2(3, 6), size), S.paper_shadow)
	draw_rect(Rect2(Vector2.ZERO, size), S.help_paper)
	for k in range(1, ceili(size.y / S.help_rule)):
		draw_line(Vector2(0.0, k * S.help_rule), Vector2(size.x, k * S.help_rule), S.help_ruled, 1.0)
	_write(Vector2(20.0, 30.0), S.help_title, &"FormHeader", 18, S.ink)
	var wide := (size.x - 40.0 - (PICTURES - 1) * 10.0) / PICTURES
	for k in PICTURES:
		var r := Rect2(20.0 + k * (wide + 10.0), 42.0, wide, 200.0)
		draw_rect(r, Color.WHITE)
		draw_rect(r, S.ink, false, 2.0)
		_panel = r.position
		draw_set_transform(_panel)
		match k:
			0: _draw_throw()
			1: _draw_hold()
			2: _draw_rooms()
			3: _draw_joining()
		draw_set_transform(Vector2.ZERO)
		_centred(r.get_center().x, r.position.y + 150.0, S.help_head(k), &"Heading", HEAD_SIZE)
		var lines := S.help_line(k).split("\n")
		for n in lines.size():
			_centred(r.get_center().x, r.position.y + 170.0 + n * 18.0, lines[n], &"Label", LINE_SIZE)
	var last := S.help_keys.find(S.help_home) + 1   # the keys that move the view come first
	_centred(size.x / 2.0, size.y - 90.0, S.help_eye, &"Label", LINE_SIZE)
	_draw_keys(S.help_keys.slice(0, last), size.y - 62.0)
	_draw_keys(S.help_keys.slice(last), size.y - 28.0)


## Somebody in a suit flying off the fingertip.
func _draw_throw() -> void:
	var way := PackedVector2Array()
	for k in 25:
		var t := k / 24.0
		way.append(Vector2(38.0, 98.0).bezier_interpolate(Vector2(46.0, 50.0), Vector2(80.0, 26.0), Vector2(132.0, 28.0), t))
	for k in range(0, 24, 2):
		draw_line(way[k], way[k + 1], S.red, 3.0, true)
	draw_polyline(PackedVector2Array([Vector2(120.0, 17.0), way[24], Vector2(121.0, 40.0)]), S.red, 3.0, true)
	_draw_man(Vector2(104.0, 58.0), deg_to_rad(62.0))
	_draw_glove(Vector2(58.0, 92.0), -0.9)


## A small figure in a suit and a hat, turned by `turn`, in the panel being drawn.
func _draw_man(at: Vector2, turn: float) -> void:
	var points := func(list: Array[Vector2]) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in list:
			out.append(at + p.rotated(turn))
		return out
	for side: float in [-1.0, 1.0]:
		draw_line(at + Vector2(3.0 * side, 8.0).rotated(turn), at + Vector2(7.0 * side, 24.0).rotated(turn), S.ink, 5.0, true)
		draw_line(at + Vector2(6.0 * side, -8.0).rotated(turn), at + Vector2(14.0 * side, 2.0).rotated(turn), S.help_suit, 5.0, true)
	draw_colored_polygon(points.call([Vector2(-8, -12), Vector2(8, -12), Vector2(7, 11), Vector2(-7, 11)] as Array[Vector2]), S.help_suit)
	draw_line(at + Vector2(0.0, -11.0).rotated(turn), at + Vector2(0.0, 0.0).rotated(turn), S.red, 3.0, true)
	draw_circle(at + Vector2(0.0, -19.0).rotated(turn), 7.5, S.help_skin)
	draw_colored_polygon(points.call([Vector2(-11, -23), Vector2(11, -23), Vector2(6, -25), Vector2(6, -31),
			Vector2(-6, -31), Vector2(-6, -25)] as Array[Vector2]), S.ink)


func _draw_hold() -> void:
	_draw_house(Rect2(16.0, 34.0, 46.0, 72.0), false)
	var words := S.help_tags
	for k in words.size():
		var r := Rect2(82.0, 28.0 + k * 27.0, 76.0, 21.0)
		draw_colored_polygon(PackedVector2Array([Vector2(r.position.x - 10.0, r.get_center().y), r.position,
				Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), S.yellow if k == 1 else S.help_kraft)
		_write(r.position + Vector2(4.0, 16.0), words[k], &"Label", 16, S.ink)
	_draw_glove(Vector2(46.0, 76.0), -0.6)


func _draw_rooms() -> void:
	_draw_house(Rect2(12.0, 34.0, 46.0, 72.0), true)
	_write(Vector2(66.0, 72.0), "→", &"Number", 24, S.ink)
	var r := Rect2(94.0, 36.0, 60.0, 70.0)
	var colors := S.help_rooms
	var cells: Array[Rect2] = [Rect2(0, 0, 0.66, 0.5), Rect2(0, 0.5, 0.33, 0.25), Rect2(0.33, 0.5, 0.33, 0.25),
			Rect2(0, 0.75, 0.66, 0.25), Rect2(0.66, 0, 0.34, 1)]
	for k in cells.size():
		var cell := Rect2(r.position + cells[k].position * r.size, cells[k].size * r.size)
		draw_rect(cell, colors[k])
		draw_rect(cell, S.ink, false, 1.5)
	_draw_glove(Vector2(44.0, 78.0), -0.6)


## The line round the house that joins next.
func _draw_joining() -> void:
	var house := Rect2(50.0, 30.0, 46.0, 72.0)
	_draw_house(house, false)
	var way := PackedVector2Array([house.position, Vector2(house.end.x, house.position.y), house.end, Vector2(house.position.x, house.end.y), house.position])
	draw_polyline(way, S.note_paper, 9.0)
	draw_polyline(way.slice(1, 4), S.freedom, 6.0)   # so far, as in the city
	_write(Vector2(112.0, 48.0), "×2", &"Heading", 24, S.ink)
	_draw_glove(Vector2(104.0, 80.0), -0.6)


func _draw_house(r: Rect2, yours: bool) -> void:
	draw_rect(r, S.help_wall)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 8.0)), S.gold if yours else S.help_wall.darkened(0.25))
	draw_rect(r, S.ink, false, 1.5)
	for y in 3:
		for x in 2:
			var pane := Rect2(r.position + Vector2(9.0 + x * 18.0, 16.0 + y * 18.0), Vector2(10.0, 11.0))
			draw_rect(pane, S.help_paper)
			draw_rect(pane, S.ink, false, 1.0)


## The glove with its fingertip at `tip`.
func _draw_glove(tip: Vector2, turn: float) -> void:
	draw_set_transform(_panel + tip, turn, Vector2.ONE)
	draw_texture_rect(S.glove_texture, Rect2(Vector2(-S.teach_size.x * 0.45, 0.0), S.teach_size), false)
	draw_set_transform(_panel)


## A row of `keys`, each with what it does.
func _draw_keys(keys: Array[String], y: float) -> void:
	var font := get_theme_font(&"font", &"FormHeader")
	var body := get_theme_font(&"font", &"Label")
	var gap := 18.0
	var wide := -gap
	for k in range(0, keys.size(), 2):
		wide += font.get_string_size(keys[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 26.0 \
				+ body.get_string_size(keys[k + 1], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x + gap
	var x := (size.x - wide) / 2.0
	for k in range(0, keys.size(), 2):
		var cap := Rect2(x, y - 14.0, font.get_string_size(keys[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 20.0, 27.0)
		draw_rect(Rect2(cap.position + Vector2(0.0, 2.5), cap.size), S.ink)
		draw_rect(cap, Color.WHITE)
		draw_rect(cap, S.ink, false, 1.5)
		_write(cap.position + Vector2(10.0, 19.0), keys[k], &"FormHeader", 16, S.ink)
		_write(Vector2(cap.end.x + 6.0, y + 6.0), keys[k + 1], &"Label", 18, S.ink)
		x = cap.end.x + 6.0 + body.get_string_size(keys[k + 1], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x + gap


func _centred(x: float, y: float, text: String, look: StringName, px: int) -> void:
	var wide := get_theme_font(&"font", look).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
	_write(Vector2(x - wide / 2.0, y), text, look, px, S.ink)


func _write(at: Vector2, text: String, look: StringName, px: int, ink: Color) -> void:
	draw_string(get_theme_font(&"font", look), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, ink)
