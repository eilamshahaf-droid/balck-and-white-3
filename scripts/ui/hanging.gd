class_name Hanging
extends Control
## Whoever hangs from the hand, as large as the man from the cellar (FavourPapers): from the usual height he
## would be a speck. He hangs by his hat from a paper glove, kicking; let go he shrinks to his own size as he
## flies. Seen from near, where he is as large as that himself, it does nothing.

const S: UiSettings = preload("res://data/ui.tres")
const F: FavourSettings = preload("res://data/favour.tres")
## Where he is in his picture: his feet, and how much of its height he takes up to the top of a helmet.
const FEET := 108.0 / 114.0
const HIGH := 104.0 / 114.0
const LEGS := 14.0 / 114.0   # below the coat
const INK := Color("24201c")

@export var hand: GodHand
@export var camera: Camera3D

var _who: Node3D       # an Inspector or a Citizen
var _share := 0.0      # 0 his own size, 1 the large one
var _seconds := 1.0    # that he takes to shrink
var _sway := 0.0
var _mouse := Vector2.ZERO
var _clock := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.lifted.connect(_on_lifted)
	hand.released.connect(func(_body: Node3D, speed: float) -> void:
		_seconds = S.hang_flies if speed > 0.0 else S.hang_lands)
	set_process(false)


func _process(delta: float) -> void:
	_clock += delta
	var is_held := is_instance_valid(_who) and hand.held == _who
	_share = minf(_share + delta / S.hang_grows, 1.0) if is_held else _share - delta / _seconds
	if not is_instance_valid(_who) or _share <= 0.0:
		_let_be()
		return
	var mouse := get_local_mouse_position()
	var back := clampf((_mouse.x - mouse.x) / maxf(delta, 0.001) * F.sway, -F.sway_most, F.sway_most)
	_sway = lerpf(_sway, back, 1.0 - exp(-8.0 * delta))
	_mouse = mouse
	var drawn := _is_small()
	_show_himself(not drawn)
	hand.visible = not (drawn and is_held)
	queue_redraw()


## Does it draw `body` now, on the hand or on his way down.
func shows(body: Node3D) -> bool:
	return body == _who and body != null and _is_small()


## Where whoever hangs there is on the screen: nothing that is to be read may lie on him.
func rect() -> Rect2:
	var is_drawn := hand.held != null and hand.held == _who and _is_small()
	if not is_drawn and not hand.carried is CellarMan:
		return Rect2()
	return Rect2(get_local_mouse_position() - Vector2(S.hang_high * 0.45, F.glove_high * 0.5),
			Vector2(S.hang_high * 0.9, S.hang_high * (1.0 + LEGS) + F.glove_high * 0.5))


func _draw() -> void:
	if _who == null or not is_instance_valid(_who) or not _is_small():
		return
	var tall := lerpf(_own_height(), S.hang_high, ease(_share, 0.5))
	if hand.held == _who:
		var at := get_local_mouse_position()
		_draw_man(Transform2D(_sway, at), Vector2(0.0, tall), tall)
		FavourPapers.draw_glove(self, at, PI * 0.96, F.glove_high)
		return
	var middle := _middle()
	if camera.is_position_behind(middle):
		return
	var up := camera.unproject_position(middle + _up()) - camera.unproject_position(middle)
	var turn := up.angle() + PI / 2.0 if up.length() > 1.0 else 0.0
	_draw_man(Transform2D(turn, camera.unproject_position(middle)), Vector2(0.0, tall / 2.0), tall)


## He with his feet at `feet` in `place`, `tall` pixels to the top of his hat.
func _draw_man(place: Transform2D, feet: Vector2, tall: float) -> void:
	var picture := _picture()
	var whole := picture.get_size() * tall / (picture.get_height() * HIGH)
	draw_set_transform_matrix(place)
	for side: float in [-1.0, 1.0]:
		var hip := feet + Vector2(side * whole.y * 0.06, -whole.y * 0.03)
		var kick := sin(_clock * S.hang_kicks + side) * 0.5
		draw_line(hip, hip + Vector2(sin(kick), cos(kick)) * whole.y * (LEGS + 0.03), INK, whole.y * 0.075, true)
	draw_texture_rect(picture, Rect2(feet - Vector2(whole.x / 2.0, whole.y * FEET), whole), false)
	draw_set_transform(Vector2.ZERO)


func _on_lifted(body: Node3D) -> void:
	if not (body is Inspector or body is Citizen):
		return
	_let_be()
	_who = body
	_sway = 0.0
	_mouse = get_local_mouse_position()
	_clock = 0.0
	set_process(true)


## He is himself again.
func _let_be() -> void:
	if is_instance_valid(_who):
		_show_himself(true)
	_who = null
	_share = 0.0
	hand.visible = true
	set_process(false)
	queue_redraw()


func _show_himself(on: bool) -> void:
	if _who is Citizen:
		(_who as Citizen).is_on_paper = not on
	else:
		_who.visible = on


func _is_small() -> bool:
	return _own_height() < S.hang_high


## How high he is on the screen by himself.
func _own_height() -> float:
	var middle := _middle()
	return camera.unproject_position(middle + camera.global_basis.y * Inspector.HEIGHT).distance_to(camera.unproject_position(middle))


func _middle() -> Vector3:
	return _who.call(&"aim_point")


func _up() -> Vector3:
	return (_who as Citizen).body_up() if _who is Citizen else _who.global_basis.y


func _picture() -> Texture2D:
	if _who is Clerk:
		return S.hanging_clerk
	if _who is Inspector:
		return S.hanging_of((_who as Inspector).wears())
	var who := (_who as Citizen).resident
	return S.hanging_fixer if who.rank == Resident.Rank.AGENT else S.hanging_rep
