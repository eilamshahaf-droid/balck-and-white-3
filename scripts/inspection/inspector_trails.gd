class_name InspectorTrails
extends Node3D
## The way of every inspector out, as red dots on the streets from where he stands to
## the door he is after. They lie in the city, so buildings hide them. The dots are
## laid from the door back, and those he has walked over are simply not drawn.

const I: InspectorSettings = preload("res://data/inspectors.tres")
const SIDES := 10
const TICK := 0.1

@export var inspectors: Inspectors

var _trails := {}   # inspector -> MultiMeshInstance3D
var _dot := CylinderMesh.new()
var _timer := 0.0


func _ready() -> void:
	_dot.top_radius = I.trail_dot / 2.0
	_dot.bottom_radius = I.trail_dot / 2.0
	_dot.height = 0.02
	_dot.radial_segments = SIDES
	_dot.rings = 1
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = I.trail_color
	_dot.material = paint
	inspectors.sent.connect(func(inspector: Inspector, _from: Node3D) -> void:
		inspector.set_out.connect(_lay.bind(inspector))
		_lay(inspector))
	set_process(false)


## Lay the dots of the way `inspector` has ahead of him.
func _lay(inspector: Inspector) -> void:
	var trail: MultiMeshInstance3D = _trails.get(inspector)
	if trail == null:
		trail = MultiMeshInstance3D.new()
		trail.add_to_group(&"no_toon")
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(trail)
		_trails[inspector] = trail
	var spots := PackedVector3Array()
	var way := inspector.route_left()
	var ahead := 0.0
	for i in range(way.size() - 1, -1, -1):
		var from := way[i]
		var to := way[i - 1] if i > 0 else inspector.global_position
		to.y = 0.0
		var length := from.distance_to(to)
		while ahead < length:
			spots.append(from.lerp(to, ahead / length))
			ahead += I.trail_step
		ahead -= length
	var dots := MultiMesh.new()
	dots.transform_format = MultiMesh.TRANSFORM_3D
	dots.mesh = _dot
	dots.instance_count = spots.size()
	for i in spots.size():
		dots.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i] + Vector3.UP * I.trail_lift))
	trail.multimesh = dots
	set_process(true)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = TICK
	for inspector: Variant in _trails.keys():
		var trail: MultiMeshInstance3D = _trails[inspector]
		if not is_instance_valid(inspector) or not inspectors.out.has(inspector):
			_trails.erase(inspector)
			trail.queue_free()
			continue
		var walker: Inspector = inspector
		trail.visible = walker.is_walking()
		var left := ceili(walker.seconds_away() * I.speed / I.trail_step)
		trail.multimesh.visible_instance_count = mini(left, trail.multimesh.instance_count)
	set_process(not _trails.is_empty())
