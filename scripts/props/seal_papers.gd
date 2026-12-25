class_name SealPapers
extends Node3D
## City Hall's seals as they are seen from the street: old brown paper round the sealed floor on
## every side, the windows only darker patches behind it, and one lump of wax on the front with
## City Hall's columns pressed in. One mesh a house, coloured by its corners, gone with the seal.
## The houses of a free block have thrown the wax away, and none hangs over the door of the last office. When City Hall gives up the papers fall flat on
## the pavement, house by house, and stay there.

const S: SealSettings = preload("res://data/seals.tres")
const Sfx := preload("res://scripts/sfx.gd")
const ROUND := 22   # corners of the wax

static var _pieces: Dictionary[bool, ArrayMesh] = {}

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
	return districts.state_of(districts.block_of(index)) == Districts.State.FREE or index == districts.left_office() and seals.on[index].row == 0


func _look_at_wax(block: int) -> void:
	for index in districts.block_members(block):
		if _papers.has(index) and _bare[index] != _has_no_wax(index):
			_bare[index] = _has_no_wax(index)
			_papers[index].mesh = _mesh_of(index, seals.on[index].row, not _bare[index])


## The paper of house `index` comes off, as number `turn`: its pieces fall flat on the pavement and stay there, and
## behind the floor the light goes on.
func _let_fall(index: int, turn: int) -> void:
	if not _papers.has(index):
		return
	var building := districts.buildings[index]
	var is_heard := turn < S.falls_climb + S.falls_heard
	if turn < S.falls_climb:
		Sfx.ui(get_tree(), StringName("seal_climb_%d" % (turn + 1)))   # one little tune, however far its houses
	elif is_heard:
		Sfx.play(get_tree(), building.global_position, &"seal_falls")
		_hear(&"seal_falls", S.falls_loud, turn)
	var size := districts.sizes[index]
	var row := seals.on[index].row
	var up := (row + 0.5) * _floor_of(index) - size.y / 2.0
	_papers[index].queue_free()
	_papers.erase(index)
	city_props.cover(building, 0.0, 0.0)
	var count := clampi(roundi(size.x / S.piece_every), 1, S.pieces_most)
	for k in count:
		_drop_piece(building, Vector3(((k + 0.5) / count - 0.5) * size.x, up, -size.z / 2.0 - S.street_off), size,
				_piece_of(k * 2 + 1 == count and not _bare[index]))
	JoinLights.on_floor(building, row)
	if is_heard:
		get_tree().create_timer(S.fall_seconds - S.lands_before, false).timeout.connect(func() -> void:
			Sfx.play(get_tree(), BuildingBox.door_of(building), &"seal_lands")
			if turn >= S.falls_climb:
				_hear(&"seal_lands", S.lands_loud, turn))


## The camera is high up by then: `event` of number `turn` on the screen, going away down the street.
func _hear(event: StringName, loud: float, turn: int) -> void:
	var player: AudioStreamPlayer = Sfx.ui(get_tree(), event)
	if player:
		player.volume_db = loud - S.falls_fade * (turn - S.falls_climb)


## A piece of paper at `from` on `building` turns over onto the pavement before it.
func _drop_piece(building: Node3D, from: Vector3, size: Vector3, mesh: ArrayMesh) -> void:
	var piece := BatchedMesh.new()   # it stays, like all the others
	piece.mesh = mesh
	piece.material_override = _paint
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	var to := Vector3(from.x + randf_range(-1.0, 1.0), -size.y / 2.0 + randf_range(0.12, 0.2),
			-size.z / 2.0 - randf_range(S.piece_from_wall.x, S.piece_from_wall.y))
	var turn := randf_range(-S.piece_turns, S.piece_turns)
	var over := building.global_transform.orthonormalized()
	var move := func(far: float) -> void:
		var at := from.lerp(to, far)
		at.y = lerpf(from.y, to.y, far * far)
		var tilt := Basis(Vector3.UP, turn * far) * Basis(Vector3.RIGHT, PI / 2.0 * far + sin(far * PI) * 0.5)
		piece.global_transform = over * Transform3D(tilt, at)
	move.call(0.0)
	create_tween().tween_method(move, 0.0, 1.0, S.fall_seconds)


## A piece of the paper, with City Hall's wax on it or without; its front looks along -z as it hangs.
static func _piece_of(waxed: bool) -> ArrayMesh:
	if not _pieces.has(waxed):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var folds := 6
		for k in folds:
			var corners: Array[Vector3] = []
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var far := (k + corner.x) / folds
				var torn := 0.12 * sin(far * 17.0 + corner.y * 2.0)
				corners.append(Vector3((far - 0.5) * S.piece.x, (corner.y - 0.5) * S.piece.y + torn, -0.09 * float((k + int(corner.x)) % 2)))
			var color := S.piece_color if k % 2 == 0 else S.piece_color.darkened(0.12)
			for back in 2:
				var out := Vector3.FORWARD if back == 0 else Vector3.BACK
				_triangle(tool, corners[0], corners[1], corners[2], out, color)
				_triangle(tool, corners[0], corners[2], corners[3], out, color)
		if waxed:
			_wax(tool, Vector3(0.0, 0.0, -0.05), S.piece_wax)
		_pieces[waxed] = tool.commit()
	return _pieces[waxed]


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
