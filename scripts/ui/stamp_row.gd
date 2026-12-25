class_name StampRow
extends Control
## The six places for stamps on the certificate (Stamps): a dashed ring with its words each, and `play`
## thumps those of this city into theirs, left to right, a double blue ring each. Under the hand a place says
## what it is for, and in which city the player got it before, on a scrap below the glove.

const F: FarewellSettings = preload("res://data/farewell.tres")
const S: UiSettings = preload("res://data/ui.tres")
const Sfx := preload("res://scripts/sfx.gd")

var _fresh: Array[Stamps.Stamp] = []
var _down: Array[float] = []   # how far each has come down, 0..1
var _hot := -1
var _note := Label.new()

@onready var _face: Font = get_theme_font(&"font", &"FormHeader")


func _init(fresh: Array[Stamps.Stamp]) -> void:
	_fresh = fresh
	var count := Stamps.Stamp.size()
	size = Vector2(count * (F.stamp_size + F.stamp_gap) - F.stamp_gap, F.stamp_size)
	_down.resize(count)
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
	if k >= _down.size():
		k = -1
	if k == _hot:
		return
	_hot = k
	_note.visible = k >= 0
	if k >= 0:
		_note.text = F.stamp_note(k)
		var city := "" if _fresh.has(k) else Stamps.earned_in(k as Stamps.Stamp)
		if city != "":
			_note.text += "\n" + F.stamp_from % city
		_note.reset_size()
		_note.position = Vector2(clampf(_middle(k).x - _note.size.x / 2.0, 0.0, size.x - _note.size.x), size.y + 26.0)


func _middle(k: int) -> Vector2:
	return Vector2(k * (F.stamp_size + F.stamp_gap) + F.stamp_size / 2.0, F.stamp_size / 2.0)


func _draw() -> void:
	for k in _down.size():
		if _down[k] < 1.0:
			_draw_place(k)
		if _down[k] > 0.0:
			_draw_stamp(k, deg_to_rad(F.stamp_tilt(k)), lerpf(1.7, 1.0, _down[k]), _down[k])


## Where one would be.
func _draw_place(k: int) -> void:
	var step := TAU / F.stamp_dashes
	for n in F.stamp_dashes:
		draw_arc(_middle(k), F.stamp_size / 2.0 - 1.5, n * step, (n + 0.6) * step, 6, F.stamp_place, 1.6, true)
	draw_set_transform(_middle(k))
	_write(k, F.stamp_place)
	draw_set_transform(Vector2.ZERO)


func _draw_stamp(k: int, turned: float, large: float, solid: float) -> void:
	draw_set_transform(_middle(k), turned, Vector2.ONE * large)
	var ink := Color(S.blue, solid)
	draw_arc(Vector2.ZERO, F.stamp_size / 2.0 - 1.5, 0.0, TAU, 64, ink, 2.5, true)
	draw_arc(Vector2.ZERO, F.stamp_size / 2.0 - 7.0, 0.0, TAU, 64, ink, 1.5, true)
	_write(k, ink)
	draw_set_transform(Vector2.ZERO)


## The words of the stamp at place `k` round the middle.
func _write(k: int, ink: Color) -> void:
	var lines := F.stamp_word(k).split("\n")
	for n in lines.size():
		var wide := _face.get_string_size(lines[n], HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.stamp_font).x
		draw_string(_face, Vector2(-wide / 2.0, (n - (lines.size() - 1) / 2.0) * F.stamp_line + F.stamp_font * 0.34),
				lines[n], HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.stamp_font, ink)
