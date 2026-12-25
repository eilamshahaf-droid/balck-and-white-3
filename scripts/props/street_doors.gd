class_name StreetDoors
extends Node
## The doors of a free block, each in another colour (StreetLife): one after another they swing open, and shut
## painted.

const Sfx := preload("res://scripts/sfx.gd")
const TUNE := 6   # each door shuts on a note of its own

@export var life: StreetLife

var _paints: Dictionary[Color, StandardMaterial3D] = {}


func _ready() -> void:
	life.began.connect(_on_began)


func _on_began(block: int, thing: StreetLife.Thing, at_once: bool) -> void:
	if thing != StreetLife.Thing.DOORS:
		return
	var s := life.settings
	var doors: Array[Door] = []
	var spots: Array[Vector3] = []
	var out := Vector3.ZERO
	var stripes := s.stripes if StageProfile.now().striped_doors else 0
	for index in _along_the_street(block):
		var building := life.districts.buildings[index]
		doors.append(building.get_meta(&"door"))
		if building.get_meta(Seals.MARK, -1) != 0:   # else City Hall's paper hangs before it
			spots.append(BuildingBox.door_of(building) + Vector3.UP)
			out -= building.global_basis.z
	for k in doors.size():
		if at_once:
			doors[k].paint(_paint(s.door_color(k)), _paint(s.frame_color), s.frame, stripes, s.stripe)
			continue
		var tween := create_tween()
		tween.tween_interval(s.door_gap * k)
		tween.tween_callback(doors[k].knock)
		tween.tween_callback(Sfx.play.bind(get_tree(), doors[k].global_position, StringName("door_painted_%d" % (k % TUNE + 1))))
		tween.tween_interval(s.door_dries)
		tween.tween_callback(doors[k].paint.bind(_paint(s.door_color(k)), _paint(s.frame_color), s.frame, stripes, s.stripe))
	var middle := Vector3.ZERO
	for spot in spots:
		middle += (spot - Vector3.UP) / spots.size()
	var sight := Sight.new(middle, spots, out, s.look_from, s.look_pitches)
	sight.looked.connect(func() -> void:
		for door in doors:
			door.knock())
	life.set_sight(block, sight)


## The houses of `block` as they stand round it, so that neighbours never have the same colour.
func _along_the_street(block: int) -> Array:
	var middle := Vector3.ZERO
	var members := Array(life.districts.block_members(block))
	for index: int in members:
		middle += life.districts.buildings[index].global_position / members.size()
	var turn := func(index: int) -> float:
		var to := life.districts.buildings[index].global_position - middle
		return atan2(to.x, to.z)
	members.sort_custom(func(a: int, b: int) -> bool: return turn.call(a) < turn.call(b))
	return members


func _paint(color: Color) -> StandardMaterial3D:
	if not _paints.has(color):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = 0.6
		_paints[color] = paint
	return _paints[color]
