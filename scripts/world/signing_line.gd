class_name SigningLine
extends MultiMeshInstance3D
## With pull enough for the whole of a block being won, the neighbours who haven't signed yet stand
## in line before the next house, one for each. Only a sight: they sign no faster. When the
## next one has signed the line moves on to the house after it.

const S: PullSettings = preload("res://data/pull.tres")
const BODY_RADIUS := 0.35
const BODY_HEIGHT := 1.8

@export var pull: Pull
@export var districts: Districts
@export var economy: Economy
@export var population: Population

var _at: Array[Vector3] = []     # where each stands now
var _to: Array[Vector3] = []     # and where he belongs
var _turn := Basis()
var _next := -1                  # the house they stand before
var _timer := 0.0


func _ready() -> void:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = SharedMeshes.capsule(BODY_RADIUS, BODY_HEIGHT)
	material_override = paint


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = S.line_refresh
		_line_up()
	if _at == _to:
		return
	for k in _at.size():
		_at[k] = _at[k].move_toward(_to[k], S.line_speed * delta)
		var hop := absf(sin(_at[k].distance_to(_to[k]) * PI)) * S.line_hop
		multimesh.set_instance_transform(k, Transform3D(_turn, _at[k] + Vector3.UP * (BODY_HEIGHT / 2.0 + hop)))


## Is one of them within `reach` pixels of `at` on the screen of `camera`.
func is_under(camera: Camera3D, at: Vector2, reach: float) -> bool:
	return _at.any(func(p: Vector3) -> bool:
		var middle := p + Vector3.UP * BODY_HEIGHT / 2.0
		return not camera.is_position_behind(middle) and camera.unproject_position(middle).distance_to(at) < reach)


## The house they stand before now, or -1.
func _house() -> int:
	for block in pull.targets:
		if pull.share_of(block) >= pull.whole_price(block):
			return pull.next_building(block)
	return -1


## The houses that send somebody to stand before `house`.
func _senders(house: int) -> Array[int]:
	return pull.order_of(districts.block_of(house)).filter(func(i: int) -> bool:
		return i != house and not districts.is_joined(i))


## Who stands where now.
func _line_up() -> void:
	var next := _house()
	if next == _next:
		return
	_next = next
	var waiting: Array[int] = []
	if next >= 0:
		waiting = _senders(next)
	multimesh.instance_count = waiting.size()
	_to.clear()
	if waiting.is_empty():
		_at.clear()
		return
	var house := districts.buildings[next]
	var half := BuildingBox.size_of(house) / 2.0
	_turn = house.global_basis.orthonormalized() * Basis(Vector3.UP, PI / 2.0)
	for k in waiting.size():
		var spot := house.global_transform * Vector3(S.line_gap * k, -half.y, -half.z - S.line_off)
		_to.append(Vector3(spot.x, 0.0, spot.z))
		var who := population.head_of(districts.buildings[waiting[k]])
		multimesh.set_instance_color(k, who.color if who else Color.WHITE)
	# The first has gone in to sign: everybody else moves up from where he stood.
	_at = _at.slice(_at.size() - _to.size()) if _at.size() >= _to.size() else _to.duplicate()
	for k in _at.size():
		multimesh.set_instance_transform(k, Transform3D(_turn, _at[k] + Vector3.UP * BODY_HEIGHT / 2.0))
