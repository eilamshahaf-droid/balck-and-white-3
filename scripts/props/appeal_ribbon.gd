class_name AppealRibbon
extends Node3D
## City Hall's red ribbon round the building a clerk is after (Appeals), tied both ways like a
## file: it crosses at a corner of the roof, in a flat knot, and the house's number and
## the block's shop signs are gone meanwhile. It goes with him, and falls off when he will be too late.

const DecreeLooks := preload("res://scripts/decree_looks.gd")
const S: AppealSettings = preload("res://data/appeals.tres")
const THICK := 0.3

@export var appeals: Appeals
@export var decrees: Decrees
@export var numbers: HouseNumbers

var _paint := StandardMaterial3D.new()
var _strips: Array[MeshInstance3D] = []
var _on: Node3D        # the building it is tied round
var _timer := 0.0
var _is_off := false   # it fell off


func _ready() -> void:
	_paint.albedo_color = S.ribbon_color
	for k in 13:
		var strip := MeshInstance3D.new()
		strip.mesh = SharedMeshes.box(Vector3.ONE)
		strip.material_override = _paint
		add_child(strip)
		_strips.append(strip)
	visible = false
	decrees.roof_moved.connect(func(building: Node3D, drop: float) -> void:
		if building == _on and not _is_off:
			_tie(drop))


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = S.tick
	var building := appeals.building()
	if building == _on:
		if _on and _is_off != appeals.is_too_late():
			_is_off = not _is_off
			if _is_off:
				_fall()
			else:
				_tie()
		return
	_is_off = false
	if _on:
		_hush(appeals.districts.index_of(_on), false)
	if building:
		_hush(appeals.districts.index_of(building), true)
	_on = building
	visible = building != null
	if visible:
		_tie()


## Down along the walls, into the street.
func _fall() -> void:
	var deep := BuildingBox.size_of(_on).y + S.ribbon_lift * 2.0
	create_tween().tween_property(self, ^"position:y", position.y - deep, S.ribbon_falls).set_ease(Tween.EASE_IN) \
			.set_trans(Tween.TRANS_QUAD)


## The number of building `index` and the shop signs of its block go, or come back.
func _hush(index: int, on: bool) -> void:
	numbers.cover(index, on)
	for i in appeals.districts.block_members(appeals.districts.block_of(index)):
		DecreeLooks.show_signs(appeals.districts.buildings[i], not on)


## Where the string of its label begins: at the knot.
func knot() -> Vector3:
	var half := BuildingBox.size_of(_on) / 2.0
	return _on.global_transform * Vector3(half.x * S.ribbon_aside, half.y + S.ribbon_lift, half.z * S.ribbon_aside)


## Lay the strips along the walls and over the roof, `drop` metres under where that will be.
func _tie(drop := 0.0) -> void:
	global_transform = _on.global_transform.orthonormalized()
	var half := BuildingBox.size_of(_on) / 2.0
	var wide := S.ribbon_width
	var out := Vector2(half.x, half.z) + Vector2.ONE * S.ribbon_off
	var top := half.y + S.ribbon_lift - drop
	var tall := top + half.y
	var middle := top - tall / 2.0
	var cross := Vector2(half.x, half.z) * S.ribbon_aside
	var k := 0
	for side: float in [-1.0, 1.0]:
		_lay(k, Vector3(cross.x, middle, side * out.y), Vector3(wide, tall, THICK))
		_lay(k + 1, Vector3(side * out.x, middle, cross.y), Vector3(THICK, tall, wide))
		_lay(k + 2, Vector3(0.0, middle, side * out.y), Vector3(out.x * 2.0 + THICK, wide, THICK * 1.4))
		_lay(k + 3, Vector3(side * out.x, middle, 0.0), Vector3(THICK * 1.4, wide, out.y * 2.0 + THICK))
		k += 4
	_lay(k, Vector3(cross.x, top, 0.0), Vector3(wide, THICK, out.y * 2.0 + THICK))
	_lay(k + 1, Vector3(0.0, top, cross.y), Vector3(out.x * 2.0 + THICK, THICK * 1.2, wide))
	_lay(k + 2, Vector3(cross.x, top + S.ribbon_knot.y / 2.0, cross.y), S.ribbon_knot)
	for side: float in [-1.0, 1.0]:   # its ends lie on the roof
		var end := k + (3 if side < 0.0 else 4)
		var turn := PI + side * 0.45
		var along := Vector3(sin(turn), 0.0, cos(turn)) * S.ribbon_end.z / 2.0
		_lay(end, Vector3(cross.x, top + THICK, cross.y) + along, S.ribbon_end)
		_strips[end].rotation.y = turn


func _lay(k: int, at: Vector3, size: Vector3) -> void:
	_strips[k].position = at
	_strips[k].scale = size
