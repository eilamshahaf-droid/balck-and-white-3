class_name FormRow
extends BaseButton
## One line of a City Hall form: a tick box, its name and a dry hint. The whole line is
## the button. The one the hand is on (or the keyboard) is swiped with a yellow
## highlighter and shows a faint pencil tick; choosing it draws the tick in red pen.
## As a plain row it says `ticked` once the pen is done; as a toggle it stays ticked.

signal ticked

const Sfx := preload("res://scripts/sfx.gd")
const BOX := 30.0
const GAP := 18.0
const PAD := 8.0
## The tick's strokes in a square of 1, drawn a little larger than its box.
const TICK := [Vector2(0.17, 0.58), Vector2(0.38, 0.81), Vector2(0.88, 0.15)]
const TICK_SIZE := 44.0

var _s: TitleSettings
var _hint := Label.new()
var _pencil := 0.0   # how dark the pencil tick is, 0..1
var _pen := 0.0      # how much of the red tick is drawn, 0..1
var _drawing := false


func _init(settings: TitleSettings, id: StringName, big := false, stays := false) -> void:
	_s = settings
	toggle_mode = stays
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var words: Array = _s.rows[id]
	var line := HBoxContainer.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = PAD + BOX + GAP
	line.offset_right = -PAD
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)
	var label := Label.new()
	label.text = words[0]
	label.theme_type_variation = &"FormText" if stays else (&"FormRowBig" if big else &"FormRow")
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(label)
	_hint.text = words[1]
	_hint.theme_type_variation = &"FormHint"
	_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hint.modulate.a = _s.hint_idle
	line.add_child(_hint)
	custom_minimum_size.y = 58.0 if big else 52.0
	mouse_entered.connect(grab_focus)
	focus_entered.connect(_restyle)
	focus_exited.connect(_restyle)
	pressed.connect(_on_pressed)
	set_process(false)
	set_meta(&"sfx", true)   # it scratches like a pencil, no button's click


func _ready() -> void:
	_pen = 1.0 if toggle_mode and button_pressed else 0.0


## Off the paper again: the red tick of a plain row is gone.
func clear() -> void:
	_drawing = false
	_pen = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_pencil = move_toward(_pencil, 1.0 if has_focus() else 0.0, delta / _s.pencil_seconds)
	if _drawing:
		_pen = minf(_pen + delta / _s.tick_seconds, 1.0)
		if _pen >= 1.0:
			_drawing = false
			if not toggle_mode:
				ticked.emit()
	set_process(_drawing or _pencil != (1.0 if has_focus() else 0.0))
	queue_redraw()


func _draw() -> void:
	var box := Rect2(PAD, (size.y - BOX) / 2.0, BOX, BOX)
	if has_focus():
		var left := box.end.x + GAP * 0.5
		draw_colored_polygon(PackedVector2Array([Vector2(left + 7.0, 10.0),
				Vector2(size.x + 5.0, 6.0), Vector2(size.x - 1.0, size.y - 10.0),
				Vector2(left, size.y - 7.0)]), _s.highlighter)
	draw_rect(box, _s.box_color)
	draw_rect(box, _s.ink, false, 2.5, true)
	draw_line(Vector2(0.0, size.y), size, _s.rule_color, 1.0, true)
	var red := _pen > 0.0
	if not red and _pencil > 0.0 and not toggle_mode:   # on a toggle it would read as "on"
		_draw_tick(box, 1.0, Color(_s.pencil, _s.pencil.a * _pencil), 3.5)
	elif red:
		_draw_tick(box, _pen, _s.red_pen, 5.0)


## The first `share` of a tick over `box`.
func _draw_tick(box: Rect2, share: float, color: Color, width: float) -> void:
	var at := box.get_center() - Vector2(TICK_SIZE * 0.5, TICK_SIZE * 0.62)
	var points := PackedVector2Array()
	for p: Vector2 in TICK:
		points.append(at + p * TICK_SIZE)
	var first := points[0].distance_to(points[1])
	var length := share * (first + points[1].distance_to(points[2]))
	if length < first:
		points[1] = points[0].move_toward(points[1], length)
		points.remove_at(2)
	else:
		points[2] = points[1].move_toward(points[2], length - first)
	draw_polyline(points, color, width, true)


func _restyle() -> void:
	_hint.modulate.a = 1.0 if has_focus() else _s.hint_idle
	set_process(true)


func _on_pressed() -> void:
	Sfx.ui(get_tree(), &"choose")
	_pen = 0.0
	_drawing = not toggle_mode or button_pressed
	set_process(true)
