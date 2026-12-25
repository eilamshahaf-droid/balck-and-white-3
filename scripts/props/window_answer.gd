class_name WindowAnswer
extends Node3D
## A window of a house goes up and somebody looks out and waves (WindowAnswers). It is on a wall the
## player sees, larger from far away, and shuts by itself. Its z points out of the wall, its origin is
## the middle of the window.

const S: KnockSettings = preload("res://data/knock.tres")
const BAR := 0.09        # the frame's bars, of the window's height
const THICK := 0.12
const WAIST := 0.45      # of somebody's height

static var _light: StandardMaterial3D
static var _white: StandardMaterial3D

var _clock := 0.0
var _wide := 1.0
var _sash := Node3D.new()   # the half that goes up
var _waist := Node3D.new()  # of whoever looks out: on the sill
var _arm: Node3D


## Open one on `building`, or null where there is nobody to see it.
static func open(building: Node3D) -> WindowAnswer:
	var camera := building.get_viewport().get_camera_3d()
	if camera == null:
		return null
	var size := BuildingBox.size_of(building)
	var out := _best_wall(building, size, camera)
	var one := WindowAnswer.new()
	building.get_parent().add_child(one)
	var wide := size.x if out.x == 0.0 else size.z
	var large := clampf(camera.global_position.distance_to(building.global_position) / S.distance, 1.0, S.largest)
	var high := minf(S.high * large, minf(wide * S.wall_share / S.shape, size.y * S.wall_share))
	var at := _spot(building, size, out, wide, high)
	one.global_transform = Transform3D(building.global_basis * Basis.looking_at(-out), building.to_global(at))
	one._make(Vector2(high * S.shape, high), building.get_index())
	return one


## Out of the wall of `building` that the player sees the most of.
static func _best_wall(building: Node3D, size: Vector3, camera: Camera3D) -> Vector3:
	var to_camera := (camera.global_position - building.global_position) * building.global_basis
	var x := (absf(to_camera.x) - size.x / 2.0) * size.z
	var z := (absf(to_camera.z) - size.z / 2.0) * size.x
	return Vector3(signf(to_camera.x), 0.0, 0.0) if x > z else Vector3(0.0, 0.0, signf(to_camera.z))


## Where on that wall: up, and as far as can be from the glove, which would hide it.
static func _spot(building: Node3D, size: Vector3, out: Vector3, wide: float, high: float) -> Vector3:
	var camera := building.get_viewport().get_camera_3d()
	var glove := building.get_viewport().get_mouse_position()
	var along := out.cross(Vector3.UP)
	var room := maxf(wide * 0.5 - high * S.shape * 0.5 - S.from_edge, 0.0)
	var y := clampf(size.y * (S.up - 0.5), 0.0, size.y / 2.0 - high * 0.5 - S.from_edge)
	var best := Vector3.ZERO
	var farthest := -1.0
	for side: float in [-1.0, 0.0, 1.0]:
		var spot := out * (size.x if out.z == 0.0 else size.z) / 2.0 + along * room * side + Vector3.UP * y
		var far := camera.unproject_position(building.to_global(spot)).distance_to(glove)
		if far > farthest + 1.0:
			farthest = far
			best = spot
	return best


func _make(size: Vector2, k: int) -> void:
	if _light == null:
		_light = StandardMaterial3D.new()
		_light.albedo_color = S.light
		_light.emission_enabled = true
		_light.emission = S.light
		_light.emission_energy_multiplier = S.glow
		_white = StandardMaterial3D.new()
		_white.albedo_color = S.frame
	_wide = size.x
	var bar := size.y * BAR
	_part(self, Vector3(size.x, size.y, 0.06), Vector3.ZERO, _light)
	for side: float in [-1.0, 1.0]:
		_part(self, Vector3(bar, size.y + bar, THICK), Vector3(side * size.x / 2.0, 0.0, 0.03), _white)
	_part(self, Vector3(size.x + bar * 3.0, bar * 1.3, THICK * 2.5), Vector3(0.0, -size.y / 2.0, 0.1), _white)
	_part(self, Vector3(size.x + bar, bar, THICK), Vector3(0.0, size.y / 2.0, 0.03), _white)
	add_child(_sash)
	for y: float in [-0.5, 0.0]:
		_part(_sash, Vector3(size.x, bar, THICK), Vector3(0.0, y * size.y, 0.06), _white)
	var tall := size.y * S.tall
	var who := Neighbour.new(tall, S.shirt(k))
	who.position = Vector3.DOWN * tall * WAIST
	_arm = who.raise_arms()[0]
	_waist.position = Vector3(0.0, -size.y / 2.0, 0.0)
	_waist.add_child(who)
	add_child(_waist)
	_process(0.0)


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= S.stays:
		queue_free()
		return
	var out := smoothstep(0.0, S.moves, _clock) * (1.0 - smoothstep(S.stays - S.moves, S.stays, _clock))
	_sash.position.y = out * _wide * 0.65
	_waist.rotation.x = lerpf(-0.6, S.leans, out)   # the legs go back into the wall as the head comes out of it
	_waist.visible = out > 0.1
	_arm.rotation.z = -0.5 + sin(_clock * TAU * S.waves / S.stays * 2.0) * S.wave_angle


func _part(to: Node3D, size: Vector3, at: Vector3, paint: Material) -> void:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	part.mesh = box
	part.material_override = paint
	part.position = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(part)
