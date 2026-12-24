class_name InspectorTrails
extends Node3D
## The way of every inspector out, as red dots on the streets from where he stands to
## the door he is after, and that of the clerk who appeals, as pale footprints with an arrow at
## the door. One who passes for a neighbour has none. They lie in the city, so buildings hide them. The dots are laid from the door back,
## and those he has walked over are simply not drawn.

const I: InspectorSettings = preload("res://data/inspectors.tres")
const A: AppealSettings = preload("res://data/appeals.tres")
const SIDES := 10
const TICK := 0.1

@export var inspectors: Inspectors
@export var appeals: Appeals

var _trails := {}   # inspector -> MultiMeshInstance3D
var _dot := CylinderMesh.new()
var _foot := CylinderMesh.new()
var _arrow := PrismMesh.new()
var _timer := 0.0


func _ready() -> void:
	_shape(_dot, I.trail_dot)
	_shape(_foot, 1.0)
	_dot.material = _paint(I.trail_color)
	_foot.material = _paint(A.step_color)
	_arrow.size = Vector3(A.arrow_size, A.arrow_size, 0.04)
	_arrow.material = _foot.material
	inspectors.sent.connect(func(inspector: Inspector, _from: Node3D) -> void:
		if inspector.look != Inspector.Look.NEIGHBOUR:
			_follow(inspector))
	appeals.started.connect(func(clerk: Clerk, _from: Node3D, _to: Node3D) -> void: _follow(clerk))
	set_process(false)


func _follow(walker: Inspector) -> void:
	walker.set_out.connect(_lay.bind(walker))
	_lay(walker)


func _shape(mesh: CylinderMesh, wide: float) -> void:
	mesh.top_radius = wide / 2.0
	mesh.bottom_radius = wide / 2.0
	mesh.height = 0.02
	mesh.radial_segments = SIDES
	mesh.rings = 1


func _paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	return paint


## Lay the dots of the way `inspector` has ahead of him.
func _lay(inspector: Inspector) -> void:
	var trail: MultiMeshInstance3D = _trails.get(inspector)
	if trail == null:
		trail = MultiMeshInstance3D.new()
		trail.add_to_group(&"no_toon")
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(trail)
		_trails[inspector] = trail
	var steps := inspector is Clerk
	var apart := A.step_apart if steps else I.trail_step
	var spots: Array[Transform3D] = []
	var way := inspector.route_left()
	var ahead := 0.0
	for i in range(way.size() - 1, -1, -1):
		var from := way[i]
		var to := way[i - 1] if i > 0 else inspector.global_position
		to.y = 0.0
		var length := from.distance_to(to)
		while ahead < length:
			var spot := Transform3D(Basis.IDENTITY, from.lerp(to, ahead / length) + Vector3.UP * I.trail_lift)
			spots.append(_step(spot, from - to, spots.size()) if steps else spot)
			ahead += apart
		ahead -= length
	if steps and not way.is_empty() and trail.get_child_count() == 0:
		trail.add_child(_arrow_at(way[-1], inspector.building))
	var dots := MultiMesh.new()
	dots.transform_format = MultiMesh.TRANSFORM_3D
	dots.mesh = _foot if steps else _dot
	dots.instance_count = spots.size()
	for i in spots.size():
		dots.set_instance_transform(i, spots[i])
	trail.multimesh = dots
	set_process(true)


## Footprint `n` at `spot`, of somebody who walks the way `ahead`: left, right, left.
func _step(spot: Transform3D, ahead: Vector3, n: int) -> Transform3D:
	var turn := Basis(Vector3.UP, atan2(ahead.x, ahead.z))
	var side := Vector3.RIGHT * A.step_aside * (1.0 if n % 2 == 0 else -1.0)
	return Transform3D(turn * Basis.from_scale(Vector3(A.step_size.x, 1.0, A.step_size.y)),
			spot.origin + turn * side)


## The arrow on the pavement that points at the door of `building`, from `door` on.
func _arrow_at(door: Vector3, building: Node3D) -> MeshInstance3D:
	var arrow := MeshInstance3D.new()
	arrow.mesh = _arrow
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrow.add_to_group(&"no_toon")
	# It lies flat with its point to the wall, which is the building's local +z from the street.
	arrow.basis = Basis(Vector3.UP, building.global_rotation.y) * Basis(Vector3.RIGHT, PI / 2.0)
	arrow.position = door + Vector3.UP * I.trail_lift
	return arrow


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = TICK
	for inspector: Variant in _trails.keys():
		var trail: MultiMeshInstance3D = _trails[inspector]
		if not is_instance_valid(inspector) or not inspectors.out.has(inspector) and inspector != appeals.clerk:
			_trails.erase(inspector)
			trail.queue_free()
			continue
		var walker: Inspector = inspector
		var apart := A.step_apart if walker is Clerk else I.trail_step
		trail.visible = walker.is_walking() or walker is Clerk and (walker as Clerk).is_reading()
		var left := ceili(walker.seconds_away() * I.speed / apart)
		trail.multimesh.visible_instance_count = mini(left, trail.multimesh.instance_count)
	set_process(not _trails.is_empty())
