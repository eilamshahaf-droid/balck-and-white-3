class_name InspectorLooks
extends RefCounted
## What City Hall's people wear, made of a few shared shapes: the tie and the case (and eyes)
## all of them have, and what an inspector learned to put on (Inspector.Look): a white helmet a size too
## big, or a neighbour's hair and a moustache that fools nobody. They face +z.

const I: InspectorSettings = preload("res://data/inspectors.tres")
const F: FarewellSettings = preload("res://data/farewell.tres")
const CASE := Vector3(0.2, 0.5, 0.7)
const CASE_AT := Vector3(-0.45, 0.42, 0.05)
const LOCK := Vector3(0.22, 0.12, 0.12)
const TIE := Vector3(0.13, 0.46, 0.04)
const TIE_AT := Vector3(0.0, 1.24, 0.21)
const EYE := Vector3(0.06, 0.08, 0.03)
const EYE_AT := Vector3(0.09, 1.73, 0.19)
const HAIR := Vector3(0.43, 0.16, 0.43)
const HAIR_AT := Vector3(0.0, 1.86, -0.02)
## The helmet's rim, and the half ball on it.
const HELMET := Vector3(0.94, 0.05, 0.94)
const DOME := Vector3(0.38, 0.4, 0.4)
const HELMET_AT := Vector3(0.0, 1.78, 0.0)
const MOUSTACHE := Vector3(0.42, 0.14, 0.1)   # one side of it
const MOUSTACHE_AT := Vector3(0.0, 1.62, 0.24)

static var _paints := {}   # Color -> StandardMaterial3D
static var _half_ball: SphereMesh


static func paint(color: Color) -> StandardMaterial3D:
	if not _paints.has(color):
		var made := StandardMaterial3D.new()
		made.albedo_color = color
		_paints[color] = made
	return _paints[color]


static func box(on: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	return _part(on, SharedMeshes.box(Vector3.ONE), size, at, color)


## The brown case at his side.
static func give_case(to: Node3D) -> void:
	box(to, CASE, CASE_AT, F.case_color)
	box(to, LOCK, CASE_AT + Vector3(0.0, 0.08, 0.0), I.lock_color)


static func give_tie(to: Node3D) -> void:
	box(to, TIE, TIE_AT, I.tie_color)


static func give_eyes(to: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		box(to, EYE, EYE_AT * Vector3(side, 1.0, 1.0), I.moustache_color)


## White, with a stripe; what is under "Dent" shows once he fell on it.
static func helmet() -> Node3D:
	var out := Node3D.new()
	if _half_ball == null:
		_half_ball = SphereMesh.new()
		_half_ball.radius = 1.0
		_half_ball.height = 1.0
		_half_ball.is_hemisphere = true
		_half_ball.radial_segments = 16
		_half_ball.rings = 6
	_part(out, SharedMeshes.cylinder(0.5, 0.5, 1.0), HELMET, Vector3.ZERO, I.helmet_color)
	_part(out, _half_ball, DOME, Vector3.ZERO, I.helmet_color)
	_part(out, _half_ball, DOME * Vector3(0.32, 1.09, 1.09), Vector3.ZERO, I.tie_color)
	var dent := Node3D.new()
	dent.name = "Dent"
	dent.visible = false
	out.add_child(dent)
	for k in 3:
		box(dent, Vector3(0.03, 0.17, 0.03), Vector3(0.29 + 0.03 * (k % 2), 0.27 - 0.09 * k, 0.12), I.moustache_color) \
				.rotation.z = 0.9 if k % 2 == 0 else -0.5
	return out


static func moustache() -> Node3D:
	var out := Node3D.new()
	for side: float in [-1.0, 1.0]:
		box(out, MOUSTACHE, Vector3(side * 0.17, -0.02, 0.0), I.moustache_color).rotation.z = side * -0.45
		box(out, MOUSTACHE * Vector3(0.45, 0.7, 1.0), Vector3(side * 0.38, -0.02, 0.0), I.moustache_color) \
				.rotation.z = side * 0.9
	return out


static func _part(on: Node3D, mesh: Mesh, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint(color)
	part.scale = size
	part.position = at
	on.add_child(part)
	return part
