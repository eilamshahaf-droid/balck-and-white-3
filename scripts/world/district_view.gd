class_name DistrictView
extends Node3D
## Shows who holds what: a sheet of gold leaf on the roof of every building of yours, and
## gold tape on the ground round a block you have a building in, dashed until the whole
## block is yours (the block bonus) and solid from then on. All MultiMeshes, so hundreds of
## roofs cost one draw call. How a takeover goes is TakeoverBars' strip.

const S: DistrictSettings = preload("res://data/districts.tres")
const ROOF_LIFT := 1.4      # above the roof modules (Kenney roofs stand about a metre proud of the box)
const ROOF_INSET := 0.8     # plate size as a share of the roof
const BORDER_LIFT := 0.08   # just above the asphalt
const NOTE_LIFT := 14.0     # the "block complete" note floats this far up
const EDGES := 4

var _roofs := MultiMesh.new()
var _borders := MultiMesh.new()
var _cores := MultiMesh.new()
var _hidden := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
var _first_dash := PackedInt32Array()     # per block: its first dash (one more at the end)
var _dash_middle := PackedVector3Array()
var _dash_turn := PackedFloat32Array()    # each dash's angle round the vertical
var _dash_room := PackedFloat32Array()    # and the length it fills with its gap

@onready var districts: Districts = get_node("../Districts")


func _ready() -> void:
	districts.layout_ready.connect(_build)
	districts.building_changed.connect(_on_building_changed)
	districts.block_changed.connect(_on_block_changed)
	districts.district_controlled.connect(_on_district_controlled)
	districts.core_changed.connect(_place_core)
	(get_node("../Decrees") as Decrees).roof_moved.connect(_on_roof_moved)


func _build() -> void:
	var leaf := BoxMesh.new()
	leaf.size = Vector3(1.0, 0.12, 1.0)
	leaf.material = _unshaded(Color.WHITE, true)
	_roofs.transform_format = MultiMesh.TRANSFORM_3D
	_roofs.use_colors = true
	_roofs.mesh = leaf
	# A see-through sheet and the four edges round it for every building.
	_roofs.instance_count = districts.buildings.size() * (EDGES + 1)
	for k in _roofs.instance_count:
		_roofs.set_instance_transform(k, _hidden)
		_roofs.set_instance_color(k, S.roof_color if k % (EDGES + 1) > 0
				else Color(S.roof_color, S.roof_sheet_alpha))
	_add_instance(_roofs)

	var strip := BoxMesh.new()
	strip.size = Vector3(1.0, 0.05, 1.0)
	strip.material = _unshaded(S.controlled_border_color, false)
	_borders.transform_format = MultiMesh.TRANSFORM_3D
	_borders.mesh = strip
	_first_dash = PackedInt32Array([0])
	for block in districts.block_count():
		for ring in _rings(block):
			for k in ring.size():
				_lay_dashes(ring[k], ring[(k + 1) % ring.size()])
		_first_dash.append(_dash_middle.size())
	_borders.instance_count = _dash_middle.size()
	for block in districts.block_count():
		_tape_block(block)
	_add_instance(_borders)

	var beacon := BoxMesh.new()
	beacon.size = Vector3.ONE
	beacon.material = _unshaded(Color.WHITE, true)
	_cores.transform_format = MultiMesh.TRANSFORM_3D
	_cores.use_colors = true
	_cores.mesh = beacon
	_cores.instance_count = districts.district_count()
	for d in districts.district_count():
		_place_core(d)
	_add_instance(_cores)


## A purple beacon over each district's core building, gold once it is yours.
func _place_core(d: int) -> void:
	var core := districts.core_of(d)
	var b: Node3D = districts.buildings[core] if core >= 0 else null
	if b == null:
		_cores.set_instance_transform(d, _hidden)
		return
	var size := BuildingBox.size_of(b)
	var at := b.global_position + Vector3.UP * (size.y / 2.0 + ROOF_LIFT + S.core_beacon.y / 2.0)
	_cores.set_instance_transform(d, Transform3D(Basis.from_scale(S.core_beacon), at))
	_cores.set_instance_color(d, S.roof_color if districts.is_yours(core) else S.core_color)


func _on_building_changed(index: int, yours: bool) -> void:
	for d in districts.district_count():
		if districts.core_of(d) == index:
			_place_core(d)
	_tape_block(districts.block_of(index))
	var b: Node3D = districts.buildings[index]
	if not yours or b == null:
		for k in EDGES + 1:
			_roofs.set_instance_transform(index * (EDGES + 1) + k, _hidden)
		return
	_place_plate(index)


## The gold leaf on building `index`, `drop` metres under the roof it will have.
func _place_plate(index: int, drop := 0.0) -> void:
	var b := districts.buildings[index]
	var size := BuildingBox.size_of(b) * ROOF_INSET  # live: decrees add floors
	var top := b.global_position + Vector3.UP * (size.y / ROOF_INSET / 2.0 + ROOF_LIFT - drop)
	var turn := b.global_basis.orthonormalized()
	var first := index * (EDGES + 1)
	_roofs.set_instance_transform(first, Transform3D(
			turn * Basis.from_scale(Vector3(size.x, 1.0, size.z)), top))
	var wide := S.roof_edge
	for k in EDGES:
		var side := 1.0 if k % 2 == 0 else -1.0
		var along_x := k < 2
		var at := Vector3(0.0, 0.05, side * (size.z - wide) / 2.0) if along_x \
				else Vector3(side * (size.x - wide) / 2.0, 0.05, 0.0)
		var stretch := Vector3(size.x, 1.0, wide) if along_x else Vector3(wide, 1.0, size.z - wide * 2.0)
		_roofs.set_instance_transform(first + 1 + k, Transform3D(turn * Basis.from_scale(stretch),
				top + turn * at))


func _on_block_changed(block: int, complete: bool) -> void:
	_tape_block(block)
	if not complete:
		return
	var middle := Vector3.ZERO
	var members := districts.block_members(block)
	for i in members:
		if districts.buildings[i]:
			middle += districts.buildings[i].global_position / districts.block_size(block)
	FloatingNote.pop(self, middle + Vector3.UP * NOTE_LIFT, S.block_note, FloatingNote.Look.GAIN)


## The plate lies on the roof while new floors push it up.
func _on_roof_moved(building: Node3D, drop: float) -> void:
	var i := districts.index_of(building)
	if i >= 0 and districts.is_yours(i):
		_place_plate(i, drop)


func _on_district_controlled(_d: int) -> void:
	for block in districts.block_count():
		_tape_block(block)


## The ground round `block`: the outline of its buildings' walls grown by the margin and
## merged where they meet. It hugs the buildings, so a block on a bend doesn't draw a line
## across the street and through its neighbours (a hull did). One outline per group of
## buildings that touch; a block may have a few.
func _rings(block: int) -> Array[PackedVector2Array]:
	var merged: Array[PackedVector2Array] = []
	for i in districts.block_members(block):
		var piece := districts.buildings[i]
		var half := BuildingBox.size_of(piece) / 2.0 + Vector3.ONE * S.unit_ring_join
		var shape := PackedVector2Array()
		for corner in [Vector3(-half.x, 0, -half.z), Vector3(half.x, 0, -half.z),
				Vector3(half.x, 0, half.z), Vector3(-half.x, 0, half.z)]:
			var p: Vector3 = piece.global_transform * corner
			shape.append(Vector2(p.x, p.z))
		# Fold the new footprint into every outline it overlaps.
		var rest: Array[PackedVector2Array] = []
		for other in merged:
			var joined := Geometry2D.merge_polygons(shape, other)
			var outer := joined.filter(func(poly: PackedVector2Array) -> bool:
				return not Geometry2D.is_polygon_clockwise(poly))
			if outer.size() == 1:
				shape = outer[0]
			else:
				rest.append(other)
		rest.append(shape)
		merged = rest
	# Joined across the yards and alleys between them, then drawn in to the walls again.
	var out: Array[PackedVector2Array] = []
	for ring in merged:
		for poly in Geometry2D.offset_polygon(ring, S.unit_ring_margin - S.unit_ring_join, Geometry2D.JOIN_MITER):
			if not Geometry2D.is_polygon_clockwise(poly):
				out.append(poly)
	return out


## Room for the dashes along one side of a ring, from `a` to `b`.
func _lay_dashes(a: Vector2, b: Vector2) -> void:
	var count := maxi(roundi(a.distance_to(b) / (S.dash_length + S.dash_gap)), 1)
	for k in count:
		var mid := a.lerp(b, (k + 0.5) / count)
		_dash_middle.append(Vector3(mid.x, BORDER_LIFT, mid.y))
		_dash_turn.append(-(b - a).angle())
		_dash_room.append(a.distance_to(b) / count)


## The tape round `block`: none while nothing in it is yours, dashes from the first
## building, and one solid line once it is complete or its district is yours.
func _tape_block(block: int) -> void:
	var solid := districts.is_block_complete(block) or districts.is_controlled(_district_of_block(block))
	var held := solid or districts.block_held(block) > 0
	for k in range(_first_dash[block], _first_dash[block + 1]):
		if not held:
			_borders.set_instance_transform(k, _hidden)
			continue
		var length := _dash_room[k] if solid else maxf(_dash_room[k] - S.dash_gap, S.dash_gap)
		_borders.set_instance_transform(k, Transform3D(Basis(Vector3.UP, _dash_turn[k])
				* Basis.from_scale(Vector3(length, 1.0, S.border_width)), _dash_middle[k]))


func _district_of_block(block: int) -> int:
	for i in districts.block_members(block):
		if districts.district_of(i) >= 0:
			return districts.district_of(i)
	return districts.start_district()


func _add_instance(multimesh: MultiMesh) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _unshaded(color: Color, from_instances: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if from_instances:
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
