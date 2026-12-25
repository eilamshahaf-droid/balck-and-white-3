class_name GrowthEffects
extends Node3D
## What flies about while a building grows (FloorGrowth): puffs of felt from the seam,
## forms thrown from under the roof that land on the neighbours and stay, chips at the
## landing, and the new floors' windows lighting up. Stepped like the building, craft
## material with hard edges, nothing fades but the lights.

const S: GrowthSettings = preload("res://data/growth.tres")
const FORM: Texture2D = preload("res://assets/effects/form.png")
const LAYER_WORLD := 1
const PAPERS := &"grown_papers"
const LAID := 0.04       # a landed paper lies this far off the surface

## One flying piece.
class Bit:
	var mesh: MeshInstance3D
	var velocity := Vector3.ZERO
	var spin := Vector3.ZERO
	var size := 1.0
	var from := Vector3.ZERO
	var landed := false

static var _puff_paint: StandardMaterial3D
static var _paper_paint: StandardMaterial3D
static var _fleck_paints: Array[StandardMaterial3D] = []

var _size := Vector3.ZERO
var _seam := 0.0
var _rise := 0.0
var _clock := 0.0
var _pose := -1
var _scale := 1.0
var _puffs: Array[Bit] = []
var _papers: Array[Bit] = []
var _flecks: Array[Bit] = []
var _lights: MultiMesh
var _light_node: MultiMeshInstance3D
var _light_paint := StandardMaterial3D.new()
var _panes: Callable


## Before it enters the tree: stand where `building` stands, `size` its new size, `seam`
## the height of the seam from its middle, `rise` how far the roof goes up, `panes` makes
## the lit glass of the new floors when its time comes.
func setup(building: Node3D, size: Vector3, seam: float, rise: float, panes: Callable) -> void:
	transform = building.transform
	_size = size
	_seam = seam
	_rise = rise
	_panes = panes
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_make_paints()
	var camera := get_viewport().get_camera_3d()
	if camera:
		var far := camera.global_position.distance_to(global_position)
		_scale = maxf(far / S.effect_distance, 1.0) * lerpf(1.0, S.effect_far_boost,
				smoothstep(S.effect_distance, S.effect_far_distance, far))


func _process(delta: float) -> void:
	_clock += delta
	var pose := floori(_clock * S.steps_per_second)
	if pose == _pose:
		return
	_pose = pose
	var t := pose / S.steps_per_second + 0.0005
	if _puffs.is_empty() and t >= S.burst_at:
		_burst()
	if _papers.is_empty() and t >= S.throw_at:
		_throw()
	if _flecks.is_empty() and t >= S.land_at:
		_chip()
	if _light_node == null and t >= S.light_at:
		_make_lights()
	_move_puffs(t - S.burst_at)
	_move_papers(1.0 / S.steps_per_second)
	_move_flecks(t - S.land_at)
	_glow(t - S.light_at)
	if t > S.light_at + S.light_hold + S.light_fade and _all_landed():
		_leave_papers()


# --- Puffs ---

## Bunched at the two ends of the seam, on the street side.
func _burst() -> void:
	for i in S.puff_count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var radius := S.puff_big if i < 2 else randf_range(S.puff_small.x, S.puff_small.y)
		var bit := _bit(SharedMeshes.unit_sphere(10, 6), _puff_paint)
		bit.size = radius * _scale * randf_range(1.0 - S.puff_spread, 1.0 + S.puff_spread)
		bit.from = Vector3(side * (_size.x / 2.0 - randf_range(0.0, 1.2) * radius),
				_seam + randf_range(-0.4, 0.6),
				-_size.z / 2.0 + randf_range(-0.6, 0.8))
		bit.velocity = Vector3(side, -0.4, -0.6).normalized() * S.puff_drift * _scale / S.puff_move
		_puffs.append(bit)


func _move_puffs(t: float) -> void:
	for bit in _puffs:
		var left := 1.0 - clampf((t - S.puff_move) / S.puff_shrink, 0.0, 1.0)
		bit.mesh.visible = left > 0.0
		if left > 0.0:
			bit.mesh.position = bit.from + bit.velocity * minf(t, S.puff_move)
			bit.mesh.scale = Vector3(1.0, 0.85, 1.0) * bit.size * left


# --- Papers ---

func _throw() -> void:
	for i in randi_range(S.papers.x, S.papers.y):
		var side := -1.0 if i % 2 == 0 else 1.0
		var bit := _bit(SharedMeshes.box(Vector3(S.paper_size.x, 0.02, S.paper_size.y)), _paper_paint)
		bit.mesh.position = Vector3(side * _size.x / 2.0, _seam + _rise * 0.9,
				randf_range(-0.5, 0.2) * _size.z)
		bit.mesh.scale = Vector3.ONE * _scale
		bit.velocity = Vector3(side * randf_range(S.paper_out.x, S.paper_out.y),
				randf_range(S.paper_up.x, S.paper_up.y), -S.paper_forward)
		bit.spin = Vector3(randf_range(2.0, 5.0), randf_range(-3.0, 3.0), randf_range(2.0, 5.0))
		_papers.append(bit)


## A step of flight for every paper in the air: it lands flat on what is under it.
func _move_papers(step: float) -> void:
	var space := get_world_3d().direct_space_state
	for bit in _papers:
		if bit.landed:
			continue
		var from := bit.mesh.global_position
		bit.velocity.y -= S.paper_gravity * step
		var to := from + global_basis * bit.velocity * step
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, LAYER_WORLD))
		bit.mesh.rotation += bit.spin * step
		if hit.is_empty():
			bit.mesh.global_position = to
		elif (hit.normal as Vector3).y > 0.7:
			bit.landed = true
			bit.mesh.global_position = hit.position + Vector3.UP * LAID * _scale
			bit.mesh.rotation = Vector3(0.0, bit.mesh.rotation.y, 0.0)
		else:   # a wall: it slides down it
			bit.velocity.x = 0.0
			bit.velocity.z = 0.0
		if bit.mesh.global_position.y < -10.0:
			bit.landed = true


func _all_landed() -> bool:
	for bit in _papers:
		if not bit.landed:
			return false
	return true


## Everything is over: the papers stay where they lie, the oldest in town make room.
func _leave_papers() -> void:
	for bit in _papers:
		bit.mesh.reparent(get_parent())
		bit.mesh.add_to_group(PAPERS)
	var lying := get_tree().get_nodes_in_group(PAPERS)
	for i in lying.size() - S.papers_kept:
		lying[i].queue_free()
	queue_free()


# --- Flecks ---

func _chip() -> void:
	for i in S.fleck_count + S.crumb_count:
		var size := randf_range(S.fleck_size.x, S.fleck_size.y) * _scale
		if i >= S.fleck_count:
			size *= 0.5
		var bit := _bit(SharedMeshes.box(Vector3.ONE), _fleck_paints[i % _fleck_paints.size()])
		bit.size = size
		bit.from = Vector3(randf_range(-0.5, 0.5) * _size.x, _seam, -_size.z / 2.0 - 0.2)
		bit.velocity = Vector3(randf_range(-1.5, 1.5), randf_range(0.5, 2.0), randf_range(-2.0, -0.5))
		bit.mesh.scale = Vector3(1.0, 0.6, 1.3) * size
		_flecks.append(bit)


func _move_flecks(t: float) -> void:
	for bit in _flecks:
		bit.mesh.visible = t < S.fleck_seconds
		bit.mesh.position = bit.from + bit.velocity * t + Vector3.DOWN * S.paper_gravity * t * t / 2.0
		bit.mesh.rotation = bit.velocity * t * 3.0


# --- Window lights ---

## A warm pane over the glass of every window of the new floors.
func _make_lights() -> void:
	_lights = _panes.call()
	_light_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_light_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
	_light_paint.vertex_color_use_as_albedo = true
	_light_node = MultiMeshInstance3D.new()
	_light_node.multimesh = _lights
	_light_node.material_override = _light_paint
	_light_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light_node.add_to_group(&"no_toon")
	add_child(_light_node)


## Each window comes on a little too bright, then steady; in the end all go out together.
func _glow(t: float) -> void:
	if _light_node == null:
		return
	var step := minf(S.light_step, S.light_all_within / maxi(_lights.instance_count, 1))
	var out := 1.0 - clampf((t - S.light_hold) / S.light_fade, 0.0, 1.0)
	for i in _lights.instance_count:
		var since := t - i * step
		var bright := 1.0 + 0.5 * clampf(1.0 - since * 4.0, 0.0, 1.0)
		var color := S.light_color * bright
		color.a = out if since >= 0.0 else 0.0
		_lights.set_instance_color(i, color)


# --- Making things ---

func _bit(mesh: Mesh, paint: Material) -> Bit:
	var bit := Bit.new()
	bit.mesh = MeshInstance3D.new()
	bit.mesh.mesh = mesh
	bit.mesh.material_override = paint
	add_child(bit.mesh)
	return bit


static func _make_paints() -> void:
	if _puff_paint:
		return
	_puff_paint = StandardMaterial3D.new()
	_puff_paint.albedo_color = S.puff_color
	_paper_paint = StandardMaterial3D.new()
	_paper_paint.albedo_texture = FORM
	_paper_paint.uv1_scale = Vector3(3.0, 2.0, 1.0)   # one form on each face of the box
	for i in S.fleck_count + S.crumb_count:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = S.fleck_color(i)
		_fleck_paints.append(paint)
