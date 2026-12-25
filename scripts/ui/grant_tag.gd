class_name GrantTag
extends Control
## City Hall's grants (Grants) in the row under the strip, one line high. While there are papers enough
## a kraft tag, "Apply for a grant", with what it costs, gives and takes; under the hand it is yellow and the form lies
## under it. Sent off, tape counts the time with a thin bar at its lower edge, and at the end a small envelope opens on
## it for the coins to fall out of. Nothing of it is there while the player is in the planner.

const S: UiSettings = preload("res://data/ui.tres")
const G: GrantSettings = preload("res://data/grants.tres")

var grants: Grants
var economy: Economy
var frame: DeskFrame
var sheet: LastName   # it lies where the form would unroll

var _hot := false
var _swing := 0.0      # seconds it still swings
var _swung := false
var _open_for := 0.0   # seconds the envelope still lies there

@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")
@onready var _form: Font = get_theme_font(&"font", &"FormHeader")


func _ready() -> void:
	top_level = true
	visible = false
	mouse_entered.connect(_warm.bind(true))
	mouse_exited.connect(_warm.bind(false))
	grants.approved.connect(func(_count: int) -> void:
		_open_for = G.envelope_seconds
		Voice.say_as(self, &"city_hall", G.approved_first if grants.districts.settled_count() == 0 else Voice.one_of(G.approved)))


func _process(delta: float) -> void:
	_open_for -= delta
	if visible and _open_for <= 0.0 and _open_for > -delta and grants.left <= 0.0 and not grants.can_apply():
		visible = false   # the envelope is gone, and with it what it lay on
	if visible and _swing > 0.0:
		_swing -= delta
	if visible and (_swing > 0.0 or _open_for > 0.0):
		queue_redraw()


## Hang it at `at`, as it stands now.
func refresh(at: Vector2) -> void:
	var asks := grants.can_apply() and not grants.is_paying() and (_hot or not frame.is_rush(S.rush_grant))
	if asks:   # the drawer is full again: the next one can go at once
		_open_for = 0.0
	visible = economy.in_city and (asks or grants.left > 0.0 or _open_for > 0.0)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if asks else Control.CURSOR_ARROW
	if not visible or not asks:
		_warm(false)
	if not visible:
		return
	if asks and not _swung:
		_swung = true
		_swing = G.swing_seconds
	size = Vector2(_write(false) + S.money_row_pad, S.money_row_high)
	global_position = at + Vector2(0.0, S.money_row_down)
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
	var asks := _open_for <= 0.0 and grants.left <= 0.0
	if asks:
		var top := Vector2(S.money_row_pad, -S.money_row_down)
		var part := clampf(_swing / G.swing_seconds, 0.0, 1.0)
		var turn := deg_to_rad(G.swing) * part * sin(part * TAU * G.swings)
		draw_set_transform(top - top.rotated(turn), turn)
	Ink.hang(self, Vector2(S.money_row_pad if asks else S.money_row_pad * 2.0, 0.0), S.money_row_down)
	if asks:
		Ink.button(self, Rect2(Vector2.ZERO, size), S.yellow if _hot else S.envelope_paper.lightened(0.18), _hot)
		draw_circle(Vector2(S.money_row_pad, size.y / 2.0), 4.0, S.kraft_edge)
	else:
		Ink.paper(self, Rect2(Vector2.ZERO, size), S.tape_color)
	if grants.left > 0.0 and _open_for <= 0.0:
		var bar := Rect2(0.0, size.y - G.bar_high, size.x, G.bar_high)
		draw_rect(bar, S.note_paper.lightened(0.6))
		draw_rect(Rect2(bar.position, bar.size * Vector2(1.0 - grants.left / G.seconds, 1.0)), S.freedom)
	_write(true)
	draw_set_transform(Vector2.ZERO)
	if _hot and not sheet.visible:
		_draw_form(Vector2(0.0, size.y + 10.0))
	if _open_for > 0.0:
		_draw_envelope(G.envelope_seconds - _open_for)


## The line as it stands; where it ends.
func _write(on: bool) -> float:
	var x := S.money_row_pad
	if _open_for > 0.0:
		return _put(on, x + G.envelope_size.x + 10.0, G.came % roundi(G.money), _number)
	if grants.left > 0.0:
		x = _put(on, x, G.sent % roundi(G.money), _number)
		return _put(on, x, PayScrap.clock(grants.left), _number)
	x = _put(on, x + 14.0, G.title, _body) + 12.0
	return _put(on, x, G.words % [roundi(G.paperwork), roundi(G.money), PayScrap.clock(G.seconds)], _number)


func _put(on: bool, x: float, words: String, font: Font) -> float:
	if on:
		IconText.draw(self, Vector2(x, S.money_row_base), words, font, S.money_row_font, S.ink)
	return x + IconText.width(words, font, S.money_row_font)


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
	draw_string(_number, Vector2(14.0, y + 73.0), PayScrap.clock(G.seconds), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, S.ink)
	draw_set_transform(Vector2.ZERO)


## It drops from the edge of the screen onto the tape and its flap turns up; `clock` seconds in.
func _draw_envelope(clock: float) -> void:
	var up := (1.0 - clampf(clock / G.falls, 0.0, 1.0)) * (global_position.y + size.y)
	var box := Rect2(Vector2(S.money_row_pad, (size.y - G.envelope_size.y) / 2.0 - up), G.envelope_size)
	Ink.paper(self, box, S.envelope_paper, S.kraft_edge)
	var tip := box.size.y * 0.6 * lerpf(1.0, -1.0, smoothstep(0.0, 1.0, (clock - G.opens_at) / G.opens))
	var flap := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y),
			Vector2(box.get_center().x, box.position.y + (tip if absf(tip) > 1.0 else 1.0))])
	draw_colored_polygon(flap, S.envelope_paper.lightened(0.18 if tip > 0.0 else 0.0))
	flap.append(flap[0])
	draw_polyline(flap, S.kraft_edge, 1.5, true)
