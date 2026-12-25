class_name StampRow
extends Control
## The stamps on the certificate (Stamps), only those the player has: a double blue ring, pale and straight
## from an earlier city, there when the paper comes. `play` thumps in this city's, left to right, over
## the pale ones. Under them a line says how many there are to find still. Under the hand each says what
## it is for, on a scrap below the glove.

const F: FarewellSettings = preload("res://data/farewell.tres")
const S: UiSettings = preload("res://data/ui.tres")
const Sfx := preload("res://scripts/sfx.gd")

var _before: Array[Stamps.Stamp] = []
var _fresh: Array[Stamps.Stamp] = []
var _all: Array[Stamps.Stamp] = []   # on the sheet, left to right
var _down: Array[float] = []   # how far each has come down, 0..1
var _hot := -1
var _note := Label.new()

@onready var _face: Font = get_theme_font(&"font", &"FormHeader")


func _init(before: Array[Stamps.Stamp], fresh: Array[Stamps.Stamp]) -> void:
	_before = before
	_fresh = fresh
	for stamp: Stamps.Stamp in Stamps.Stamp.values():
		if before.has(stamp) or fresh.has(stamp):
			_all.append(stamp)
	size = Vector2(maxi(_all.size(), 1) * (F.stamp_size + F.stamp_gap) - F.stamp_gap, F.stamp_size)
	_down.resize(_all.size())
	_note.theme_type_variation = &"WhiteNote"
	_note.visible = false
	_note.z_index = 1   # over the seal
	add_child(_note)
	mouse_exited.connect(_point.bind(-1))


func play() -> void:
	if _fresh.is_empty():
		return
	var tween := create_tween()
	for stamp in _fresh:
		tween.tween_interval(F.stamp_every - F.stamp_falls)
		tween.tween_method(func(down: float) -> void:
			_down[_all.find(stamp)] = down
			queue_redraw(), 0.0, 1.0, F.stamp_falls).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(func() -> void: Sfx.ui(get_tree(), &"stamp_earned"))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var at := (event as InputEventMouseMotion).position
		_point(floori(at.x / (F.stamp_size + F.stamp_gap)))


func _point(k: int) -> void:
	if k >= _all.size():
		k = -1
	if k == _hot:
		return
	_hot = k
	_note.visible = k >= 0
	if k >= 0:
		_note.text = F.stamp_before_note if _is_old(k) else F.stamp_note(_all[k])
		_note.reset_size()
		_note.position = Vector2(clampf(_middle(k).x - _note.size.x / 2.0, 0.0, size.x - _note.size.x), size.y + 26.0)


## Is stamp `k` only there from an earlier city.
func _is_old(k: int) -> bool:
	return _before.has(_all[k]) and not _fresh.has(_all[k])


func _middle(k: int) -> Vector2:
	return Vector2(k * (F.stamp_size + F.stamp_gap) + F.stamp_size / 2.0, F.stamp_size / 2.0)


func _draw() -> void:
	_write_line()
	for k in _all.size():
		if _before.has(_all[k]):
			_draw_stamp(k, 0.0, 1.0, F.stamp_pale)
			if _is_old(k):
				_draw_before(k)
		if _down[k] > 0.0:
			_draw_stamp(k, deg_to_rad(F.stamp_tilt(_all[k])), lerpf(1.7, 1.0, _down[k]), _down[k])


func _draw_stamp(k: int, turned: float, large: float, solid: float) -> void:
	draw_set_transform(_middle(k), turned, Vector2.ONE * large)
	var ink := Color(S.blue, solid)
	draw_arc(Vector2.ZERO, F.stamp_size / 2.0 - 1.5, 0.0, TAU, 64, ink, 2.5, true)
	draw_arc(Vector2.ZERO, F.stamp_size / 2.0 - 7.0, 0.0, TAU, 64, ink, 1.5, true)
	_write(k, ink)
	draw_set_transform(Vector2.ZERO)


## "before", across it.
func _draw_before(k: int) -> void:
	var pen := get_theme_font(&"font", &"Handwriting")
	var wide := pen.get_string_size(F.stamp_before, HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.stamp_before_font).x
	draw_set_transform(_middle(k) + F.stamp_before_at, F.stamp_before_turn)
	draw_string_outline(pen, Vector2(-wide / 2.0, F.stamp_before_font * 0.3), F.stamp_before, HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.stamp_before_font, 10, F.paper)
	draw_string(pen, Vector2(-wide / 2.0, F.stamp_before_font * 0.3), F.stamp_before, HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.stamp_before_font, S.blue)
	draw_set_transform(Vector2.ZERO)


## How many there are to find still, under them; with none at all in their place.
func _write_line() -> void:
	var left := Stamps.Stamp.size() - _all.size()
	var words := F.stamps_none if _all.is_empty() else F.stamps_all if left == 0 else F.stamps_to_find % S.number_word(left).capitalize()
	var pen := get_theme_font(&"font", &"Label")
	var wide := pen.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.stamps_line_font).x
	draw_string(pen, Vector2((size.x - wide) / 2.0, size.y / 2.0 if _all.is_empty() else size.y + F.stamps_line_under), words,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.stamps_line_font, S.ink)


## The words of the stamp at place `k` round the middle.
func _write(k: int, ink: Color) -> void:
	var lines := F.stamp_word(_all[k]).split("\n")
	for n in lines.size():
		var wide := _face.get_string_size(lines[n], HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.stamp_font).x
		draw_string(_face, Vector2(-wide / 2.0, (n - (lines.size() - 1) / 2.0) * F.stamp_line + F.stamp_font * 0.34),
				lines[n], HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.stamp_font, ink)
