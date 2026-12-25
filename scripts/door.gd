class_name Door
extends Node3D
## A building's street door. Knocking on it with the hand swings it open for a moment.
## Local +Z faces the street; the door swings inward.

const SIZE := Vector3(1.4, 2.4, 0.12)
const OPEN_ANGLE := 1.6
const OPEN_TIME := 2.5
const SPEED := 6.0

var _hinge := Node3D.new()
var _leaf: BatchedMesh
var _open_timer := 0.0
var _stands := 0.0   # how far it stands open by itself


func build(mat: Material) -> void:
	add_to_group("doors")
	add_child(_hinge)
	_hang(mat)
	set_physics_process(false)


## It has another colour from now on, and a frame `wide` metres round it; with `stripes` across it, each `high`, in the colour
## of that.
func paint(mat: Material, frame: Material, wide: float, stripes := 0, high := 0.0) -> void:
	_leaf.queue_free()   # which batch draws it follows from its material
	_hang(mat)
	for side in [-1, 0, 1]:
		var bar := BatchedMesh.new()
		bar.mesh = SharedMeshes.box(Vector3(wide, SIZE.y, SIZE.z * 2.0) if side else Vector3(SIZE.x + wide * 2.0, wide, SIZE.z * 2.0))
		bar.material_override = frame
		bar.position = Vector3(SIZE.x / 2.0 + side * (SIZE.x + wide) / 2.0, SIZE.y / 2.0 if side else SIZE.y + wide / 2.0, 0.0)
		add_child(bar)
	for k in stripes:
		var stripe := BatchedMesh.new()
		stripe.mesh = SharedMeshes.box(Vector3(SIZE.x, high, SIZE.z * 1.4))
		stripe.material_override = frame
		stripe.position = Vector3(SIZE.x / 2.0, SIZE.y * (k + 0.5) / stripes, 0.0)
		_hinge.add_child(stripe)


func _hang(mat: Material) -> void:
	_leaf = BatchedMesh.new()
	_leaf.mesh = SharedMeshes.box(SIZE)
	_leaf.material_override = mat
	_leaf.position = Vector3(SIZE.x / 2.0, SIZE.y / 2.0, 0)   # hinge on the left edge
	_hinge.add_child(_leaf)


## Stay open so far, in radians; 0 shuts it.
func stand(angle: float) -> void:
	_stands = angle
	set_physics_process(true)


func knock() -> void:
	_open_timer = OPEN_TIME
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_open_timer -= delta
	var goal := OPEN_ANGLE if _open_timer > 0.0 else _stands
	_hinge.rotation.y = lerpf(_hinge.rotation.y, goal, 1.0 - exp(-SPEED * delta))
	if _open_timer <= 0.0 and absf(_hinge.rotation.y - _stands) < 0.01:
		_hinge.rotation.y = _stands
		set_physics_process(false)
