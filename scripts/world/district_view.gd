class_name DistrictView
extends Node3D
## Shows who holds what: a gold plate on the roof of every building of yours, and a
## ring on the ground round each block that warms toward gold as more of the block is
## yours and is solid gold once it is complete (the block bonus), and a bar over every
## building whose takeover meter is moving: how far along it is, green once it wants you.
## All MultiMeshes, so hundreds of roofs cost one draw call. The takeover marks (skull,
## dollar, sky sign) are campaign_marks.gd.

const S: DistrictSettings = preload("res://data/districts.tres")
const ROOF_LIFT := 1.4      # above the roof modules (Kenney roofs stand about a metre proud of the box)
const ROOF_INSET := 0.8     # plate size as a share of the roof
const BORDER_LIFT := 0.08   # just above the asphalt
const NOTE_LIFT := 14.0     # the "block complete" note floats this far up
const PARTLY := 0.7         # how far toward gold a nearly complete block's ring goes

var _roofs := MultiMesh.new()
var _borders := MultiMesh.new()
var _cores := MultiMesh.new()
var _bar_backs := MultiMesh.new()
var _bar_fills := MultiMesh.new()
var _hidden := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
var _first_strip := PackedInt32Array()    # per block: its first ring strip (one more at the end)

@onready var districts: Districts = get_node("../Districts")


func _ready() -> void:
	districts.layout_ready.connect(_build)
	districts.building_changed.connect(_on_building_changed)
	districts.block_changed.connect(_on_block_changed)
	districts.meter_changed.connect(_on_meter_changed)
	districts.district_controlled.connect(_on_district_controlled)
	districts.core_changed.connect(_place_core)
	(get_node("../Decrees") as Decrees).roof_moved.connect(_on_roof_moved)


func _build() -> void:
	var plate := BoxMesh.new()
	plate.size = Vector3(1.0, 0.25, 1.0)
	plate.material = _unshaded(S.roof_color, false)
	_roofs.transform_format = MultiMesh.TRANSFORM_3D
	_roofs.mesh = plate
	_roofs.instance_count = districts.buildings.size()
	for i in _roofs.instance_count:
		_roofs.set_instance_transform(i, _hidden)
	_add_instance(_roofs)

	var strip := BoxMesh.new()
	strip.size = Vector3(1.0, 0.05, 1.0)
	strip.material = _unshaded(Color.WHITE, true)
	_borders.transform_format = MultiMesh.TRANSFORM_3D
	_borders.use_colors = true
	_borders.mesh = strip
	var edges := PackedVector2Array()   # two points per strip, block after block
	var strips := 0
	_first_strip = PackedInt32Array([0])
	for block in districts.block_count():
		for ring in _rings(block):
			for k in ring.size():
				edges.append(ring[k])
				edges.append(ring[(k + 1) % ring.size()])
				strips += 1
		_first_strip.append(strips)
	_borders.instance_count = _first_strip[-1]
	for k in _borders.instance_count:
		var a := edges[k * 2]
		var b := edges[k * 2 + 1]
		var mid := (a + b) / 2.0
		var turn := Basis(Vector3.UP, -(b - a).angle()) \
				* Basis.from_scale(Vector3(a.distance_to(b), 1.0, S.border_width))
		_borders.set_instance_transform(k, Transform3D(turn, Vector3(mid.x, BORDER_LIFT, mid.y)))
	for block in districts.block_count():
		_colour_block(block)
	_add_instance(_borders)

	var slab := BoxMesh.new()
	slab.size = Vector3.ONE
	# Opaque: two see-through slabs one over the other would be drawn in either order.
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	slab.material = paint
	for bars: MultiMesh in [_bar_backs, _bar_fills]:
		bars.transform_format = MultiMesh.TRANSFORM_3D
		bars.use_colors = true
		bars.mesh = slab
		bars.instance_count = districts.buildings.size()
		for i in bars.instance_count:
			bars.set_instance_transform(i, _hidden)
		_add_instance(bars)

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


## The bar over building `index`: a dark slab the width of the building with a fill
## growing from its left end; hidden at nothing and once the building is yours.
func _on_meter_changed(index: int, value: float) -> void:
	var b: Node3D = districts.buildings[index]
	if b == null or value <= 0.0 or districts.is_yours(index):
		_bar_backs.set_instance_transform(index, _hidden)
		_bar_fills.set_instance_transform(index, _hidden)
		return
	var size := BuildingBox.size_of(b)
	var width := clampf(size.x, S.meter_bar.x, S.meter_bar_max)
	var turn := b.global_basis.orthonormalized()
	var top := b.global_position + Vector3.UP * (size.y / 2.0 + ROOF_LIFT + S.meter_bar_lift)
	_bar_backs.set_instance_transform(index, Transform3D(
			turn * Basis.from_scale(Vector3(width, S.meter_bar.y, S.meter_bar.z)), top))
	_bar_backs.set_instance_color(index, S.meter_back_color)
	var filled := width * value
	var at := top + turn * Vector3((filled - width) / 2.0, S.meter_bar.y * 0.6, 0.0)
	_bar_fills.set_instance_transform(index, Transform3D(
			turn * Basis.from_scale(Vector3(filled, S.meter_bar.y, S.meter_bar.z * 0.7)), at))
	_bar_fills.set_instance_color(index,
			S.meter_ready_color if value >= 1.0 else S.meter_fill_color)


func _on_building_changed(index: int, yours: bool) -> void:
	_on_meter_changed(index, districts.meter_of(index))
	for d in districts.district_count():
		if districts.core_of(d) == index:
			_place_core(d)
	_colour_block(districts.block_of(index))
	var b: Node3D = districts.buildings[index]
	if not yours or b == null:
		_roofs.set_instance_transform(index, _hidden)
		return
	_place_plate(index)


## The gold plate on building `index`, `drop` metres under the roof it will have.
func _place_plate(index: int, drop := 0.0) -> void:
	var b := districts.buildings[index]
	var size := BuildingBox.size_of(b)  # live: decrees add floors
	var top := b.global_position + Vector3.UP * (size.y / 2.0 + ROOF_LIFT - drop)
	var turn := b.global_basis.orthonormalized() * Basis.from_scale(Vector3(size.x, 1.0, size.z) * ROOF_INSET)
	_roofs.set_instance_transform(index, Transform3D(turn, top))


func _on_block_changed(block: int, complete: bool) -> void:
	_colour_block(block)
	if not complete:
		return
	var middle := Vector3.ZERO
	var members := districts.block_members(block)
	for i in members:
		if districts.buildings[i]:
			middle += districts.buildings[i].global_position / districts.block_size(block)
	FloatingNote.pop(self, middle + Vector3.UP * NOTE_LIFT, S.block_note, S.controlled_border_color)


## The plate lies on the roof while new floors push it up.
func _on_roof_moved(building: Node3D, drop: float) -> void:
	var i := districts.index_of(building)
	if i >= 0 and districts.is_yours(i):
		_place_plate(i, drop)


func _on_district_controlled(_d: int) -> void:
	for block in districts.block_count():
		_colour_block(block)


## The ground round `block`: the outline of its buildings' walls grown by the margin and
## merged where they meet. It hugs the buildings, so a block on a bend doesn't draw a line
## across the street and through its neighbours (a hull did). One outline per group of
## buildings that touch; a block may have a few.
func _rings(block: int) -> Array[PackedVector2Array]:
	var merged: Array[PackedVector2Array] = []
	for i in districts.block_members(block):
		var piece := districts.buildings[i]
		var half := BuildingBox.size_of(piece) / 2.0 + Vector3.ONE * S.unit_ring_margin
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
	return merged


## A block's ring: white, warming toward gold with the share of it that is yours, and
## solid gold once it is complete or its district is yours.
func _colour_block(block: int) -> void:
	var held := float(districts.block_held(block)) / maxi(districts.block_size(block), 1)
	var color := S.border_color.lerp(S.controlled_border_color, held * PARTLY)
	if districts.is_block_complete(block) or districts.is_controlled(_district_of_block(block)):
		color = S.controlled_border_color
	for k in range(_first_strip[block], _first_strip[block + 1]):
		_borders.set_instance_color(k, color)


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
