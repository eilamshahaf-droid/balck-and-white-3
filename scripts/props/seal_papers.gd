class_name SealPapers
extends Node3D
## City Hall's seals as they are seen from the street: old brown paper round the sealed floor on
## every side, the windows only darker patches behind it, and one lump of wax on the front with
## City Hall's columns pressed in. One mesh a house, coloured by its corners, gone with the seal.

const S: SealSettings = preload("res://data/seals.tres")
const ROUND := 22   # corners of the wax

@export var seals: Seals
@export var districts: Districts
@export var rig: GodCamera
@export var city_props: CityProps

var _papers: Dictionary[int, MeshInstance3D] = {}
var _paint := StandardMaterial3D.new()


func _ready() -> void:
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.roughness = 0.95
	seals.sealed.connect(_put_up)
	seals.opened.connect(func(index: int, _seal: FloorSeal, _torn: bool) -> void: _take_down(index))
	rig.seen_through.connect(_on_seen_through)


## The papers as the seals are now.
func _put_up() -> void:
	for index: int in _papers.keys():
		_take_down(index)
	for index in seals.on:
		var paper := MeshInstance3D.new()
		paper.mesh = _mesh_of(districts.sizes[index], seals.on[index].row, districts.city.plan.buildings[index].stairs.size())
		paper.material_override = _paint
		add_child(paper)
		paper.global_transform = districts.buildings[index].global_transform
		_papers[index] = paper
		var high := districts.sizes[index].y / districts.city.plan.buildings[index].stairs.size()
		city_props.cover(districts.buildings[index], seals.on[index].row * high, (seals.on[index].row + 1) * high)


func _take_down(index: int) -> void:
	if _papers.has(index):
		_papers[index].queue_free()
		_papers.erase(index)
		city_props.cover(districts.buildings[index], 0.0, 0.0)


## A building the camera looks through is bare meanwhile.
func _on_seen_through(building: Node3D, through: bool) -> void:
	var index := districts.index_of(building)
	if _papers.has(index):
		_papers[index].visible = not through


## The paper round floor `row` of a house of `size` with so many `rows`, about its middle.
static func _mesh_of(size: Vector3, row: int, rows: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var high := size.y / rows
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


## A lump of wax `wide` metres to its edge, pressed on at `at`.
static func _wax(tool: SurfaceTool, at: Vector3, wide: float) -> void:
	var top := at + Vector3.FORWARD * S.street_wax_deep
	for k in ROUND:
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
