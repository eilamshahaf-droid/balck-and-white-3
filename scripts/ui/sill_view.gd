class_name SillView
extends Control
## The front of a house of yours, straight on, and what can hang under its windows: three cards at the lower
## edge, one of them in the hand. Two nails under a window say that something can (SillThings). A press there and a
## sweep hangs it under every window the hand passes; if the first one has it already, which tips under the hand, the
## sweep takes them off instead. Without the money for the next the sweep is over. The city goes on, the rest of the
## desk and the banner on the front are out of the way. "Back", a right click or Esc goes back to where the camera was.

signal opened

const U: UiSettings = preload("res://data/ui.tres")
const Sfx := preload("res://scripts/sfx.gd")
const STEP := 6.0   # pixels: so close together the way of the hand is looked at

@export var sills: Sills
@export var things: SillThings
@export var hand: GodHand
@export var frame: DeskFrame
@export var menus: BuildingMenus
@export var state_props: StateProps
@export var pencil: Pencil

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
var _full_for := 0.0           # and the card that the rest is for love
var _rolled := 0.0             # how far the banner is up
var _roll: Tween
var _pictures: SillPictures

@onready var _s := sills.settings
@onready var _rig: GodCamera = hand.rig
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
	pencil.is_held = true   # the money is for what hangs here
	_over = Vector2i(-1, -1)
	_back = [_rig.target_pivot, _rig.target_yaw, _rig.target_pitch, _rig.target_distance]
	_wide = _wide if _wide else _rig.camera.fov
	_rig.glass.look_through_to(building)
	_face(building)
	opened.emit()
	_quiet.hush([self, frame.strip, frame.forms.dial], _s.hushes, frame.strip.idle_scraps())
	_roll_banner(building, 1.0)
	things.show_nails(index)
	things.glint()
	visible = true
	set_process(true)
	Sfx.ui(get_tree(), &"open")


func put_away() -> void:
	if not is_open():
		return
	_roll_banner(sills.districts.buildings[house], 0.0)
	things.show_nails(-1)
	house = -1
	pencil.is_held = false
	_is_sweeping = false
	visible = false
	set_process(false)
	_quiet.speak(_s.hushes)
	_rig.glass.look_through_to(null)
	_rig.clear_before = 0.0
	hand.visible = true
	_rig.least_pitch = deg_to_rad(_rig.S.pitch_min_deg)
	_turn_lens(_wide)
	_rig.fly_to(_back[0], false, _back[3])
	_rig.turn_to(Vector2(_back[1], _back[2]))
	Sfx.ui(get_tree(), &"close")


func _roll_banner(building: Node3D, to: float) -> void:
	if _roll:
		_roll.kill()
	_roll = create_tween()
	_roll.tween_method(func(share: float) -> void:
		_rolled = share
		state_props.roll_up(building, share), _rolled, to, _s.rolls).set_trans(Tween.TRANS_SINE)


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
	hand.visible = false   # it would lie flat on the wall: a pointing one is drawn
	_turn_lens(_s.lens)
	_rig.fly_to(Vector3(middle.x, maxf(middle.y, 0.0), middle.z), false, away)
	_rig.turn_to(Vector2(atan2(front.x, front.z), deg_to_rad(_s.pitch)))


func _process(delta: float) -> void:
	_shakes = maxf(_shakes - delta, 0.0)
	_full_for -= delta
	_over = _window_at(get_local_mouse_position())
	things.tip_at(_over if _would_take_off() else Vector2i(-1, -1))
	queue_redraw()


## Is the hand where what it holds hangs already.
func _would_take_off() -> bool:
	return _over.x >= 0 and not _is_sweeping and sills.kind_at(house, _over) == kind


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
	if _back_rect().has_point(at):
		put_away()
		return
	for k in _s.kinds.size():
		if _card_rect(k).has_point(at):
			kind = _s.kinds[k]
			_full_for = 0.0   # that was about the other one
			things.glint()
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
	elif sills.kind_at(house, window) == kind:
		return
	elif sills.hang(house, window, kind):
		if sills.count(house, kind) > kind.most and not sills.knows_most:
			sills.knows_most = true
			_full_for = _s.full_seconds
	else:
		_is_sweeping = false
		_shakes = U.early_shakes
		frame.strip.nod(Hud.Item.MONEY)


## The window with a place under it nearest to `at` on the screen, or (-1, -1) beside the house.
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
	if absf(hit.x) > box.x / 2.0 + _s.beside or absf(hit.y) > box.y / 2.0 + _s.beside:
		return none
	var rows := sills.front(house)
	var best := none
	var nearest := INF
	for y in rows.size():
		for x in rows[y].size():
			var apart := Vector2(hit.x, hit.y).distance_squared_to(Vector2(rows[y][x].at.x, rows[y][x].at.y + rows[y][x].size.y * 0.5))
			if apart < nearest and sills.has_place(house, Vector2i(x, y)):
				nearest = apart
				best = Vector2i(x, y)
	return best


# --- Drawing ---

func _draw() -> void:
	if not is_open():
		return
	var mouse := get_local_mouse_position()
	if _over.x >= 0 and not _is_sweeping:
		_draw_window(_over)
	for k in _s.kinds.size():
		_draw_card(k)
	var at := _back_rect()
	var face := Ink.button(self, at, U.tape_color, at.has_point(mouse))
	draw_string(_body, face.position + Vector2(0.0, 29.0), _s.back, HORIZONTAL_ALIGNMENT_CENTER, face.size.x, 20, U.ink)
	FavourPapers.draw_glove(self, mouse, deg_to_rad(_s.glove_turned), _s.glove_high)
	var picture := _pictures.picture(kind)
	if picture and not _is_sweeping and not _would_take_off():   # there it is the one on the wall that counts
		draw_texture_rect(picture, Rect2(mouse + _s.in_hand_at - Vector2.ONE * _s.in_hand / 2.0, Vector2.ONE * _s.in_hand), false)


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


## The thing, its price, a square for each that counts, and under them what all of those bring.
func _draw_card(k: int) -> void:
	var one := _s.kinds[k]
	var r := _card_rect(k)
	var is_held := one == kind
	var is_dear := not sills.treasury.can_afford(one.price)
	var face := Ink.button(self, r, U.button_off if is_dear else U.yellow if is_held else U.tape_color,
			r.has_point(get_local_mouse_position()) and not _is_sweeping)
	var picture := _pictures.picture(one)
	if picture:
		draw_texture_rect(picture, Rect2(face.position + Vector2(8.0, 6.0), Vector2.ONE * _s.picture), false,
				Color(1.0, 1.0, 1.0, 0.6) if is_dear else Color.WHITE)
	var right := face.end.x - 12.0
	var shift := EarlyClick.shake(U.early_shakes - _shakes) if is_held and _shakes > 0.0 else 0.0
	IconText.draw_back(self, Vector2(right + shift, face.position.y + 28.0), "$%d" % roundi(one.price), _number, 20, U.ink)
	var count := sills.count(house, one)
	var x := right + _s.square_step - _s.square - _s.square_step * one.most
	for n in one.most:
		draw_rect(Rect2(Vector2(x + _s.square_step * n, face.position.y + _s.squares_at), Vector2.ONE * _s.square), U.ink, n < count,
				-1.0 if n < count else 1.5)
	var foot := face.end.y - 14.0
	var is_over := is_held and _full_for > 0.0
	draw_string(_body, Vector2(face.position.x, foot), _s.full if is_over else one.gives % roundi(one.adds * one.most * 100.0),
			HORIZONTAL_ALIGNMENT_RIGHT, right - face.position.x, 16, U.ink)
	if not is_over:
		draw_string(_body, Vector2(face.position.x, foot - 20.0), _s.all_of % one.most, HORIZONTAL_ALIGNMENT_RIGHT, right - face.position.x, 16, U.ink)
	if count >= one.most and not is_over:
		_draw_heart(Vector2(face.position.x + 12.0 + _s.heart, foot - _s.heart * 0.6))


func _draw_heart(at: Vector2) -> void:
	var line := PackedVector2Array()
	for k in 25:
		var a := TAU * k / 24.0
		line.append(at + Vector2(16.0 * sin(a) ** 3, -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * _s.heart / 16.0)
	draw_colored_polygon(line.slice(0, 24), U.yellow.lightened(0.2))
	draw_polyline(line, U.ink, 2.0, true)


func _card_rect(k: int) -> Rect2:
	var many := _s.kinds.size()
	var wide := many * _s.card.x + (many - 1) * _s.card_gap
	return Rect2(Vector2((size.x - wide) / 2.0 + k * (_s.card.x + _s.card_gap), size.y - _s.card_up - _s.card.y), _s.card)


func _back_rect() -> Rect2:
	return Rect2(size - _s.back_size - Vector2.ONE * _s.card_up, _s.back_size)
