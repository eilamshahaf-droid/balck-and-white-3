class_name Taxi
extends RigidBody3D
## A yellow cab. Can be picked up and thrown; a tap sets off its alarm, which
## makes people nearby turn to look. Parked it is a thing like others; hailed (Cabs) it drives.

## It came to the end of its way.
signal arrived

const ALARM_TIME := 3.0
const ALARM_RADIUS := 20.0
const ALARM_LIGHT := 4.0
const LAYER := 4   # props
const CAB_GAINS := 14.0   # metres a second, each second
const CAB_TURNS := 9.0

## The bulbs' two materials, shared by every cab: light -> StandardMaterial3D.
static var _bulbs := {}

## How high its roof is over the street.
var high := 0.0

var _lights: Array[BatchedMesh] = []
var _lit := false
var _alarm := 0.0
var _way: Array[Vector3] = []   # the corners it still drives past
var _speed := 0.0
var _goes := 0.0                # and how fast it does at most
var _parks := false


func build(kind: PropKind) -> void:
	add_to_group("god_grabbable")
	mass = kind.mass
	set_meta("surface", kind.surface)
	var model := PropModel.of(kind)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = model.size
	shape.shape = box
	add_child(shape)
	var mesh := BatchedMesh.new()
	mesh.mesh = model.mesh
	mesh.material_override = model.material
	high = model.size.y
	mesh.transform = Transform3D(Basis.IDENTITY, Vector3.DOWN * model.size.y / 2.0) * model.offset
	add_child(mesh)

	# Head and tail lights at the four corners of the bumpers.
	for x: float in [-0.32, 0.32]:
		for z: float in [-0.5, 0.5]:
			var light := BatchedMesh.new()
			light.mesh = SharedMeshes.box(Vector3(0.4, 0.25, 0.05))
			light.material_override = _bulb(0.0)
			var end := z * model.size.z + signf(z) * 0.03
			light.position = Vector3(x * model.size.x, -0.15 * model.size.y, end)
			add_child(light)
			_lights.append(light)
	set_process(false)
	set_physics_process(false)


## Does it stand on its wheels with nobody in it.
func is_parked() -> bool:
	return _way.is_empty() and not freeze and gravity_scale == 1.0 and linear_velocity.length() < 0.5 \
			and global_basis.y.y > 0.95 and absf(global_position.y - high / 2.0) < 0.3


func is_driving() -> bool:
	return not _way.is_empty()


## Along `way`, no faster than `speed` metres a second; at its end it parks, or stands there for whoever gets in or out.
func drive(way: Array[Vector3], speed: float, parks: bool) -> void:
	_way = way.duplicate()
	_goes = speed
	_parks = parks
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	_hold(false)
	set_physics_process(true)


## On its way nobody lifts it, and it shoves nothing aside.
func _hold(may: bool) -> void:
	collision_layer = LAYER if may else 0
	if may:
		add_to_group("god_grabbable")
	else:
		remove_from_group("god_grabbable")


## Metres it still has to drive.
func metres_left() -> float:
	var metres := 0.0
	var from := global_position
	for p in _way:
		metres += Vector2(p.x - from.x, p.z - from.z).length()
		from = p
	return metres


func _physics_process(delta: float) -> void:
	if _way.is_empty():
		set_physics_process(false)
		return
	_speed = minf(move_toward(_speed, _goes, CAB_GAINS * delta), sqrt(2.0 * CAB_GAINS * metres_left()) + 0.5)
	var step := _speed * delta
	while step > 0.0 and not _way.is_empty():
		var to := Vector3(_way[0].x, high / 2.0, _way[0].z)
		var there := global_position.distance_to(to)
		var dir := to - global_position
		if Vector2(dir.x, dir.z).length() > 0.05:
			rotation = Vector3(0.0, lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-CAB_TURNS * delta)), 0.0)
		global_position = global_position.move_toward(to, step)
		if there <= step:
			_way.pop_front()
		step -= there
	if _way.is_empty():
		_speed = 0.0
		if _parks:
			freeze = false
			_hold(true)
		arrived.emit()


## Tapped by the hand: the alarm goes off.
func on_tapped(_from: Vector3) -> void:
	_alarm = ALARM_TIME
	for light in _lights:
		light.stand_out(true, BatchedMesh.Why.MATERIAL)
	set_process(true)
	for c in get_tree().get_nodes_in_group("citizens"):
		if c.global_position.distance_to(global_position) < ALARM_RADIUS:
			c.notice(global_position)


func _process(delta: float) -> void:
	_alarm -= delta
	var on := _alarm > 0.0 and fmod(_alarm, 0.4) > 0.2
	if on != _lit:
		_lit = on
		for light in _lights:
			light.material_override = _bulb(ALARM_LIGHT if on else 0.0)
	if _alarm <= 0.0:
		set_process(false)
		for light in _lights:
			light.stand_out(false, BatchedMesh.Why.MATERIAL)


static func _bulb(light: float) -> StandardMaterial3D:
	if not _bulbs.has(light):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.9, 0.9, 0.8)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.85, 0.4)
		m.emission_energy_multiplier = light
		_bulbs[light] = m
	return _bulbs[light]
