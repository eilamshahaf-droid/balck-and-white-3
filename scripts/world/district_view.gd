class_name DistrictView
extends Node3D
## Shows who holds what: a sheet of gold leaf on the roof of every building of yours, and
## tape on the ground round the blocks: gold and ruler-straight round yours and the ones you
## took, dashed until every building is yours; strips of many colours, none quite straight,
## round a free one; and round the one being won blank tape, that gets those colours piece by
## piece with the buildings that came over. A closed block has none, but for a cream line while
## the hand is on it. All MultiMeshes, so hundreds of roofs cost one draw call. How a building
## goes is TakeoverBars' strip.

const S: DistrictSettings = preload("res://data/districts.tres")
const ROOF_LIFT := 1.4      # above the roof modules (Kenney roofs stand about a metre proud of the box)
const ROOF_INSET := 0.8     # plate size as a share of the roof
const BORDER_LIFT := 0.08   # just above the asphalt
const EDGES := 4
const STRIPES := 3          # white stripes on every second free strip

var _roofs := MultiMesh.new()
var _borders := MultiMesh.new()
var _stripes := MultiMesh.new()
var _hidden := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
var _first_dash := PackedInt32Array()     # per block: its first dash (one more at the end)
var _dash_middle := PackedVector3Array()
var _dash_turn := PackedFloat32Array()    # each dash's angle round the vertical
var _dash_room := PackedFloat32Array()    # and the length it fills with its gap
var _pointed: Node3D                      # the building under the hand
var _under := -1                          # and its block
var _opens: Array[int] = []               # the blocks that must be won before that one can be

@onready var districts: Districts = get_node("../Districts")
@onready var pull: Pull = get_node("../Pull")
@onready var hand: GodHand = get_node("../GodHand")


func _ready() -> void:
	districts.layout_ready.connect(_build)
	districts.building_changed.connect(_on_building_changed)
	districts.building_joined.connect(func(index: int) -> void:
		_tape_block(districts.block_of(index)))
	districts.block_changed.connect(func(block: int, _state: Districts.State) -> void:
		_tape_block(block))
	pull.targets_changed.connect(func() -> void:
		for block in districts.block_count():
			_tape_block(block))
	(get_node("../Decrees") as Decrees).roof_moved.connect(_on_roof_moved)


func _process(_delta: float) -> void:
	if hand.pointed_part == _pointed:
		return
	_pointed = hand.pointed_part
	var index := districts.index_of(_pointed) if _pointed else -1
	var block := districts.block_of(index) if index >= 0 else -1
	if block == _under:
		return
	var before: Array[int] = [_under]
	before.append_array(_opens)
	_under = block
	_opens = _blocks_before(block)
	for changed: int in before + [block] + _opens:
		if changed >= 0:
			_tape_block(changed)


## The closed blocks that can be won now and lie on the shortest way to closed `block`, which can't.
func _blocks_before(block: int) -> Array[int]:
	var found: Array[int] = []
	if block < 0 or districts.state_of(block) != Districts.State.CLOSED or districts.borders_open(block):
		return found
	var seen: Array[int] = [block]
	var ring: Array[int] = [block]
	while found.is_empty() and not ring.is_empty():
		var next_ring: Array[int] = []
		for from in ring:
			for other: int in districts.city.plan.units[from].next:
				if seen.has(other) or districts.state_of(other) != Districts.State.CLOSED:
					continue
				seen.append(other)
				next_ring.append(other)
				if districts.borders_open(other):
					found.append(other)
		ring = next_ring
	return found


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
	strip.material = _unshaded(Color.WHITE, true)
	_borders.transform_format = MultiMesh.TRANSFORM_3D
	_borders.use_colors = true
	_borders.mesh = strip
	_first_dash = PackedInt32Array([0])
	for block in districts.block_count():
		for ring in _rings(block):
			for k in ring.size():
				_lay_dashes(ring[k], ring[(k + 1) % ring.size()])
		_first_dash.append(_dash_middle.size())
	_borders.instance_count = _dash_middle.size()
	var stripe := BoxMesh.new()
	stripe.size = Vector3(1.0, 0.05, 1.0)
	stripe.material = _unshaded(Color.WHITE, false)
	_stripes.transform_format = MultiMesh.TRANSFORM_3D
	_stripes.mesh = stripe
	_stripes.instance_count = _dash_middle.size() * STRIPES
	for block in districts.block_count():
		_tape_block(block)
	_add_instance(_borders)
	_add_instance(_stripes)


func _on_building_changed(index: int, _yours: bool) -> void:
	_tape_block(districts.block_of(index))
	_place_plate(index)


## The gold leaf on building `index`, `drop` metres under the roof it will have.
func _place_plate(index: int, drop := 0.0) -> void:
	if not districts.is_yours(index):
		for k in EDGES + 1:
			_roofs.set_instance_transform(index * (EDGES + 1) + k, _hidden)
		return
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


## The plate lies on the roof while new floors push it up.
func _on_roof_moved(building: Node3D, drop: float) -> void:
	var i := districts.index_of(building)
	if i >= 0 and districts.is_yours(i):
		_place_plate(i, drop)


## The ground round `block`: the outline of its buildings' walls grown by the margin and
## merged where they meet. It hugs the buildings, so a block on a bend doesn't draw a line
## across the street and through its neighbours (a hull did). One outline per group of
## buildings that touch; a block may have a few.
func _rings(block: int) -> Array[PackedVector2Array]:
	var merged: Array[PackedVector2Array] = []
	for shape in _footprints(block):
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


## The ground every building of `block` stands on, and its empty plot, grown by the yards that join them.
func _footprints(block: int) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for i in districts.block_members(block):
		var building := districts.buildings[i]
		var size := BuildingBox.size_of(building)
		out.append(_footprint(building.global_transform, Vector2(size.x, size.z)))
	if districts.has_plot(block):
		var unit := districts.city.plan.units[block]
		out.append(_footprint(Transform3D(Basis(Vector3.UP, -unit.plot_angle),
				Vector3(unit.plot.x, 0.0, unit.plot.y)), unit.plot_size))
	return out


func _footprint(where: Transform3D, size: Vector2) -> PackedVector2Array:
	var half := size / 2.0 + Vector2.ONE * S.unit_ring_join
	var out := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := where * Vector3(corner.x * half.x, 0.0, corner.y * half.y)
		out.append(Vector2(p.x, p.z))
	return out


## Room for the dashes along one side of a ring, from `a` to `b`.
func _lay_dashes(a: Vector2, b: Vector2) -> void:
	var count := maxi(roundi(a.distance_to(b) / (S.dash_length + S.dash_gap)), 1)
	for k in count:
		var mid := a.lerp(b, (k + 0.5) / count)
		_dash_middle.append(Vector3(mid.x, BORDER_LIFT, mid.y))
		_dash_turn.append(-(b - a).angle())
		_dash_room.append(a.distance_to(b) / count)


## The tape round `block` by how it stands.
func _tape_block(block: int) -> void:
	var first := _first_dash[block]
	var count := _first_dash[block + 1] - first
	var share := float(districts.block_held(block)) / districts.block_members(block).size()
	if districts.is_open(block) or districts.is_partly_yours(block):   # or lost, but for some houses
		for k in count:
			var length := _dash_room[first + k] - (0.0 if share >= 1.0 else S.dash_gap)
			_put(first + k, _dash_middle[first + k], length, S.border_width, 0.0,
					S.controlled_border_color, false)
		return
	var coming := districts.joined_in(block) > 0
	var coloured := roundi(count * share) if coming else 0
	var k := 0
	var n := 0
	while k < coloured:
		k += _lay_free(first + k, n, k + 1 < coloured)
		n += 1
	if _opens.has(block):
		for all in count:
			_put(first + all, _dash_middle[first + all], _dash_room[first + all], S.free_width, 0.0, S.opens_tape, false)
		return
	for rest in range(coloured, count):
		_lay_blank(first + rest, coming or block == _under or pull.targets.has(block))


## Coloured strip `n` of a free block from dash `k` on, over the next dash too where that one
## goes on straight and `may_join`; returns how many dashes it covers.
func _lay_free(k: int, n: int, may_join: bool) -> int:
	var tilt := deg_to_rad(S.free_tilt) * (1.0 if n % 2 == 0 else -1.0) * (0.4 + 0.3 * (n % 3))
	var twice := may_join and is_equal_approx(_dash_turn[k], _dash_turn[k + 1])
	var length := _dash_room[k]
	var middle := _dash_middle[k]
	if twice:
		length += _dash_room[k + 1]
		middle = (middle + _dash_middle[k + 1]) / 2.0
		_put(k + 1, middle, 0.0, 0.0, 0.0, S.blank_tape, false)
	_put(k, middle, length, S.free_width, tilt, S.free_color(n), n % 2 == 1)
	return 2 if twice else 1


func _lay_blank(k: int, on: bool) -> void:
	_put(k, _dash_middle[k], _dash_room[k] if on else 0.0, S.border_width, 0.0, S.blank_tape, false)


## Dash `k`: `length` metres of tape (0 takes it up) round `middle`, `wide` across, turned by
## `tilt`, with white stripes across it when `striped`.
func _put(k: int, middle: Vector3, length: float, wide: float, tilt: float, color: Color,
		striped: bool) -> void:
	var turn := Basis(Vector3.UP, _dash_turn[k] + tilt)
	_borders.set_instance_transform(k, _hidden if length <= 0.0 else Transform3D(
			turn * Basis.from_scale(Vector3(length, 1.0, wide)), middle))
	_borders.set_instance_color(k, color)
	for n in STRIPES:
		var at := middle + turn * Vector3(length * ((n + 0.5) / STRIPES - 0.5), 0.02, 0.0)
		_stripes.set_instance_transform(k * STRIPES + n, Transform3D(turn * Basis.from_scale(
				Vector3(length / STRIPES * 0.4, 1.0, wide)), at) if striped else _hidden)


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
