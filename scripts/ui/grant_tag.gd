class_name GrantTag
extends Control
## "Apply for a grant" (Grants): a kraft tag hanging under the strip while there are papers enough,
## with what it costs, gives and takes; under the hand it is yellow and City Hall's form lies beside it. Sent
## off, a pink scrap counts the time in the same place, and at the end an envelope drops on it and
## opens by itself. Nothing of it is there while the player is in the planner.

const S: UiSettings = preload("res://data/ui.tres")
const G: GrantSettings = preload("res://data/grants.tres")
const PAD := 18.0
const FORM_GAP := 18.0

var grants: Grants
var economy: Economy

var _hot := false
var _swing := 0.0      # seconds it still swings
var _swung := false
var _open_for := 0.0   # seconds the envelope still lies there
var _said := ""

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")
@onready var _form: Font = get_theme_font(&"font", &"FormHeader")


func _ready() -> void:
	top_level = true
	visible = false
	mouse_entered.connect(_warm.bind(true))
	mouse_exited.connect(_warm.bind(false))
	grants.approved.connect(func(count: int) -> void:
		_said = G.approval(count)
		_open_for = G.envelope_seconds)


func _process(delta: float) -> void:
	_open_for -= delta
	if visible and _swing > 0.0:
		_swing -= delta
	if visible and (_swing > 0.0 or _open_for > 0.0):
		queue_redraw()


## Hang it at `at`, as it stands now.
func refresh(at: Vector2) -> void:
	var asks := grants.can_apply() and _open_for <= 0.0
	visible = economy.in_city and (asks or grants.left > 0.0 or _open_for > 0.0)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if asks else Control.CURSOR_ARROW
	if not visible or not asks:
		_warm(false)
	if not visible:
		return
	if asks and not _swung:
		_swung = true
		_swing = G.swing_seconds
	size = G.envelope_size if _open_for > 0.0 else G.tag_size if asks else G.scrap_size
	global_position = at + Vector2(0.0, G.string)
	queue_redraw()


## Has it swung (a city that was filed after that).
func was_seen() -> bool:
	return _swung


func set_seen(on: bool) -> void:
	_swung = on


func _warm(on: bool) -> void:
	on = on and grants.can_apply() and _open_for <= 0.0
	if on == _hot:
		return
	_hot = on
	Pointer.ask(self, on)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if _hot and grants.apply():
		_warm(false)


func _draw() -> void:
	if _open_for > 0.0:
		_draw_envelope(G.envelope_seconds - _open_for)
	elif grants.left > 0.0:
		_draw_scrap()
	else:
		_draw_tag()


func _draw_tag() -> void:
	var top := Vector2(size.x / 2.0, -G.string)
	var part := clampf(_swing / G.swing_seconds, 0.0, 1.0)
	var turn := deg_to_rad(G.swing) * part * sin(part * TAU * G.swings)
	draw_set_transform(top - top.rotated(turn), turn)
	draw_line(top, Vector2(size.x / 2.0, 0.0), S.string_color, 2.0, true)
	var shape := PackedVector2Array([Vector2(0.0, G.peak), Vector2(size.x / 2.0, 0.0), Vector2(size.x, G.peak), size,
			Vector2(0.0, size.y)])
	draw_colored_polygon(Transform2D(0.0, Vector2(2.0, 4.0)) * shape, S.paper_shadow)
	draw_colored_polygon(shape, S.yellow if _hot else S.envelope_paper.lightened(0.18))
	shape.append(shape[0])
	draw_polyline(shape, S.ink if _hot else S.kraft_edge, 2.0 if _hot else 1.5, true)
	draw_circle(Vector2(size.x / 2.0, 9.0), 4.0, S.kraft_edge)
	draw_string(_head, Vector2(PAD, G.peak + 32.0), G.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, G.title_font, S.ink)
	var x := IconText.draw(self, Vector2(PAD, G.peak + 60.0), G.words % [roundi(G.paperwork), roundi(G.money)], _number,
			G.words_font, S.ink)
	draw_string(_body, Vector2(x, G.peak + 60.0), G.takes % _clock(G.seconds), HORIZONTAL_ALIGNMENT_LEFT, -1.0, G.words_font, S.ink)
	draw_set_transform(Vector2.ZERO)
	if _hot:
		_draw_form(Vector2(size.x + FORM_GAP, -6.0))


## City Hall's form, which asks for as much as it says.
func _draw_form(at: Vector2) -> void:
	draw_set_transform(at, deg_to_rad(G.form_tilt))
	Ink.paper(self, Rect2(Vector2.ZERO, G.form_size), S.pink)
	var y := 24.0
	for line in G.form_title:
		draw_string(_form, Vector2(14.0, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)
		y += 19.0
	draw_line(Vector2(14.0, y - 10.0), Vector2(G.form_size.x - 14.0, y - 10.0), S.red, 2.0)
	y += 12.0
	draw_string(_form, Vector2(14.0, y), G.form_purpose[0], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)
	draw_string(_body, Vector2(14.0, y + 21.0), G.form_purpose[1], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, S.ink)
	draw_string(_form, Vector2(14.0, y + 50.0), G.form_takes, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)
	draw_string(_number, Vector2(14.0, y + 73.0), _clock(G.seconds), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, S.ink)
	draw_set_transform(Vector2.ZERO)


func _draw_scrap() -> void:
	draw_line(Vector2(size.x / 2.0, -G.string), Vector2(size.x / 2.0, 0.0), S.string_color, 2.0, true)
	Ink.paper(self, Rect2(Vector2.ZERO, size), S.pink)
	var x := IconText.draw(self, Vector2(14.0, 28.0), G.scrap_words, _body, 18, S.ink)
	draw_string(_number, Vector2(x + 2.0, 28.0), "$%d" % roundi(G.money), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, S.ink)
	var time := _clock(grants.left)
	draw_string(_number, Vector2(size.x - 14.0 - _number.get_string_size(time, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x, 28.0),
			time, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, S.ink)
	Ink.bar(self, Rect2(14.0, 40.0, size.x - 28.0, 18.0), 1.0 - grants.left / G.seconds, 0.0, S.freedom)


## It drops from the edge of the screen, lies there, and its letter slides out; `clock` seconds in.
func _draw_envelope(clock: float) -> void:
	var up := (1.0 - clampf(clock / G.falls, 0.0, 1.0)) * (global_position.y + size.y)
	var out := smoothstep(0.0, 1.0, (clock - G.opens_at) / G.opens)
	var clear := Color(1.0, 1.0, 1.0, clampf(_open_for / S.float_fade, 0.0, 1.0))
	draw_set_transform(Vector2(0.0, -up))
	var letter := Rect2(24.0, lerpf(52.0, 0.0, out), size.x - 48.0, 122.0)
	var box := Rect2(0.0, 30.0, size.x, size.y - 30.0)
	var paper := S.envelope_paper
	draw_rect(Rect2(box.position + Vector2(2.0, 4.0), box.size), S.paper_shadow * clear)
	draw_rect(box, paper * clear)
	if out > 0.0:
		draw_rect(Rect2(letter.position + Vector2(2.0, 3.0), letter.size), S.paper_shadow * clear)
		draw_rect(letter, S.note_paper.lightened(0.6) * clear)
		draw_string(_form, letter.position + Vector2(18.0, 28.0), G.from_whom, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.red * clear)
		var lines := _said.split("\n")
		for k in lines.size():
			draw_string(_body, letter.position + Vector2(18.0, 54.0 + 26.0 * k), lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, S.ink * clear)
	var tip := Vector2(size.x / 2.0, box.position.y + box.size.y * 0.78)
	var front := PackedVector2Array([Vector2(0.0, box.position.y + box.size.y * 0.4), tip,
			Vector2(size.x, box.position.y + box.size.y * 0.4), box.end, Vector2(0.0, box.end.y)])
	draw_colored_polygon(front, paper.lightened(0.18) * clear)
	draw_polyline(front.slice(0, 3), S.kraft_edge * clear, 2.0, true)
	if out <= 0.0:   # shut
		var flap := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), tip])
		draw_colored_polygon(flap, paper * clear)
		draw_polyline(flap, S.kraft_edge * clear, 2.0, true)
	draw_polyline(PackedVector2Array([box.position, Vector2(0.0, box.end.y), box.end, Vector2(box.end.x, box.position.y)]),
			S.kraft_edge * clear, 1.5, true)
	draw_set_transform(Vector2.ZERO)


static func _clock(seconds: float) -> String:
	var whole := ceili(seconds)
	return "%d:%02d" % [floori(whole / 60.0), whole % 60]
