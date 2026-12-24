class_name SillThings
extends Node
## Shows what hangs under the windows (Sills). Each hops onto the wall as it is hung, one after another
## however fast the hand went by, with a click that climbs in a sweep (`begin_sweep`), and falls off when it is taken. A house
## has a MultiMesh for each model on it, a child of the building, so that they go where it goes. The red dot of a
## camera shines through the god's night, and SillEyes turns the cameras. While the player is at a house (SillView)
## there are two nails under each free window.

const Sfx := preload("res://scripts/sfx.gd")
const HIDDEN := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
const NAME := ^"SillThings"
const DOT := "dot"   # on a camera
const NAILS := "nails"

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
var _last_steps := Vector2i.ZERO   # what the last two clicks sounded like
var _free_in := 0.0   # seconds until the next may set off
var _nailed := -1       # the house with nails
var _glint := INF       # seconds since they last glinted
var _tipped := Vector2i(-1, -1)   # what a press there would take off,
var _tip := 0.0                   # and how far it has tipped, 0 to 1
var _brass := StandardMaterial3D.new()

@onready var _s := sills.settings


func _ready() -> void:
	sills.turned.connect(_on_turned)
	sills.reset.connect(_build)
	sills.city_props.rig.glass.seen_through.connect(func(building: Node3D, on: bool) -> void:
		var things := building.get_node_or_null(NAME) as Node3D
		if things:
			things.visible = not on)
	_dot.albedo_color = _s.dot
	_brass.albedo_color = _s.nail_color
	yawns.changed.connect(_light_dots)
	set_process(false)


## The next click is the lowest again.
func begin_sweep() -> void:
	_number = 0


## Nails on house `index`, or with -1 none any more.
func show_nails(index: int) -> void:
	if _nailed >= 0 and index != _nailed:
		tip_at(Vector2i(-1, -1))
		_put_back()
		var old := sills.districts.buildings[_nailed].get_node_or_null(NAME)
		if old and old.has_node(NAILS):
			old.get_node(NAILS).free()
	_nailed = index
	_glint = INF
	_lay_nails()


## They glint, from one side of the house to the other.
func glint() -> void:
	_glint = 0.0
	set_process(true)


func _lay_nails() -> void:
	if _nailed < 0:
		return
	var many := _many(_nailed, NAILS, NAILS)
	for f in sills.front(_nailed).size():
		for n: int in sills.front(_nailed)[f].size():
			var window := Vector2i(n, f)
			var is_free := sills.kind_at(_nailed, window) == null and sills.has_place(_nailed, window)
			var wave := (_glint - _s.glint_spread * n / sills.front(_nailed)[f].size()) / _s.glint_seconds
			var big := _s.nail * (1.0 + _s.glint * sin(clampf(wave, 0.0, 1.0) * PI)) if is_finite(wave) else _s.nail
			for side in 2:
				var at := Vector3(_s.nail_at.x * (side * 2 - 1), _s.nail_at.y, _s.nail_at.z)
				many.set_instance_transform(_number_of(_nailed, window) * 2 + side, sills.place(_nailed, window)
						* Transform3D(Basis.from_scale(Vector3(big, big, big * 0.6)), at) if is_free else HIDDEN)


## What hangs under `window` of that house tips on one nail; (-1, -1) for nothing.
func tip_at(window: Vector2i) -> void:
	if window != _tipped:
		_put_back()
		_tipped = window
		_tip = 0.0
		set_process(true)


## It hangs straight again.
func _put_back() -> void:
	if _tipped.x >= 0 and _nailed >= 0 and sills.kind_at(_nailed, _tipped) and not _is_moving(_nailed, _tipped):
		_put(_nailed, _tipped, sills.kind_at(_nailed, _tipped), Transform3D.IDENTITY)


func _is_moving(index: int, window: Vector2i) -> bool:
	return _moves.any(func(m: Move) -> bool: return m.index == index and m.window == window)


func _tip_more(delta: float) -> void:
	if _tipped.x < 0 or _tip >= 1.0 or sills.kind_at(_nailed, _tipped) == null or _is_moving(_nailed, _tipped):
		return
	_tip = minf(_tip + delta / _s.tip_seconds, 1.0)
	var turned := Basis(Vector3.BACK, -deg_to_rad(_s.tip) * _tip)
	var nail := Vector3(-_s.nail_at.x, _s.nail_at.y, 0.0)
	_put(_nailed, _tipped, sills.kind_at(_nailed, _tipped), Transform3D(turned, nail - turned * nail))


## Drawn after the night, so that it doesn't darken them.
func _light_dots() -> void:
	var on := yawns.state == Yawns.State.NIGHT
	_dot.albedo_color = _s.dot_night if on else _s.dot
	_dot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if on else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_dot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS if on else BaseMaterial3D.TRANSPARENCY_DISABLED
	_dot.render_priority = Material.RENDER_PRIORITY_MAX if on else 0


## The camera under `window` looks along `turned` (SillEyes); not while it hops or falls.
func turn(index: int, window: Vector2i, turned: Basis) -> void:
	if not _is_moving(index, window) and not (index == _nailed and window == _tipped):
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
	if index == _nailed:
		_lay_nails()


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


## Click number `n` of a sweep, counted from 0: it climbs, and once at the top wanders and sinks, never on one of the
## last two steps, or a long sweep would be a siren.
func _click(n: int) -> void:
	var step := n + 1
	while step > _s.steps or n >= _s.steps and step in [_last_steps.x, _last_steps.y]:
		step = randi_range(_s.step_low, _s.steps)
	_last_steps = Vector2i(step, _last_steps.x)
	Sfx.ui(get_tree(), StringName("sill_on_%d" % step), db_to_linear(maxf(-_s.quieter * maxi(n + 1 - _s.steps, 0), _s.quietest)))


func _process(delta: float) -> void:
	_free_in = maxf(_free_in - delta, 0.0)
	for move in _moves:
		var waited := move.clock < 0.0
		move.clock += delta
		if move.clock < 0.0:
			continue
		if not move.is_silent and (waited or move.clock <= delta):
			if move.is_off:
				Sfx.ui(get_tree(), &"sill_off")
			else:
				_click(move.number)
		_put(move.index, move.window, move.kind, _off_at(move) if move.is_off else _on_at(move))
	_moves = _moves.filter(func(m: Move) -> bool: return m.clock < (_s.fall if m.is_off else _s.hop))
	if _glint < _s.glint_seconds + _s.glint_spread:
		_glint += delta
		_lay_nails()
	_tip_more(delta)
	if _moves.is_empty() and _free_in <= 0.0 and _nailed < 0:
		set_process(false)


## On its way in: up from the window's edge, growing, down on it with a squash, and still.
func _on_at(move: Move) -> Transform3D:
	var t := move.clock
	if t >= _s.hop:
		return Transform3D.IDENTITY
	var rises := clampf(t / _s.hop_up, 0.0, 1.0)
	var falls := clampf((t - _s.hop_up) / (_s.hop_down - _s.hop_up), 0.0, 1.0)
	var off := rises * (1.0 - falls * falls)
	var flat := sin(clampf((t - _s.hop_down * 0.85) / (_s.hop - _s.hop_down * 0.85), 0.0, 1.0) * PI) * _s.hop_squash
	var big := lerpf(_s.hop_small, 1.0, rises)
	return Transform3D(Basis.from_scale(Vector3(big * (1.0 + flat), big * (1.0 - flat), big)),
			Vector3(0.0, _s.hop_high.x * off, _s.hop_high.y * off))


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
	if index == _nailed:
		_lay_nails()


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
		one.multimesh.mesh = SharedMeshes.unit_sphere(8, 4) if part == NAILS else SillModels.mesh(file, part)
		one.multimesh.instance_count = _number_of(index, Vector2i(0, sills.front(index).size())) * (2 if part == NAILS else 1)
		for k in one.multimesh.instance_count:
			one.multimesh.set_instance_transform(k, HIDDEN)
		one.material_override = _brass if part == NAILS else SillModels.paint() if part == file else _dot
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		things.add_child(one)
	return one.multimesh
