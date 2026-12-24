class_name Askers
extends Node3D
## The neighbour on the roof of every house in a free block that asked you to plan it
## (Districts.house_asked): in the shirt, and the number, of whoever lives there (HouseTenant).
## NeedFlags draws the sign over that neighbour's head; once a room stands in the house the sign
## is gone, and the neighbour goes on waving.

const S: DistrictSettings = preload("res://data/districts.tres")

@export var districts: Districts
@export var decrees: Decrees
@export var rooms: Rooms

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
	var tenant := rooms.tenant_of(index)
	var shirts: Array[Color] = [S.asker_shirt]
	if tenant and not tenant.shirts.is_empty():
		shirts = tenant.shirts
	for k in shirts.size():
		# The first in the middle holds the sign, the others stand to the left and right.
		var beside := 0.0 if k == 0 else S.asker_apart * (1.0 if k % 2 == 1 else -1.0)
		_stand(who, beside, S.asker_height * (1.0 if k == 0 else S.asker_smaller), shirts[k], k == 0,
				tenant != null and tenant.hats)
	set_process(true)


## Somebody `high` metres tall on the roof, `arms_up` with the sign.
func _stand(on: Node3D, beside: float, high: float, shirt_color: Color, arms_up: bool, hat: bool) -> void:
	var who := Node3D.new()
	who.position.x = beside
	on.add_child(who)
	var shirt := _paint(shirt_color)
	var skin := _paint(S.asker_skin)
	_part(who, SharedMeshes.cylinder(high * 0.13, high * 0.19, high * 0.7), shirt, Vector3.UP * high * 0.35)
	_part(who, SharedMeshes.unit_sphere(), skin, Vector3.UP * high * 0.85).scale = Vector3.ONE * high * 0.16
	if hat:
		var felt := _paint(S.asker_hat)
		_part(who, SharedMeshes.cylinder(high * 0.23, high * 0.23, high * 0.03), felt, Vector3.UP * high * 0.96)
		_part(who, SharedMeshes.cylinder(high * 0.15, high * 0.14, high * 0.2), felt, Vector3.UP * high * 1.06)
	if not arms_up:
		return
	for side: float in [1.0, -1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * high * 0.12, high * 0.62, 0.0)
		who.add_child(shoulder)
		_part(shoulder, SharedMeshes.cylinder(high * 0.045, high * 0.045, high * 0.36), shirt, Vector3.UP * high * 0.18)
		_part(shoulder, SharedMeshes.unit_sphere(), skin, Vector3.UP * high * 0.38).scale = Vector3.ONE * high * 0.06
		_arms.append(shoulder)


func _paint(color: Color) -> StandardMaterial3D:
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
