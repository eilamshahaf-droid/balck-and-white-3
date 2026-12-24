class_name SealPapers
extends Node3D
## City Hall's seals as they are seen from the street: old brown paper round the sealed floor on
## every side, the windows only darker patches behind it, and one lump of wax on the front with
## City Hall's columns pressed in. One mesh a house, coloured by its corners, gone with the seal.
## The houses of a free block have thrown the wax away. When City Hall gives up the papers fall to
## the pavement one by one, and their wax breaks in two.

const S: SealSettings = preload("res://data/seals.tres")
const Sfx := preload("res://scripts/sfx.gd")
const ROUND := 22   # corners of the wax

@export var seals: Seals
@export var districts: Districts
@export var rig: GodCamera
@export var city_props: CityProps

var _papers: Dictionary[int, MeshInstance3D] = {}
var _paint := StandardMaterial3D.new()
var _bare: Dictionary[int, bool] = {}   # the houses whose paper has no wax any more


func _ready() -> void:
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.roughness = 0.95
	seals.sealed.connect(_put_up)
	seals.fell.connect(_let_fall)
	seals.opened.connect(func(index: int, _seal: FloorSeal, _torn: bool) -> void: _take_down(index))
	districts.block_changed.connect(func(block: int, _state: Districts.State) -> void: _look_at_wax(block))
	rig.glass.seen_through.connect(_on_seen_through)


## The papers as the seals are now.
func _put_up() -> void:
	for index: int in _papers.keys():
		_take_down(index)
	for index in seals.on:
		_bare[index] = _has_no_wax(index)
		_papers[index] = _add(_mesh_of(index, seals.on[index].row, not _bare[index]), index)
		var high := _floor_of(index)
		city_props.cover(districts.buildings[index], seals.on[index].row * high, (seals.on[index].row + 1) * high)


func _take_down(index: int) -> void:
	if _papers.has(index):
		_papers[index].queue_free()
		_papers.erase(index)
		city_props.cover(districts.buildings[index], 0.0, 0.0)


func _add(mesh: ArrayMesh, index: int) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = _paint
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # the house has one there
	add_child(out)
	out.global_transform = districts.buildings[index].global_transform
	return out


## How high a floor of house `index` was when it was sealed; it gets no more until it is opened.
func _floor_of(index: int) -> float:
	return districts.sizes[index].y / districts.city.plan.buildings[index].stairs.size()


func _has_no_wax(index: int) -> bool:
	return districts.state_of(districts.block_of(index)) == Districts.State.FREE


func _look_at_wax(block: int) -> void:
	for index in districts.block_members(block):
		if _papers.has(index) and _bare[index] != _has_no_wax(index):
			_bare[index] = _has_no_wax(index)
			_papers[index].mesh = _mesh_of(index, seals.on[index].row, not _bare[index])


## The paper of house `index` slides to the pavement, as number `turn`; the wax breaks before it.
func _let_fall(index: int, turn: int) -> void:
	if not _papers.has(index):
		return
	var paper := _papers[index]
	_papers.erase(index)
	city_props.cover(districts.buildings[index], 0.0, 0.0)
	var building := districts.buildings[index]
	if turn < S.falls_climb:
		Sfx.play(get_tree(), building.global_position, StringName("seal_climb_%d" % (turn + 1)))
	elif turn < S.falls_climb + S.falls_heard:
		Sfx.play(get_tree(), building.global_position, &"seal_falls")
	var size := districts.sizes[index]
	var high := _floor_of(index)
	var row := roundi((paper.mesh.get_aabb().get_center().y + size.y / 2.0) / high - 0.5)
	if not _bare[index]:
		for half in 2:
			_throw_wax(index, Vector3(0.0, (row + 0.5) * high - size.y / 2.0, -size.z / 2.0 - S.street_off), half)
	paper.mesh = _mesh_of(index, row, false)
	var fall := create_tween().set_parallel()
	# It is as high as the pavement when it has no height left: the mesh is about the house's middle.
	var flat := 0.02
	fall.tween_property(paper, ^"scale", Vector3(S.fall_wide, flat, S.fall_wide), S.fall_seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_property(paper, ^"position:y", paper.position.y - size.y / 2.0 + 0.3, S.fall_seconds) \
			.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.chain().tween_callback(paper.queue_free)


## Half of the wax at `at` on house `index` flies off to its side.
func _throw_wax(index: int, at: Vector3, half: int) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	@warning_ignore("integer_division")
	_wax(tool, Vector3.ZERO, _floor_of(index) * S.street_wax_floors / 2.0, half * ROUND / 2 + ROUND / 4, ROUND / 2)
	var piece := _add(tool.commit(), index)
	var building := districts.buildings[index]
	piece.global_position = building.to_global(at)
	var side := 1.0 if half == 1 else -1.0
	var ground := building.global_position.y - districts.sizes[index].y / 2.0
	var from := piece.position
	var away := building.global_basis.orthonormalized() * Vector3(S.fall_wax_flies * side, 0.0, -S.fall_wax_flies)
	var fly := create_tween()
	fly.tween_method(func(far: float) -> void:
		piece.position = from + away * far
		piece.position.y = lerpf(from.y, ground + 0.3, far * far)
		piece.rotation.z = side * far * PI, 0.0, 1.0, S.fall_seconds)
	fly.tween_callback(piece.queue_free)


## A building the camera looks through is bare meanwhile.
func _on_seen_through(building: Node3D, through: bool) -> void:
	var index := districts.index_of(building)
	if _papers.has(index):
		_papers[index].visible = not through


## The paper round floor `row` of house `index`, about the middle of the house.
func _mesh_of(index: int, row: int, waxed: bool) -> ArrayMesh:
	var size := districts.sizes[index]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var high := _floor_of(index)
	var low := row * high - size.y / 2.0
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)   # its -z looks out: the first is the front
		var wide := size.x if side % 2 == 0 else size.z
		var out := -(size.z if side % 2 == 0 else size.x) / 2.0 - S.street_off
		var whole := wide + S.street_off * 2.0
		var sheets := maxi(roundi(wide / S.street_sheet), 1)
		var each := whole / sheets
		for k in sheets:
			var left := -whole / 2.0 + k * each
			_quad(tool, turn, Rect2(left, low, each, high), out, S.street_paper if k % 2 == 0 else S.street_paper_dark)
			var pane := Vector2(each, high) * S.street_window_size
			_quad(tool, turn, Rect2(left + (each - pane.x) / 2.0, low + (high - pane.y) / 2.0, pane.x, pane.y), out - 0.03, S.street_window)
			if k > 0:
				_quad(tool, turn, Rect2(left - 0.06, low, 0.12, high), out - 0.05, S.street_seam)
		for edge: float in [low, low + high - 0.14]:
			_quad(tool, turn, Rect2(-whole / 2.0, edge, whole, 0.14), out - 0.05, S.street_seam)
	if waxed:
		_wax(tool, Vector3(0.0, low + high / 2.0, -size.z / 2.0 - S.street_off), high * S.street_wax_floors / 2.0)
	return tool.commit()


## A flat piece `r` (x to the left as seen from outside) on the wall `out` along -z.
static func _quad(tool: SurfaceTool, turn: Basis, r: Rect2, out: float, color: Color) -> void:
	var corners: Array[Vector3] = []
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var at := r.position + r.size * corner
		corners.append(turn * Vector3(at.x, at.y, out))
	_triangle(tool, corners[0], corners[1], corners[2], turn * Vector3.FORWARD, color)
	_triangle(tool, corners[0], corners[2], corners[3], turn * Vector3.FORWARD, color)


## A lump of wax `wide` metres to its edge, pressed on at `at`; or only `corners` of it from `first` on.
static func _wax(tool: SurfaceTool, at: Vector3, wide: float, first := 0, corners := ROUND) -> void:
	var top := at + Vector3.FORWARD * S.street_wax_deep
	for k in range(first, first + corners):
		var a := _rim(k, wide)
		var b := _rim(k + 1, wide)
		var out := (a + b).normalized()
		_triangle(tool, top, top + a * 0.94, top + b * 0.94, Vector3.FORWARD, S.wax)
		_triangle(tool, top + a * 0.94, at + a, at + b, out, S.wax_dark)
		_triangle(tool, top + a * 0.94, at + b, top + b * 0.94, out, S.wax_dark)
		var press := top + Vector3.FORWARD * 0.02
		var round_a := Vector3(cos(TAU * k / ROUND), sin(TAU * k / ROUND), 0.0) * wide * 0.68
		var round_b := Vector3(cos(TAU * (k + 1) / ROUND), sin(TAU * (k + 1) / ROUND), 0.0) * wide * 0.68
		_triangle(tool, press, press + round_a, press + round_b, Vector3.FORWARD, S.wax_dark)
	if corners < ROUND:
		return
	# City Hall: a roof, three columns and a step.
	var unit := wide * 0.1
	var on := at.z - S.street_wax_deep - 0.05
	var middle := Vector2(at.x, at.y)
	for part: Rect2 in [Rect2(-4.0, -4.0, 8.0, 1.2), Rect2(-3.2, -2.4, 1.4, 4.0), Rect2(-0.7, -2.4, 1.4, 4.0),
			Rect2(1.8, -2.4, 1.4, 4.0)]:
		_quad(tool, Basis.IDENTITY, Rect2(middle + part.position * unit, part.size * unit), on, S.wax_light)
	_triangle(tool, Vector3(middle.x, middle.y + unit * 4.6, on), Vector3(middle.x - unit * 4.0, middle.y + unit * 2.0, on),
			Vector3(middle.x + unit * 4.0, middle.y + unit * 2.0, on), Vector3.FORWARD, S.wax_light)


## Corner `k` of the wax, which ran a little.
static func _rim(k: int, wide: float) -> Vector3:
	var turn := TAU * k / ROUND
	return Vector3(cos(turn), sin(turn), 0.0) * wide * (0.94 + 0.06 * sin(turn * 5.0) + 0.04 * cos(turn * 3.0))


static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color) -> void:
	tool.set_color(color)
	tool.set_normal(normal)
	for corner: Vector3 in [a, c, b] if (b - a).cross(c - a).dot(normal) > 0.0 else [a, b, c]:
		tool.add_vertex(corner)
