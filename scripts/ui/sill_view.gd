class_name SillView
extends Control
## The front of a house of yours, straight on, and what can hang under its windows: three things at the lower
## edge, one of them in the hand. A press on a window and a sweep hangs it under every window the hand passes; if the
## first one has it already the sweep takes them off instead. Without the money for the next the sweep is over.
## The city goes on. "Done", a right click or Esc goes back to where the camera was.

signal opened

const U: UiSettings = preload("res://data/ui.tres")
const Sfx := preload("res://scripts/sfx.gd")
const STEP := 6.0   # pixels: so close together the way of the hand is looked at

@export var sills: Sills
@export var things: SillThings
@export var hand: GodHand
@export var frame: DeskFrame
@export var menus: BuildingMenus

## The house, or -1.
var house := -1
## What is in the hand.
var kind: SillKind

var _quiet: QuietDesk
var _from := Vector2.ZERO      # where the hand was a moment ago, in a sweep
var _is_sweeping := false
var _takes_off := false
var _passed: Dictionary[Vector2i, bool] = {}   # the windows this sweep has met
var _over := Vector2i(-1, -1)  # the window under the hand
var _back := []                # the camera before: pivot, yaw, pitch, distance
var _wide := 0.0               # and its lens
var _lens: Tween
var _shakes := 0.0             # seconds the price still says no
var _pictures: SillPictures

@onready var _s := sills.settings
@onready var _rig: GodCamera = hand.rig
@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)
	_quiet = QuietDesk.new(get_parent() as Control)
	_pictures = SillPictures.new()
	add_child(_pictures)
	_pictures.taken.connect(queue_redraw)
	menus.sills_requested.connect(open)
	sills.districts.building_changed.connect(func(index: int, _yours: bool) -> void:
		if index == house and not sills.is_open(index):
			put_away())


func is_open() -> bool:
	return house >= 0


func is_sweeping() -> bool:
	return _is_sweeping


func open(building: Node3D) -> void:
	var index := sills.districts.index_of(building)
	if not sills.is_open(index) or is_open():
		return
	house = index
	sills.is_known = true
	kind = kind if kind else _s.kinds[0]
	_over = Vector2i(-1, -1)
	_back = [_rig.target_pivot, _rig.target_yaw, _rig.target_pitch, _rig.target_distance]
	_wide = _wide if _wide else _rig.camera.fov
	_rig.look_through_to(building)
	_face(building)
	opened.emit()
	_quiet.hush([self, frame.strip], _s.hushes)
	visible = true
	set_process(true)
	Sfx.ui(get_tree(), &"open")


func put_away() -> void:
	if not is_open():
		return
	house = -1
	_is_sweeping = false
	visible = false
	set_process(false)
	_quiet.speak(_s.hushes)
	_rig.look_through_to(null)
	_rig.clear_before = 0.0
	hand.floats = GodHand.FLOATS
	_rig.least_pitch = deg_to_rad(_rig.S.pitch_min_deg)
	_turn_lens(_wide)
	_rig.fly_to(_back[0], false, _back[3])
	_rig.turn_to(Vector2(_back[1], _back[2]))
	Sfx.ui(get_tree(), &"close")


func _turn_lens(to: float) -> void:
	if _lens:
		_lens.kill()
	_lens = create_tween()
	_lens.tween_property(_rig.camera, ^"fov", to, _s.turns).set_trans(Tween.TRANS_SINE)


## Straight before the house, as near as all of its front fits, through a long lens, so that it stands upright.
func _face(building: Node3D) -> void:
	var box := BuildingBox.size_of(building)
	var screen := get_viewport_rect().size
	var half := tan(deg_to_rad(_s.lens / 2.0))
	var away := maxf(box.y, box.x * screen.y / screen.x) * _s.room / (2.0 * half) + box.z / 2.0
	var front := -building.global_basis.z
	var middle := building.global_position + Vector3.DOWN * away * half * 2.0 * _s.up
	_rig.least_pitch = deg_to_rad(_s.pitch)
	_rig.clear_before = box.z / 2.0 + _s.clear
	hand.floats = _s.glove
	_turn_lens(_s.lens)
	_rig.fly_to(Vector3(middle.x, maxf(middle.y, 0.0), middle.z), false, away)
	_rig.turn_to(Vector2(atan2(front.x, front.z), deg_to_rad(_s.pitch)))


func _process(delta: float) -> void:
	_shakes = maxf(_shakes - delta, 0.0)
	_over = _window_at(get_local_mouse_position())
	queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed(&"ui_cancel"):
		put_away()
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	accept_event()
	if event is InputEventMouseMotion:
		if _is_sweeping:
			_sweep((event as InputEventMouseMotion).position)
		return
	var click := event as InputEventMouseButton
	if click == null:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT and click.pressed:
		put_away()
	elif click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			_press(click.position)
		else:
			_is_sweeping = false


func _press(at: Vector2) -> void:
	if _done_rect().has_point(at):
		put_away()
		return
	for k in _s.kinds.size():
		if _card_rect(k).has_point(at):
			kind = _s.kinds[k]
			Sfx.ui(get_tree(), &"choose")
			return
	_is_sweeping = true
	_passed.clear()
	_from = at
	things.begin_sweep()
	_pass(_window_at(at))


## Every window between here and where the hand was, however fast it went.
func _sweep(to: Vector2) -> void:
	var steps := maxi(ceili(_from.distance_to(to) / STEP), 1)
	for n in steps:
		if _is_sweeping:
			_pass(_window_at(_from.lerp(to, (n + 1.0) / steps)))
	_from = to


func _pass(window: Vector2i) -> void:
	if window.x < 0 or _passed.has(window):
		return
	if _passed.is_empty():   # the first settles it
		_takes_off = sills.kind_at(house, window) == kind
	_passed[window] = true
	if _takes_off:
		if sills.kind_at(house, window) == kind:
			sills.take_off(house, window)
	elif sills.kind_at(house, window) != kind and not sills.hang(house, window, kind):
		_is_sweeping = false
		_shakes = U.early_shakes
		frame.strip.nod(Hud.Item.MONEY)


## The window with a place under it at `at` on the screen, or (-1, -1).
func _window_at(at: Vector2) -> Vector2i:
	var none := Vector2i(-1, -1)
	if not is_open():
		return none
	var building := sills.districts.buildings[house]
	var box := BuildingBox.size_of(building)
	var into := building.global_transform.affine_inverse()
	var from := into * _rig.camera.project_ray_origin(at)
	var way := into.basis * _rig.camera.project_ray_normal(at)
	if way.z <= 0.0:
		return none
	var hit := from + way * ((-box.z / 2.0 - from.z) / way.z)
	var rows := sills.front(house)
	var up := (hit.y / box.y + 0.5) * rows.size()
	if floori(up) < 1 or floori(up) >= rows.size() or absf(fposmod(up, 1.0) - 0.5) * 2.0 > _s.touch.y:
		return none
	var row := rows[floori(up)]
	var best := 0
	for n in row.size():
		if absf(row[n].at.x - hit.x) < absf(row[best].at.x - hit.x):
			best = n
	var apart: float = box.x / row.size()
	var window := Vector2i(best, floori(up))
	return window if absf(row[best].at.x - hit.x) * 2.0 <= apart * _s.touch.x and sills.has_place(house, window) else none


# --- Drawing ---

func _draw() -> void:
	if not is_open():
		return
	if _over.x >= 0:
		_draw_window(_over)
	for k in _s.kinds.size():
		_draw_card(k)
	var at := _done_rect()
	var face := Ink.button(self, at, U.tape_color, at.has_point(get_local_mouse_position()))
	draw_string(_number, face.position + Vector2(0.0, 31.0), _s.done, HORIZONTAL_ALIGNMENT_CENTER, face.size.x, 20, U.ink)


func _draw_window(window: Vector2i) -> void:
	var box: Vector2 = sills.front(house)[window.y][window.x].size
	var wide := box.x / 2.0
	var tall := box.y / 2.0
	var middle := sills.districts.buildings[house].global_transform * sills.place(house, window) * Transform3D(Basis.IDENTITY, Vector3(0.0, tall, 0.05))
	var line := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(-1.0, -1.0)]:
		line.append(_rig.camera.unproject_position(middle * Vector3(corner.x * wide, corner.y * tall, 0.0)))
	draw_polyline(line, U.ink, 5.0, true)
	draw_polyline(line, U.yellow, 3.0, true)


func _draw_card(k: int) -> void:
	var one := _s.kinds[k]
	var r := _card_rect(k)
	var is_held := one == kind
	var hot := r.has_point(get_local_mouse_position()) and not _is_sweeping
	var face := Ink.button(self, r, U.yellow if is_held else U.tape_color, hot)
	var photo := Rect2(face.position + Vector2(10.0, 10.0), Vector2.ONE * _s.picture)
	var picture := _pictures.picture(one)
	if picture:
		draw_texture_rect(picture, photo, false)
	var x := photo.end.x + 10.0
	var title := one.title.split(" ")
	for n in title.size():
		draw_string(_head, Vector2(x, face.position.y + 28.0 + 20.0 * n), title[n], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, U.ink)
	var shift := EarlyClick.shake(U.early_shakes - _shakes) if is_held and _shakes > 0.0 else 0.0
	var dear := not sills.treasury.can_afford(one.price)
	draw_string(_number, Vector2(x + shift, face.position.y + 78.0), "$%d" % roundi(one.price), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20,
			Color(U.ink, 0.45) if dear else U.ink)
	var share := roundi(sills.share(house, one) * 100.0)
	draw_string(_body, Vector2(photo.position.x, face.end.y - 11.0), one.gives % share, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16,
			U.ink if share else Color(U.ink, 0.55))
	if is_held and sills.count(house, one) > one.most:
		var words := one.gives % share + _s.full
		var wide := _body.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 20.0
		var note := Rect2(Vector2(r.get_center().x - wide / 2.0, r.position.y - 38.0), Vector2(wide, 28.0))
		Ink.paper(self, note, U.tape_color, U.kraft_edge)
		draw_string(_body, note.position + Vector2(10.0, 20.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, U.ink)


func _card_rect(k: int) -> Rect2:
	var many := _s.kinds.size()
	var wide := many * _s.card.x + (many - 1) * _s.card_gap
	return Rect2(Vector2((size.x - wide) / 2.0 + k * (_s.card.x + _s.card_gap), size.y - _s.card_up - _s.card.y), _s.card)


func _done_rect() -> Rect2:
	var last := _card_rect(_s.kinds.size() - 1)
	return Rect2(Vector2(last.end.x + _s.card_gap * 2.0, last.end.y - _s.done_size.y), _s.done_size)
