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
		var neighbour := Neighbour.new(S.asker_height * (1.0 if k == 0 else S.asker_smaller), shirts[k],
				tenant != null and tenant.hats)
		neighbour.position.x = beside
		if k == 0:
			_arms.append_array(neighbour.raise_arms())
		who.add_child(neighbour)
	set_process(true)
