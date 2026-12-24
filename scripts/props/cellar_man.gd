class_name CellarMan
extends Node3D
## Where the man with the favour (Favour) is in the city: at the cellar hatch on the pavement beside the
## headquarters' door, or at the door where the hand set him down. FavourPapers draws him there, and on the hand,
## which has a glove of paper for him. Let go he walks to the office (WayAhead).

const S: FavourSettings = preload("res://data/favour.tres")
const Sfx := preload("res://scripts/sfx.gd")
const PROPS := 4      # their physics layer

@export var favour: Favour
@export var districts: Districts
@export var hand: GodHand
@export var way: WayAhead

var _walk: Tween


func _ready() -> void:
	favour.changed.connect(_on_changed)
	favour.came.connect(func() -> void: Sfx.play(get_tree(), global_position, &"hatch_open"))


func _on_changed() -> void:
	var on_hand := favour.state == Favour.State.CARRIED
	var let_go := hand.carried == self and favour.state == Favour.State.WORKING
	if on_hand or hand.carried == self:   # what else hangs there is no business of his
		hand.carried = self if on_hand else null
	hand.carried_foot = Vector2(0.0, S.man_least) if on_hand else Vector2.ZERO   # one aims with his feet
	hand.keeps_map = on_hand
	hand.visible = not on_hand
	if favour.is_waiting():
		global_position = _find_hatch(districts.start_building())
	elif favour.state == Favour.State.WORKING:
		global_position = BuildingBox.door_of(favour.office)
		if let_go:
			_walk_there()


## Along the streets to its door from under the hand; the work waits for him.
func _walk_there() -> void:
	var spots := way.path(hand.over(), favour.office)
	var metres := 0.0
	for i in spots.size() - 1:
		metres += spots[i].distance_to(spots[i + 1])
	var seconds := minf(metres / S.walks_at, S.walks_most)
	favour.wait_for(seconds)
	Sfx.play(get_tree(), spots[0], &"set_down")
	global_position = spots[0]
	if _walk:
		_walk.kill()
	_walk = create_tween()
	for i in spots.size() - 1:
		_walk.tween_property(self, ^"global_position", spots[i + 1], seconds * spots[i].distance_to(spots[i + 1]) / maxf(metres, 0.01))


## Is he on his way there.
func is_walking() -> bool:
	return _walk != null and _walk.is_running()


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
