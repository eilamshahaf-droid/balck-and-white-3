class_name Askers
extends Node3D
## The neighbour on the roof of every house in a free block that asked you to plan it
## (Districts.house_asked). NeedFlags writes the sign over that neighbour's head; once a room
## stands in the house the sign is gone, and the neighbour goes on waving.

const S: DistrictSettings = preload("res://data/districts.tres")

@export var districts: Districts
@export var decrees: Decrees

var _people: Dictionary[int, Node3D] = {}   # building index -> who stands on its roof
var _arms: Array[Node3D] = []
var _clock := 0.0


func _ready() -> void:
	districts.house_asked.connect(_climb)
	districts.building_lost.connect(func(index: int) -> void:
		if _people.has(index):
			_people[index].visible = false)
	districts.building_joined.connect(func(index: int) -> void:
		if districts.asks(index):
			_climb(index))
	decrees.roof_moved.connect(func(building: Node3D, drop: float) -> void:
		var index := districts.index_of(building)
		if _people.has(index):
			_people[index].position = _feet_on(building) + Vector3.DOWN * drop)
	set_process(false)


func _process(delta: float) -> void:
	_clock += delta
	for k in _arms.size():
		var side := 1.0 if k % 2 == 0 else -1.0
		_arms[k].rotation.z = side * deg_to_rad(S.asker_arm + S.asker_wave
				* sin(_clock * TAU * S.asker_waves + (0.0 if side > 0.0 else 0.6)))


## A little over the head of the neighbour on the roof of `building`, where the sign stands.
static func head_on(building: Node3D) -> Vector3:
	return _feet_on(building) + Vector3.UP * S.asker_height * 1.25


## The front of the roof, clear of the pennant in its middle.
static func _feet_on(building: Node3D) -> Vector3:
	var half := BuildingBox.size_of(building) / 2.0
	return building.to_global(Vector3(0.0, half.y + S.asker_lift, -half.z * S.asker_front))


func _climb(index: int) -> void:
	if _people.has(index):
		_people[index].visible = true
		return
	var who := Node3D.new()
	add_child(who)
	who.position = _feet_on(districts.buildings[index])
	who.rotation.y = districts.buildings[index].global_rotation.y
	_people[index] = who
	var high := S.asker_height
	var shirt := StandardMaterial3D.new()
	shirt.albedo_color = S.asker_shirt
	var skin := StandardMaterial3D.new()
	skin.albedo_color = S.asker_skin
	_part(who, SharedMeshes.cylinder(high * 0.13, high * 0.19, high * 0.7), shirt, Vector3.UP * high * 0.35)
	_part(who, SharedMeshes.unit_sphere(), skin, Vector3.UP * high * 0.85).scale = Vector3.ONE * high * 0.16
	for side: float in [1.0, -1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * high * 0.12, high * 0.62, 0.0)
		who.add_child(shoulder)
		_part(shoulder, SharedMeshes.cylinder(high * 0.045, high * 0.045, high * 0.36), shirt, Vector3.UP * high * 0.18)
		_part(shoulder, SharedMeshes.unit_sphere(), skin, Vector3.UP * high * 0.38).scale = Vector3.ONE * high * 0.06
		_arms.append(shoulder)
	set_process(true)


func _part(to: Node3D, mesh: Mesh, paint: Material, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint
	part.position = at
	to.add_child(part)
	return part
