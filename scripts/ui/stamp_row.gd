class_name StampRow
extends Control
## The six stamps on the certificate (Stamps): a dashed circle with the words for one still
## to earn, a double blue ring for one that was: pale and straight from an earlier city, there
## when the paper comes. `play` thumps in this city's, left to right, over the pale ones. Under the hand each says what it is for, on a scrap below the glove.

const F: FarewellSettings = preload("res://data/farewell.tres")
const S: UiSettings = preload("res://data/ui.tres")
const Sfx := preload("res://scripts/sfx.gd")

var _before: Array[Stamps.Stamp] = []
var _fresh: Array[Stamps.Stamp] = []
var _down: Array[float] = []   # how far each has come down, 0..1
var _hot := -1
var _note := Label.new()

@onready var _face: Font = get_theme_font(&"font", &"FormHeader")


func _init(before: Array[Stamps.Stamp], fresh: Array[Stamps.Stamp]) -> void:
	_before = before
	_fresh = fresh
	size = Vector2(Stamps.Stamp.size() * (F.stamp_size + F.stamp_gap) - F.stamp_gap, F.stamp_size)
	_down.resize(Stamps.Stamp.size())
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
			_down[stamp] = down
			queue_redraw(), 0.0, 1.0, F.stamp_falls).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(func() -> void: Sfx.ui(get_tree(), &"stamp_earned"))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var at := (event as InputEventMouseMotion).position
		_point(floori(at.x / (F.stamp_size + F.stamp_gap)))


func _point(k: int) -> void:
	if k == _hot:
		return
	_hot = k
	_note.visible = k >= 0
	if k >= 0:
		_note.text = F.stamp_before_note if _is_old(k) else F.stamp_note(k)
		_note.reset_size()
		_note.position = Vector2(clampf(_middle(k).x - _note.size.x / 2.0, 0.0, size.x - _note.size.x), size.y + 26.0)


## Is stamp `k` only there from an earlier city.
func _is_old(k: int) -> bool:
	return _before.has(k) and not _fresh.has(k)


func _middle(k: int) -> Vector2:
	return Vector2(k * (F.stamp_size + F.stamp_gap) + F.stamp_size / 2.0, F.stamp_size / 2.0)


func _draw() -> void:
	for k in _down.size():
		if _before.has(k):
			_draw_stamp(k, 0.0, 1.0, F.stamp_pale)
			if _is_old(k):
				_draw_before(k)
		elif _down[k] < 1.0:
			_draw_blank(k)
		if _down[k] > 0.0:
			_draw_stamp(k, deg_to_rad(F.stamp_tilt(k)), lerpf(1.7, 1.0, _down[k]), _down[k])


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
	draw_set_transform(_middle(k), -0.3)
	draw_string_outline(pen, Vector2(-wide / 2.0, F.stamp_before_font * 0.3), F.stamp_before, HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.stamp_before_font, 10, F.paper)
	draw_string(pen, Vector2(-wide / 2.0, F.stamp_before_font * 0.3), F.stamp_before, HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.stamp_before_font, S.blue)
	draw_set_transform(Vector2.ZERO)


func _draw_blank(k: int) -> void:
	draw_set_transform(_middle(k))
	var dashes := 32
	for n in dashes:
		draw_arc(Vector2.ZERO, F.stamp_size / 2.0 - 1.0, TAU * n / dashes, TAU * (n + 0.6) / dashes, 4, F.stamp_blank, 1.6, true)
	_write(k, F.stamp_blank)
	draw_set_transform(Vector2.ZERO)


## The words of stamp `k` round the middle.
func _write(k: int, ink: Color) -> void:
	var lines := F.stamp_word(k).split("\n")
	for n in lines.size():
		var wide := _face.get_string_size(lines[n], HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.stamp_font).x
		draw_string(_face, Vector2(-wide / 2.0, (n - (lines.size() - 1) / 2.0) * F.stamp_line + F.stamp_font * 0.34),
				lines[n], HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.stamp_font, ink)
