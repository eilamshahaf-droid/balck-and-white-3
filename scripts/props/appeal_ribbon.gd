class_name AppealRibbon
extends Node3D
## City Hall's red ribbon round the building a clerk is after (Appeals), tied both ways like a
## file, with a bow on the roof. It is thin while your homes would answer him anyway, and goes
## with him.

const S: AppealSettings = preload("res://data/appeals.tres")
const THICK := 0.3
const BOW := Vector3(2.6, 0.5, 1.1)

@export var appeals: Appeals
@export var decrees: Decrees

var _paint := StandardMaterial3D.new()
var _strips: Array[MeshInstance3D] = []
var _on: Node3D        # the building it is tied round
var _is_thin := false
var _timer := 0.0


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
		if building == _on:
			_tie(drop))


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = S.tick
	var building := appeals.building()
	var thin := building != null and appeals.homes_answer()
	if building == _on and thin == _is_thin:
		return
	_on = building
	_is_thin = thin
	visible = building != null
	if visible:
		_tie()


## Where the string of its label begins: at the bow.
func bow() -> Vector3:
	return _on.global_transform * Vector3(0.0, BuildingBox.size_of(_on).y / 2.0 + S.ribbon_lift, 0.0)


## Lay the strips along the walls and over the roof, `drop` metres under where that will be.
func _tie(drop := 0.0) -> void:
	global_transform = _on.global_transform.orthonormalized()
	var half := BuildingBox.size_of(_on) / 2.0
	var wide := S.ribbon_thin if _is_thin else S.ribbon_width
	var out := Vector2(half.x, half.z) + Vector2.ONE * S.ribbon_off
	var top := half.y + S.ribbon_lift - drop
	var tall := top + half.y
	var middle := top - tall / 2.0
	var k := 0
	for side: float in [-1.0, 1.0]:
		_lay(k, Vector3(0.0, middle, side * out.y), Vector3(wide, tall, THICK))
		_lay(k + 1, Vector3(side * out.x, middle, 0.0), Vector3(THICK, tall, wide))
		_lay(k + 2, Vector3(0.0, middle, side * out.y), Vector3(out.x * 2.0 + THICK, wide, THICK * 1.4))
		_lay(k + 3, Vector3(side * out.x, middle, 0.0), Vector3(THICK * 1.4, wide, out.y * 2.0 + THICK))
		k += 4
	_lay(k, Vector3(0.0, top, 0.0), Vector3(wide, THICK, out.y * 2.0 + THICK))
	_lay(k + 1, Vector3(0.0, top, 0.0), Vector3(out.x * 2.0 + THICK, THICK * 1.2, wide))
	var bow_size := BOW * (0.5 if _is_thin else 1.0)
	_lay(k + 2, Vector3(0.0, top + BOW.y / 2.0, 0.0), Vector3.ONE * bow_size.z)
	for side: float in [-1.0, 1.0]:
		var loop := k + (3 if side < 0.0 else 4)
		_lay(loop, Vector3(side * bow_size.x * 0.55, top + BOW.y, side * bow_size.x * 0.25), bow_size)
		_strips[loop].rotation = Vector3(0.0, 0.5, side * 0.35)


func _lay(k: int, at: Vector3, size: Vector3) -> void:
	_strips[k].position = at
	_strips[k].scale = size
