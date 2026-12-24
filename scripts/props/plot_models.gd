class_name PlotModels
extends RefCounted
## The pieces that go on a special plot (Plots), as toys of plain shapes: one mesh each, coloured
## by its vertices. Stand-ins until the Artist's models are there. A piece stands round its own
## middle and is about 5 by 4 metres; its front is -z.

const WHITE := Color("e2dac8")
const RED := Color("e2533f")
const ORANGE := Color("f0883e")
const YELLOW := Color("f6c945")
const GREEN := Color("4fae5a")
const TEAL := Color("35a9a4")
const BLUE := Color("4fb7e8")
const PURPLE := Color("9b7fd1")
const PINK := Color("f3a6b8")
const STONE := Color("d9d2bf")
const WOOD := Color("a97b4a")
const EARTH := Color("7a5234")

static var _made := {}   # kind id and place -> ArrayMesh

var _st := SurfaceTool.new()


static func mesh(kind: StringName, place: int) -> ArrayMesh:
	var key := [kind, place]
	if not _made.has(key):
		_made[key] = PlotModels.new()._make(kind, place)
	return _made[key]


func _make(kind: StringName, place: int) -> ArrayMesh:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		&"park": [_pond, _bandstand, _playground, _kiosk][place].call()
		&"mall": [_corner_store, _fountain, _department_store, _ice_cream][place].call()
		&"health": [_pool, _clinic, _yoga, _hot_tubs][place].call()
		&"school": [_classroom, _ball_court, _library, _beds][place].call()
	return _st.commit()


# --- Shapes ---

func _add(shape: PrimitiveMesh, color: Color, at: Vector3, turn := Vector3.ZERO, grow := Vector3.ONE) -> void:
	var arrays := shape.get_mesh_arrays()
	var colors := PackedColorArray()
	colors.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	colors.fill(color)
	arrays[Mesh.ARRAY_COLOR] = colors
	var tinted := ArrayMesh.new()
	tinted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_st.append_from(tinted, 0, Transform3D(Basis.from_euler(turn) * Basis.from_scale(grow), at))


## A box that stands on `at`.
func _box(size: Vector3, color: Color, at: Vector3, turn := Vector3.ZERO) -> void:
	_add(SharedMeshes.box(size), color, at + Vector3.UP * size.y / 2.0, turn)


## Something round that stands on `at`: `top` and `foot` are its radii.
func _round(top: float, foot: float, high: float, color: Color, at: Vector3) -> void:
	_add(SharedMeshes.cylinder(top, foot, high), color, at + Vector3.UP * high / 2.0)


func _ball(radius: float, color: Color, at: Vector3, grow := Vector3.ONE) -> void:
	_add(SharedMeshes.unit_sphere(12, 6), color, at, Vector3.ZERO, grow * radius)


func _tree(at: Vector3, big := 1.0) -> void:
	_round(0.1 * big, 0.13 * big, 1.0 * big, WOOD, at)
	_ball(0.75 * big, GREEN, at + Vector3.UP * 1.5 * big)


## A house with a roof of two slopes along x.
func _house(size: Vector3, wall: Color, roof: Color, at: Vector3) -> void:
	_box(size, wall, at)
	for side: float in [-1.0, 1.0]:
		_add(SharedMeshes.box(Vector3(size.x + 0.4, 0.16, size.z * 0.68)), roof,
				at + Vector3(0.0, size.y + size.z * 0.17, side * size.z * 0.28), Vector3(side * 0.6, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:   # the gables, in steps
		for k in 3:
			_box(Vector3(0.12, size.z * 0.12, size.z * (0.8 - k * 0.26)), wall,
					at + Vector3(side * (size.x / 2.0 - 0.06), size.y + size.z * 0.115 * k, 0.0))


## A parasol like a toadstool.
func _parasol(color: Color, at: Vector3) -> void:
	_round(0.05, 0.05, 1.5, WHITE, at)
	_round(0.05, 0.75, 0.4, color, at + Vector3.UP * 1.4)
	_round(0.35, 0.35, 0.1, WHITE, at + Vector3.UP * 0.65)


# --- The park ---

func _pond() -> void:
	_add(SharedMeshes.cylinder(1.9, 2.0, 0.22), WHITE, Vector3(0.0, 0.11, 0.0), Vector3.ZERO, Vector3(1.05, 1.0, 0.95))
	_add(SharedMeshes.cylinder(1.65, 1.65, 0.1), BLUE, Vector3(0.0, 0.22, 0.0), Vector3.ZERO, Vector3(1.05, 1.0, 0.95))
	for duck: Array in [[Vector3(0.5, 0.4, -0.4), YELLOW], [Vector3(-0.5, 0.4, 0.3), WHITE]]:
		_ball(0.28, duck[1], duck[0], Vector3(1.3, 0.8, 0.9))
		_ball(0.16, duck[1], duck[0] + Vector3(0.28, 0.28, 0.0))
	_tree(Vector3(2.25, 0.0, 1.5), 0.85)
	_tree(Vector3(-2.2, 0.0, 1.6), 1.0)


func _bandstand() -> void:
	_round(1.7, 1.8, 0.4, WHITE, Vector3.ZERO)
	for k in 6:
		var out := Vector3(1.4, 0.4, 0.0).rotated(Vector3.UP, TAU * k / 6.0)
		_round(0.08, 0.08, 1.7, WHITE, out)
	_round(0.35, 2.0, 0.8, TEAL, Vector3.UP * 2.1)
	_round(0.0, 0.4, 0.5, TEAL.darkened(0.15), Vector3.UP * 2.9)
	_ball(0.14, YELLOW, Vector3.UP * 3.45)
	_tree(Vector3(2.3, 0.0, -1.5), 0.8)


func _playground() -> void:
	for side: float in [-1.0, 1.0]:   # the swings
		for lean: float in [-1.0, 1.0]:
			_add(SharedMeshes.cylinder(0.08, 0.08, 2.2), RED, Vector3(side * 1.3 - 1.0, 1.0, -1.0 + lean * 0.4),
					Vector3(lean * -0.38, 0.0, 0.0))
	_add(SharedMeshes.cylinder(0.08, 0.08, 2.8), RED, Vector3(-1.0, 2.05, -1.0), Vector3(0.0, 0.0, PI / 2.0))
	for k in 2:
		var x := -1.6 + k * 1.2
		for side: float in [-0.2, 0.2]:
			_box(Vector3(0.03, 1.4, 0.03), WHITE, Vector3(x + side, 0.6, -1.0))
		_box(Vector3(0.55, 0.08, 0.28), BLUE, Vector3(x, 0.55, -1.0))
	_box(Vector3(1.1, 1.3, 1.1), ORANGE, Vector3(1.2, 0.0, 0.9))   # the tower and its slide
	_round(0.0, 1.0, 0.8, RED, Vector3(1.2, 1.9, 0.9))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_box(Vector3(0.1, 0.7, 0.1), WHITE, Vector3(1.2 + corner.x * 0.48, 1.3, 0.9 + corner.y * 0.48))
	_add(SharedMeshes.box(Vector3(2.0, 0.1, 0.7)), YELLOW, Vector3(-0.2, 0.7, 0.9), Vector3(0.0, 0.0, 0.62))


func _kiosk() -> void:
	_round(1.0, 1.0, 1.5, WHITE, Vector3(0.3, 0.0, 0.5))
	_box(Vector3(1.0, 0.1, 0.4), WOOD, Vector3(0.3, 0.8, -0.55))
	_round(0.1, 1.5, 0.8, ORANGE, Vector3(0.3, 1.5, 0.5))
	_ball(0.2, PINK, Vector3(0.3, 2.45, 0.5))
	_parasol(RED, Vector3(-1.7, 0.0, -0.9))
	_parasol(RED.lightened(0.15), Vector3(1.9, 0.0, -1.2))
	_tree(Vector3(-1.9, 0.0, 1.5), 0.9)


# --- The mall ---

func _corner_store() -> void:
	_box(Vector3(3.6, 1.9, 2.4), WHITE, Vector3(0.0, 0.0, 0.6))
	_box(Vector3(3.8, 0.2, 2.6), RED, Vector3(0.0, 1.9, 0.6))
	for k in 6:
		_add(SharedMeshes.box(Vector3(0.6, 0.08, 1.0)), RED if k % 2 == 0 else WHITE,
				Vector3(-1.5 + k * 0.6, 1.45, -0.95), Vector3(-0.45, 0.0, 0.0))
	for x: float in [-0.95, 0.95]:
		_box(Vector3(1.3, 0.75, 0.08), BLUE, Vector3(x, 0.4, -0.62))
	_box(Vector3(0.5, 1.15, 0.1), WOOD, Vector3(0.0, 0.0, -0.62))
	_box(Vector3(1.8, 0.6, 0.15), YELLOW, Vector3(0.0, 2.1, -0.4))


func _fountain() -> void:
	_round(1.9, 2.0, 0.45, WHITE, Vector3.ZERO)
	_round(1.7, 1.7, 0.1, BLUE, Vector3.UP * 0.4)
	_round(0.9, 0.35, 0.7, WHITE, Vector3.UP * 0.45)
	_round(0.8, 0.8, 0.08, BLUE, Vector3.UP * 1.12)
	_round(0.4, 0.18, 0.6, WHITE, Vector3.UP * 1.2)
	_ball(0.32, BLUE.lightened(0.3), Vector3.UP * 1.95)


func _department_store() -> void:
	_box(Vector3(3.4, 3.0, 2.6), Color("f2a07b"), Vector3(0.0, 0.0, 0.4))
	_box(Vector3(3.6, 0.2, 2.8), WHITE, Vector3(0.0, 3.0, 0.4))
	for row in 2:
		for k in 4:
			_box(Vector3(0.5, 0.7, 0.08), Color("cfeaf7"), Vector3(-1.2 + k * 0.8, 1.35 + row * 0.9 - 0.15, -0.92))
	_box(Vector3(2.8, 0.8, 0.08), BLUE, Vector3(0.0, 0.15, -0.92))
	_box(Vector3(1.0, 1.2, 1.0), YELLOW, Vector3(1.0, 3.2, 0.6))
	_round(0.0, 0.75, 0.7, RED, Vector3(1.0, 4.4, 0.6))


func _ice_cream() -> void:
	_box(Vector3(1.7, 0.9, 1.0), PINK, Vector3(0.0, 0.25, 0.2))
	for x: float in [-0.6, 0.6]:
		_add(SharedMeshes.cylinder(0.3, 0.3, 0.12), WOOD, Vector3(x, 0.3, -0.36), Vector3(PI / 2.0, 0.0, 0.0))
	for x: float in [-0.7, 0.7]:
		_box(Vector3(0.07, 1.3, 0.07), WHITE, Vector3(x, 1.1, 0.2))
	_round(0.1, 1.35, 0.5, YELLOW, Vector3(0.0, 2.3, 0.2))
	_round(0.3, 0.02, 0.8, WOOD.lightened(0.25), Vector3(1.8, 0.7, 0.6))
	_round(0.05, 0.05, 0.75, WHITE, Vector3(1.8, 0.0, 0.6))
	_ball(0.4, PINK, Vector3(1.8, 1.65, 0.6))
	_ball(0.3, WHITE, Vector3(1.8, 2.1, 0.6))
	_parasol(TEAL, Vector3(-1.8, 0.0, -0.7))


# --- The health centre ---

func _pool() -> void:
	_box(Vector3(4.6, 0.25, 3.2), WHITE, Vector3.ZERO)
	_box(Vector3(4.0, 0.08, 2.6), BLUE, Vector3(0.0, 0.2, 0.0))
	for k in 2:
		_box(Vector3(3.9, 0.06, 0.07), RED if k == 0 else YELLOW, Vector3(0.0, 0.27, -0.43 + k * 0.86))
	_box(Vector3(0.5, 0.08, 1.2), TEAL, Vector3(-2.0, 0.75, 0.0), Vector3(0.0, PI / 2.0, 0.0))
	_box(Vector3(0.3, 0.6, 0.3), WHITE, Vector3(-2.35, 0.2, 0.0))


func _clinic() -> void:
	_house(Vector3(3.6, 1.7, 2.6), WHITE, TEAL, Vector3(0.0, 0.0, 0.4))
	_box(Vector3(0.6, 1.2, 0.1), TEAL, Vector3(0.0, 0.0, -0.93))
	for x: float in [-1.15, 1.15]:
		_box(Vector3(0.8, 0.6, 0.08), BLUE, Vector3(x, 0.6, -0.93))
	_box(Vector3(0.24, 0.8, 0.12), GREEN, Vector3(0.0, 1.6, -1.05))
	_box(Vector3(0.8, 0.24, 0.12), GREEN, Vector3(0.0, 1.88, -1.05))


func _yoga() -> void:
	for row in 2:
		for k in 3:
			var at := Vector3(-1.6 + k * 1.6, 0.0, -0.9 + row * 1.9)
			_box(Vector3(0.75, 0.06, 1.5), PURPLE if (k + row) % 2 == 0 else PINK, at)
	_tree(Vector3(2.3, 0.0, 0.1), 0.75)
	_box(Vector3(1.0, 0.1, 0.5), WOOD, Vector3(-2.35, 0.35, 0.1), Vector3(0.0, PI / 2.0, 0.0))


func _hot_tubs() -> void:
	for tub: Array in [[Vector3(-1.2, 0.0, 0.7), 1.1], [Vector3(1.3, 0.0, 0.9), 0.95], [Vector3(0.2, 0.0, -1.1), 0.85]]:
		_round(tub[1], tub[1] * 0.95, 0.7, WOOD, tub[0])
		_round(tub[1] * 0.85, tub[1] * 0.85, 0.06, BLUE.lightened(0.2), tub[0] + Vector3.UP * 0.68)
		for k in 3:
			var puff: Vector3 = tub[0] + Vector3((k - 1) * 0.35, 1.05 + 0.3 * (k % 2), 0.1 * k)
			_ball(0.18, WHITE, puff)


# --- The school ---

func _classroom() -> void:
	_house(Vector3(3.6, 1.7, 2.6), RED, WHITE.darkened(0.15), Vector3(0.0, 0.0, 0.5))
	_box(Vector3(0.9, 1.4, 0.9), WHITE, Vector3(0.0, 1.8, -0.5))
	_round(0.0, 0.8, 0.7, RED.darkened(0.2), Vector3(0.0, 3.2, -0.5))
	_ball(0.22, YELLOW, Vector3(0.0, 2.75, -0.95))
	_box(Vector3(0.7, 1.2, 0.1), WOOD, Vector3(0.0, 0.0, -0.98))
	for x: float in [-1.2, 1.2]:
		_box(Vector3(0.8, 0.7, 0.08), WHITE, Vector3(x, 0.55, -0.83))


func _ball_court() -> void:
	_box(Vector3(4.6, 0.08, 3.4), ORANGE, Vector3.ZERO)
	_box(Vector3(0.08, 0.04, 3.2), WHITE, Vector3(0.0, 0.07, 0.0))
	for z: float in [-1.6, 1.6]:
		_box(Vector3(4.4, 0.04, 0.08), WHITE, Vector3(0.0, 0.07, z))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.08, 0.04, 3.2), WHITE, Vector3(side * 2.18, 0.07, 0.0))
		_round(0.06, 0.06, 1.9, STONE.darkened(0.3), Vector3(side * 2.2, 0.0, 0.0))
		_box(Vector3(0.08, 0.7, 1.0), WHITE, Vector3(side * 2.12, 1.6, 0.0))
		_round(0.28, 0.28, 0.06, RED, Vector3(side * 1.8, 1.7, 0.0))
	_ball(0.22, RED.darkened(0.1), Vector3(0.8, 0.3, -0.7))


## Four books on end.
func _library() -> void:
	var covers: Array[Color] = [RED, YELLOW, TEAL, PURPLE]
	for k in 4:
		var at := Vector3(-1.45 + k * 0.95, 0.0, 0.3)
		var high := 2.3 + 0.35 * (k % 2)
		_box(Vector3(0.85, high, 2.4), covers[k], at)
		_box(Vector3(0.6, 0.06, 2.2), WHITE, at + Vector3(0.0, high, 0.0))
		_box(Vector3(0.6, 0.35, 0.06), WHITE, at + Vector3(0.0, high * 0.62, -1.22))
	_box(Vector3(0.55, 1.1, 0.1), WOOD, Vector3(0.45, 0.0, -0.93))


func _beds() -> void:
	for row in 3:
		var z := -1.35 + row * 1.35
		_box(Vector3(4.2, 0.35, 0.95), WOOD, Vector3(0.0, 0.0, z))
		_box(Vector3(4.0, 0.06, 0.78), EARTH, Vector3(0.0, 0.33, z))
		for k in 7:
			var at := Vector3(-1.75 + k * 0.58, 0.5, z)
			match row:
				0: _ball(0.22, GREEN, at)
				1:
					_ball(0.2, GREEN.lightened(0.2), at)
					_ball(0.12, RED, at + Vector3(0.0, 0.2, -0.12))
				2: _round(0.0, 0.16, 0.45, ORANGE if k % 2 == 0 else GREEN, at + Vector3.DOWN * 0.12)
