class_name Taxi
extends RigidBody3D
## A yellow cab. Can be picked up and thrown; a tap sets off its alarm, which
## makes people nearby turn to look.

const ALARM_TIME := 3.0
const ALARM_RADIUS := 20.0
const ALARM_LIGHT := 4.0

## The bulbs' two materials, shared by every cab: light -> StandardMaterial3D.
static var _bulbs := {}

## How high its roof is over the street.
var high := 0.0

var _lights: Array[BatchedMesh] = []
var _lit := false
var _alarm := 0.0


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
