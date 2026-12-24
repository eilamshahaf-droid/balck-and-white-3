class_name SillEyes
extends Node
## The cameras under the windows (Sills) are dolls' eyes: when an inspector comes past a house, or flies past it,
## all of its eyes turn after him, and look ahead again when he is gone. Without a sound or a word.

@export var sills: Sills
@export var things: SillThings
@export var inspectors: Inspectors


## What one house looks at.
class Look:
	var at := Vector3.ZERO     # in the world
	var far := 0.0             # how far they turned to it, 0 to 1
	var windows: Array[Vector2i] = []


var _houses: Dictionary[int, Look] = {}   # building index -> Look, only those with a camera

@onready var _s := sills.settings
@onready var _kind := _s.kind(&"cameras")


func _ready() -> void:
	sills.turned.connect(func(index: int, _window: Vector2i, _to: SillKind) -> void: _count(index))
	sills.reset.connect(_count)
	set_physics_process(false)


func _count(index: int) -> void:
	var windows := sills.windows_of(index).filter(func(w: Vector2i) -> bool: return sills.kind_at(index, w) == _kind)
	if windows.is_empty():
		_houses.erase(index)
	else:
		if not _houses.has(index):
			_houses[index] = Look.new()
		_houses[index].windows.assign(windows)
	set_physics_process(not _houses.is_empty())


func _physics_process(delta: float) -> void:
	for index in _houses:
		var look := _houses[index]
		var who := _passing(sills.districts.buildings[index])
		if who == null and look.far <= 0.0:
			continue
		if who:
			look.at = who.global_position if look.far <= 0.0 else look.at.lerp(who.global_position, 1.0 - exp(-delta / _s.eyes_turn * 4.0))
		look.far = move_toward(look.far, 1.0 if who else 0.0, delta / _s.eyes_turn)
		_turn(index, look)


## The nearest inspector before the front of `building`.
func _passing(building: Node3D) -> Inspector:
	var best: Inspector = null
	var least := _s.eyes_see
	for who in inspectors.out:
		var away := building.global_position.distance_to(who.global_position)
		if away > least * 3.0 or not who.is_inside_tree():
			continue
		var box := BuildingBox.size_of(building)
		var at := building.to_local(who.global_position)
		away = Vector2(maxf(absf(at.x) - box.x / 2.0, 0.0), -at.z - box.z / 2.0).length()
		if at.z < -box.z / 2.0 and away < least:
			least = away
			best = who
	return best


func _turn(index: int, look: Look) -> void:
	var building := sills.districts.buildings[index]
	var at := building.to_local(look.at)
	var far := smoothstep(0.0, 1.0, look.far)
	var side := deg_to_rad(_s.eyes_side)
	var down := deg_to_rad(_s.eyes_down)
	for window in look.windows:
		var way := sills.place(index, window).affine_inverse() * at - _s.eyes_round
		var yaw := clampf(atan2(way.x, maxf(way.z, 0.01)), -side, side)
		var pitch := clampf(atan2(-way.y, Vector2(way.x, way.z).length()), -down, down)
		things.turn(index, window, Basis.from_euler(Vector3(pitch * far, yaw * far, 0.0)))
