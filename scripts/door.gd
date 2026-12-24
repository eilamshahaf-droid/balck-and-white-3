class_name Door
extends Node3D
## A building's street door. Knocking on it with the hand swings it open for a moment.
## Local +Z faces the street; the door swings inward.

const OPEN_ANGLE := 1.6
const OPEN_TIME := 2.5
const SPEED := 6.0

var _hinge := Node3D.new()
var _open_timer := 0.0
var _stands := 0.0   # how far it stands open by itself


func build(mat: Material) -> void:
	add_to_group("doors")
	add_child(_hinge)
	var leaf := BatchedMesh.new()
	leaf.mesh = SharedMeshes.box(Vector3(1.4, 2.4, 0.12))
	leaf.material_override = mat
	leaf.position = Vector3(0.7, 1.2, 0)   # hinge on the left edge
	_hinge.add_child(leaf)
	set_physics_process(false)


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
