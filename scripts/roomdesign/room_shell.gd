class_name RoomShell
extends Node3D
## The box a room stands in, its front open: back and side walls in their wallpaper, floors
## in theirs. The cut edges, seen from the front, are always in the colour of the room's
## kind, so any paper still says what the room is. x = 0 is its left edge, y = 0 its ground
## floor, z = 0 the middle of its depth. The room designer and the pictures in the game
## both show this one.

const WALL := 0.12
const SLAB := 0.15
## The paper stands this far before the wall it is on.
const PASTE := 0.004

## The side walls, each with the way it faces outward: -1 left or 1 right.
var sides: Dictionary[Node3D, int] = {}

var _settings: RoomDesignerSettings
var _paper: StandardMaterial3D
var _side: StandardMaterial3D
var _ground: StandardMaterial3D
var _edge := StandardMaterial3D.new()


func _init(kind: RoomKind, design: RoomDesign, finishes: RoomFinishes, s: RoomDesignerSettings) -> void:
	_settings = s
	_edge.albedo_color = kind.color
	_edge.roughness = 1.0
	_paper = _material(finishes.paper(design.paper), kind)
	_side = _paper.duplicate()
	_side.albedo_color = _paper.albedo_color.darkened(s.side_shade)
	_ground = _material(finishes.ground(design.ground), kind)
	for c in kind.cells:
		_build_place(c, kind)


## What the picture of `finish` is coloured with in a room of `kind`.
static func color_of(finish: RoomFinish, kind: RoomKind, s: RoomDesignerSettings) -> Color:
	if not finish.in_kind_color:
		return finish.tint
	return finish.tint * kind.color.lerp(Color.WHITE, s.paper_light)


## The side walls on the side `way` (-1 left, 1 right) shine by themselves, `share` of their
## paper's colour: a second sun would shine on the other walls too.
func lighten(way: int, share: float) -> void:
	for wall: Node3D in sides:
		if sides[wall] != way:
			continue
		var paper := (wall.get_child(-1) as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
		paper.emission_enabled = true
		paper.emission = paper.albedo_color
		paper.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		paper.emission_texture = paper.albedo_texture
		paper.emission_energy_multiplier = share


func _build_place(c: Vector2i, kind: RoomKind) -> void:
	var bay := _settings.bay_width
	var storey := _settings.floor_height
	var deep := _settings.depth
	var at := Vector3(c.x * bay, c.y * storey, 0.0)
	_block(self, Vector3(bay, storey, WALL), at + Vector3(bay / 2.0, storey / 2.0, -(deep + WALL) / 2.0))
	_sheet(self, Vector2(bay, storey), _paper, at + Vector3(bay / 2.0, storey / 2.0, -deep / 2.0 + PASTE),
			Vector3.ZERO, c.x * bay)
	_block(self, Vector3(bay, SLAB, deep), at + Vector3(bay / 2.0, -SLAB / 2.0, 0.0))
	_sheet(self, Vector2(bay, deep), _ground, at + Vector3(bay / 2.0, PASTE, 0.0),
			Vector3(-PI / 2.0, 0.0, 0.0), c.x * bay)
	for way: int in [-1, 1]:
		if kind.cells.has(c + Vector2i(way, 0)):
			continue
		var wall := Node3D.new()
		wall.position = at + Vector3((way + 1) * bay / 2.0, storey / 2.0, 0.0)
		add_child(wall)
		sides[wall] = way
		_block(wall, Vector3(WALL, storey + SLAB, deep + WALL), Vector3(way * WALL / 2.0, -SLAB / 2.0, -WALL / 2.0))
		_sheet(wall, Vector2(deep, storey), _side, Vector3(-way * PASTE, 0.0, 0.0),
				Vector3(0.0, -way * PI / 2.0, 0.0), 0.0)


func _block(on: Node3D, size: Vector3, at: Vector3) -> void:
	var box := BoxMesh.new()
	box.size = size
	_add(on, box, _edge, at)


## A flat piece of `mat`, whose pattern runs on from `along` metres.
func _sheet(on: Node3D, size: Vector2, mat: StandardMaterial3D, at: Vector3, turned: Vector3,
		along: float) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var metres: Vector2 = mat.get_meta(&"metres")
	var own := mat.duplicate() as StandardMaterial3D
	own.uv1_scale = Vector3(size.x / metres.x, size.y / metres.y, 1.0)
	# From the bottom up: under a low ceiling a paper keeps its skirting and loses its top.
	own.uv1_offset = Vector3(fposmod(along / metres.x, 1.0), fposmod(-own.uv1_scale.y, 1.0), 0.0)
	_add(on, quad, own, at).rotation = turned


func _add(on: Node3D, mesh: PrimitiveMesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	mesh.material = mat
	node.mesh = mesh
	node.position = at
	# The walls stand in nobody's light: only the furniture casts shadows.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(node)
	return node


func _material(finish: RoomFinish, kind: RoomKind) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color_of(finish, kind, _settings)
	mat.albedo_texture = finish.texture
	mat.normal_enabled = finish.normal != null
	mat.normal_texture = finish.normal
	mat.roughness = 1.0
	mat.set_meta(&"metres", finish.metres)
	return mat
