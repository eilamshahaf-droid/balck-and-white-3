class_name BlockMarks
extends Node3D
## Shows on the roofs how a block was won: a coloured paper pennant on every building that
## came over by itself, and a gold ring floating over the office of every block that counts
## for you, your own, taken or free. The tape and the gold leaf are DistrictView's.

const S: DistrictSettings = preload("res://data/districts.tres")
const Sfx := preload("res://scripts/sfx.gd")
const POLE_WIDTH := 0.22

@export var districts: Districts
@export var decrees: Decrees
@export var rig: GodCamera

var _flags := MultiMesh.new()
var _poles := MultiMesh.new()
var _halos := MultiMesh.new()
var _hidden := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)


func _ready() -> void:
	districts.layout_ready.connect(_build)


func _build() -> void:
	var pole := BoxMesh.new()
	pole.size = Vector3(POLE_WIDTH, S.pennant_pole, POLE_WIDTH)
	_prepare(_poles, pole, districts.buildings.size(), Color("c9a26b"))
	var pennant := _pennant()
	_prepare(_flags, pennant, districts.buildings.size(), Color.WHITE)
	# It turns to whoever looks, as if there were always wind.
	(pennant.surface_get_material(0) as StandardMaterial3D).billboard_mode = \
			BaseMaterial3D.BILLBOARD_FIXED_Y
	var ring := TorusMesh.new()
	ring.inner_radius = S.halo_radius - S.halo_thickness
	ring.outer_radius = S.halo_radius + S.halo_thickness
	ring.rings = 32
	ring.ring_segments = 8
	_prepare(_halos, ring, districts.block_count(), S.halo_color)
	# Round and shining, with its shadow on the roof, so it floats instead of lying there.
	var gold := ring.surface_get_material(0) as StandardMaterial3D
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	gold.emission_enabled = true
	gold.emission = S.halo_color
	gold.emission_energy_multiplier = S.halo_glow
	var rings := get_child(-1) as MultiMeshInstance3D
	rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	rings.layers = ArtStyle.SCREEN_LAYER   # on a photograph one would hang before half the street
	districts.building_joined.connect(_on_building_joined)
	districts.building_lost.connect(_take_pennant)
	districts.block_changed.connect(_on_block_changed)
	decrees.roof_moved.connect(_on_roof_moved)
	rig.glass.seen_through.connect(_on_seen_through)
	for block in districts.block_count():
		_crown(block)


func _on_block_changed(block: int, state: Districts.State) -> void:
	_crown(block)
	if state == Districts.State.TAKEN:   # nobody there is with you by himself any more
		for index in districts.block_members(block):
			_take_pennant(index)


## The windows light up, and then the flag comes out. On the way back into a saved city it hangs there.
func _on_building_joined(index: int) -> void:
	if Sfx.muted:
		_raise_pennant(index)
		return
	var tween := create_tween()
	tween.tween_interval(JoinLights.over(districts.buildings[index]))
	tween.tween_method(func(share: float) -> void:
		if districts.is_joined(index):
			_raise_pennant(index, 0.0, share), 0.0, 1.0, S.pennant_grows).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _take_pennant(index: int) -> void:
	_poles.set_instance_transform(index, _hidden)
	_flags.set_instance_transform(index, _hidden)


## Nothing stands on a roof of glass.
func _on_seen_through(building: Node3D, on: bool) -> void:
	var index := districts.index_of(building)
	if index < 0 or not districts.is_joined(index):
		return
	if on:
		_take_pennant(index)
	else:
		_raise_pennant(index)


## The pennant of building `index`, `drop` metres under where its roof will be, `share` of it out already.
func _raise_pennant(index: int, drop := 0.0, share := 1.0) -> void:
	var foot := Transform3D(Basis.IDENTITY, _roof_of(index) + Vector3.DOWN * drop)
	_poles.set_instance_transform(index, foot.translated(Vector3.UP * S.pennant_pole * (share - 0.5)))
	_flags.set_instance_transform(index, foot.translated(Vector3.UP * S.pennant_pole * share).scaled_local(Vector3.ONE * maxf(share, 0.01)))
	_flags.set_instance_color(index, S.free_color(index))


## The ring over the office of `block`, `drop` metres under where its roof will be.
func _crown(block: int, drop := 0.0) -> void:
	if districts.state_of(block) in [Districts.State.CLOSED, Districts.State.LEFT]:
		_halos.set_instance_transform(block, _hidden)
		return
	_halos.set_instance_transform(block, Transform3D(Basis.IDENTITY,
			_roof_of(districts.office_of(block)) + Vector3.UP * (S.halo_lift - drop)))


## Is the ring of `block` at `at` on the screen of `camera`.
func is_ring_at(block: int, camera: Camera3D, at: Vector2) -> bool:
	var middle := _roof_of(districts.office_of(block)) + Vector3.UP * S.halo_lift
	if camera.is_position_behind(middle):
		return false
	var seen := camera.unproject_position(middle)
	return at.distance_to(seen) < seen.distance_to(camera.unproject_position(middle + camera.global_basis.x * S.halo_radius)) * 1.2


func _on_roof_moved(building: Node3D, drop: float) -> void:
	var index := districts.index_of(building)
	if index >= 0 and districts.is_office(index):
		_crown(districts.block_of(index), drop)
	if index >= 0 and districts.is_joined(index):
		_raise_pennant(index, drop)


func _roof_of(index: int) -> Vector3:
	var b := districts.buildings[index]
	return b.global_position + Vector3.UP * BuildingBox.size_of(b).y / 2.0


## A long triangle of paper, its hoist along the pole and its point away from it.
func _pennant() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in [Vector3.ZERO, Vector3(S.pennant_flag.x, -S.pennant_flag.y / 2.0, 0.0),
			Vector3(0.0, -S.pennant_flag.y, 0.0)]:
		tool.set_normal(Vector3.BACK)
		tool.add_vertex(p)
	return tool.commit()


func _prepare(multimesh: MultiMesh, mesh: Mesh, count: int, color: Color) -> void:
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = count
	for k in count:
		multimesh.set_instance_transform(k, _hidden)
		multimesh.set_instance_color(k, color)
	var paper := StandardMaterial3D.new()
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.vertex_color_use_as_albedo = true
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, paper)
	var node := MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
