class_name CellarMan
extends Node3D
## Where the man with the favour (Favour) is in the city: at the cellar hatch on the pavement beside the
## headquarters' door, or at the door where the hand set him down. FavourPapers draws him there, and on the hand,
## which has a glove of paper for him. While he is out the town goes pale but for the blocks he can go to (PaleTown).

const S: FavourSettings = preload("res://data/favour.tres")
const Sfx := preload("res://scripts/sfx.gd")
const PROPS := 4      # their physics layer

@export var favour: Favour
@export var districts: Districts
@export var hand: GodHand

var _pale := PaleTown.new()


func _ready() -> void:
	add_child(_pale)
	favour.changed.connect(_on_changed)
	favour.came.connect(func() -> void: Sfx.play(get_tree(), global_position, &"hatch_open"))


func _on_changed() -> void:
	var on_hand := favour.state == Favour.State.CARRIED
	hand.carried = self if on_hand else null
	hand.carried_foot = Vector2(0.0, S.man_least) if on_hand else Vector2.ZERO   # one aims with his feet
	hand.visible = not on_hand
	if favour.is_waiting():
		global_position = _find_hatch(districts.start_building())
	elif on_hand:
		_pale.show_only(_houses())
	elif favour.state == Favour.State.WORKING:
		global_position = BuildingBox.door_of(favour.office)
		Sfx.play(get_tree(), global_position, &"set_down")
	if not favour.is_out():
		_pale.fade_out()


## Beside the door, on the side where nothing stands about.
func _find_hatch(home: Node3D) -> Vector3:
	var along := minf(S.hatch_along, BuildingBox.size_of(home).x / 2.0 - S.hatch_room.x / 2.0)
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = BoxShape3D.new()
	(room.shape as BoxShape3D).size = S.hatch_room
	room.collision_mask = PROPS
	for share: float in [1.0, -1.0, 0.6, -0.6]:
		room.transform = Transform3D(home.global_basis.orthonormalized(), BuildingBox.door_of(home, along * share))
		if get_world_3d().direct_space_state.intersect_shape(room, 1).is_empty():
			return room.transform.origin
	return BuildingBox.door_of(home, along)


## Every house of the blocks he can go to.
func _houses() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for office in favour.offices():
		for index in districts.block_members(districts.block_of(districts.index_of(office))):
			out.append(districts.buildings[index])
	return out
