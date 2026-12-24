class_name AnswerLine
extends SigningLine
## The neighbours who stand before the house City Hall wants back, a petition held up, when your
## homes pull enough to answer its clerk (Appeals), and while it says that they did.

const A: AppealSettings = preload("res://data/appeals.tres")
const BOARD := Vector3(1.5, 1.0, 0.08)
const STICK := Vector3(0.1, 1.6, 0.1)

@export var appeals: Appeals

var _sign := Node3D.new()


func _ready() -> void:
	super()
	for size: Vector3 in [STICK, BOARD]:
		var part := MeshInstance3D.new()
		part.mesh = SharedMeshes.box(Vector3.ONE)
		part.scale = size
		part.position.y = BODY_HEIGHT + size.y / 2.0 + (STICK.y * 0.7 if size == BOARD else 0.0)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = A.cream if size == BOARD else A.post_color
		part.material_override = paint
		_sign.add_child(part)
	add_child(_sign)


func _house() -> int:
	return districts.appealed if appeals.homes_answer() else appeals.said_no


func _senders(house: int) -> Array[int]:
	var out: Array[int] = []
	for i in districts.block_members(districts.block_of(house)):
		if i != house:
			out.append(i)
	return out


func _line_up() -> void:
	super()
	_sign.visible = not _to.is_empty()
	if _sign.visible:
		_sign.position = _to[0] + Vector3.UP * 0.1
		_sign.basis = _turn * Basis(Vector3.UP, PI / 2.0)
