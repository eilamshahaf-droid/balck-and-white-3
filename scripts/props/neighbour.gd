class_name Neighbour
extends Node3D
## Somebody of the street, large enough to be seen from the god's place: whoever asks you in from a roof
## (Askers), and whoever carries a house (Carriers). Feet at the origin, facing local -z.

const S: DistrictSettings = preload("res://data/districts.tres")

var _high := 1.0
var _shirt: StandardMaterial3D
var _skin: StandardMaterial3D


## `high` metres tall.
func _init(high: float, shirt: Color, hat := false) -> void:
	_high = high
	_shirt = _paint(shirt)
	_skin = _paint(S.asker_skin)
	_part(self, SharedMeshes.cylinder(high * 0.13, high * 0.19, high * 0.7), _shirt, Vector3.UP * high * 0.35)
	_part(self, SharedMeshes.unit_sphere(), _skin, Vector3.UP * high * 0.85).scale = Vector3.ONE * high * 0.16
	if hat:
		var felt := _paint(S.asker_hat)
		_part(self, SharedMeshes.cylinder(high * 0.23, high * 0.23, high * 0.03), felt, Vector3.UP * high * 0.96)
		_part(self, SharedMeshes.cylinder(high * 0.15, high * 0.14, high * 0.2), felt, Vector3.UP * high * 1.06)


## Both arms go up; they are the two shoulders, to wave with.
func raise_arms() -> Array[Node3D]:
	var arms: Array[Node3D] = []
	for side: float in [1.0, -1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * _high * 0.12, _high * 0.62, 0.0)
		add_child(shoulder)
		_part(shoulder, SharedMeshes.cylinder(_high * 0.045, _high * 0.045, _high * 0.36), _shirt, Vector3.UP * _high * 0.18)
		_part(shoulder, SharedMeshes.unit_sphere(), _skin, Vector3.UP * _high * 0.38).scale = Vector3.ONE * _high * 0.06
		arms.append(shoulder)
	return arms


## Something in the hands, over the head.
func hold(thing: Node3D) -> void:
	thing.position = Vector3.UP * _high * 1.06
	add_child(thing)


static func _paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	return paint


func _part(to: Node3D, mesh: Mesh, paint: Material, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint
	part.position = at
	to.add_child(part)
	return part
