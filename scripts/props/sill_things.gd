class_name SillThings
extends Node
## Shows what hangs under the windows (Sills). Each hops onto the wall as it is hung, one after another
## however fast the hand went by, with a click that climbs in a sweep (`begin_sweep`), and falls off when it is taken. A house
## has a MultiMesh for each model on it, a child of the building, so that they go where it goes. The red dot of a
## camera shines through the god's night, and SillEyes turns the cameras.

const Sfx := preload("res://scripts/sfx.gd")
const HIDDEN := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
const NAME := ^"SillThings"
const DOT := "dot"   # on a camera

@export var sills: Sills
@export var yawns: Yawns


## One on its way onto the wall, or off it.
class Move:
	var index := 0
	var window := Vector2i.ZERO
	var kind: SillKind
	var clock := 0.0     # below 0 it still waits
	var is_off := false
	var number := 0      # in its sweep
	var is_silent := false


var _dot := StandardMaterial3D.new()
var _moves: Array[Move] = []
var _number := 0
var _free_in := 0.0   # seconds until the next may set off

@onready var _s := sills.settings


func _ready() -> void:
	sills.turned.connect(_on_turned)
	sills.reset.connect(_build)
	sills.city_props.rig.seen_through.connect(func(building: Node3D, on: bool) -> void:
		var things := building.get_node_or_null(NAME) as Node3D
		if things:
			things.visible = not on)
	_dot.albedo_color = _s.dot
	yawns.changed.connect(_light_dots)
	set_process(false)


## The next click is the lowest again.
func begin_sweep() -> void:
	_number = 0


## Drawn after the night, so that it doesn't darken them.
func _light_dots() -> void:
	var on := yawns.state == Yawns.State.NIGHT
	_dot.albedo_color = _s.dot_night if on else _s.dot
	_dot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if on else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_dot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS if on else BaseMaterial3D.TRANSPARENCY_DISABLED
	_dot.render_priority = Material.RENDER_PRIORITY_MAX if on else 0


## The camera under `window` looks along `turned` (SillEyes); not while it hops or falls.
func turn(index: int, window: Vector2i, turned: Basis) -> void:
	if not _moves.any(func(m: Move) -> bool: return m.index == index and m.window == window):
		_put(index, window, sills.kind_at(index, window), Transform3D(turned, _s.eyes_round - turned * _s.eyes_round))


func _on_turned(index: int, window: Vector2i, kind: SillKind) -> void:
	for move in _moves:
		if move.index == index and move.window == window and not move.is_off:
			_finish(move)
	_moves = _moves.filter(func(m: Move) -> bool: return m.is_off or m.index != index or m.window != window)
	for other in sills.settings.kinds:   # what hung there falls off
		if other != kind and _is_shown(index, window, other):
			_start(index, window, other, true)
	if kind:
		_start(index, window, kind, false)


func _start(index: int, window: Vector2i, kind: SillKind, is_off: bool) -> void:
	var move := Move.new()
	move.index = index
	move.window = window
	move.kind = kind
	move.is_off = is_off
	move.clock = -_free_in
	move.number = _number
	move.is_silent = sills.is_by_builders
	_number += 1
	_free_in += _s.gap
	_moves.append(move)
	set_process(true)


func _process(delta: float) -> void:
	_free_in = maxf(_free_in - delta, 0.0)
	for move in _moves:
		var waited := move.clock < 0.0
		move.clock += delta
		if move.clock < 0.0:
			continue
		if not move.is_silent and (waited or move.clock <= delta):
			Sfx.ui(get_tree(), &"sill_off" if move.is_off else _s.click(move.number))
		_put(move.index, move.window, move.kind, _off_at(move) if move.is_off else _on_at(move))
	_moves = _moves.filter(func(m: Move) -> bool: return m.clock < (_s.fall if m.is_off else _s.hop))
	if _moves.is_empty() and _free_in <= 0.0:
		set_process(false)


## On its way in: from before the wall and over the window, growing, with one squash as it lands.
func _on_at(move: Move) -> Transform3D:
	var done := clampf(move.clock / _s.hop, 0.0, 1.0)
	if done >= 1.0:
		return Transform3D.IDENTITY
	var way := minf(done / 0.6, 1.0)
	var left := 1.0 - way * way
	var flat := sin(maxf(done - 0.6, 0.0) / 0.4 * PI) * _s.hop_squash
	var big := lerpf(_s.hop_small, 1.0, way)
	return Transform3D(Basis.from_scale(Vector3(big * (1.0 + flat), big * (1.0 - flat), big)),
			Vector3(0.0, _s.hop_from.y * left, _s.hop_from.x * left))


func _off_at(move: Move) -> Transform3D:
	var done := clampf(move.clock / _s.fall, 0.0, 1.0)
	if done >= 1.0:
		return HIDDEN
	var side := 1.0 if move.window.x % 2 else -1.0
	return Transform3D(Basis(Vector3.BACK, side * _s.fall_turn * TAU * done).scaled(Vector3.ONE * (1.0 - done * done * 0.6)),
			Vector3(0.0, sin(done * PI) * 0.3 - _s.fall_down * done * done, _s.fall_out * done))


func _finish(move: Move) -> void:
	_put(move.index, move.window, move.kind, HIDDEN if move.is_off else Transform3D.IDENTITY)


# --- On the house ---

## All of house `index` as it is, without a hop.
func _build(index: int) -> void:
	var building := sills.districts.buildings[index]
	_moves = _moves.filter(func(m: Move) -> bool: return m.index != index)
	var old := building.get_node_or_null(NAME)
	if old:
		old.free()
	for window in sills.windows_of(index):
		_put(index, window, sills.kind_at(index, window), Transform3D.IDENTITY)


## `kind` under `window`, moved by `by` from where it belongs.
func _put(index: int, window: Vector2i, kind: SillKind, by: Transform3D) -> void:
	var file := kind.file(window.x + window.y)
	var at := HIDDEN if by == HIDDEN else sills.place(index, window) * by
	_many(index, file, file).set_instance_transform(_number_of(index, window), at)
	if SillModels.mesh(file, DOT):
		_many(index, file, DOT).set_instance_transform(_number_of(index, window), at)


func _is_shown(index: int, window: Vector2i, kind: SillKind) -> bool:
	var file := kind.file(window.x + window.y)
	var things := sills.districts.buildings[index].get_node_or_null(NAME)
	return things and things.has_node(NodePath(file)) and _many(index, file, file).get_instance_transform(_number_of(index, window)) != HIDDEN \
			and not _moves.any(func(m: Move) -> bool:
				return m.is_off and m.index == index and m.window == window and m.kind == kind)


## The windows of the floors under it, and its own number.
func _number_of(index: int, window: Vector2i) -> int:
	var n := window.x
	for f in window.y:
		n += sills.front(index)[f].size()
	return n


## Those of model `file` on house `index`, or that `part` of them.
func _many(index: int, file: String, part: String) -> MultiMesh:
	var building := sills.districts.buildings[index]
	var things := building.get_node_or_null(NAME) as Node3D
	if things == null:
		things = Node3D.new()
		things.name = String(NAME)
		building.add_child(things)
	var one := things.get_node_or_null(NodePath(part)) as MultiMeshInstance3D
	if one == null:
		one = MultiMeshInstance3D.new()
		one.name = part
		one.multimesh = MultiMesh.new()
		one.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		one.multimesh.mesh = SillModels.mesh(file, part)
		one.multimesh.instance_count = _number_of(index, Vector2i(0, sills.front(index).size()))
		for k in one.multimesh.instance_count:
			one.multimesh.set_instance_transform(k, HIDDEN)
		one.material_override = SillModels.paint() if part == file else _dot
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		things.add_child(one)
	return one.multimesh
