class_name StreetModels
extends RefCounted
## The Artist's things for the street of a block that was won (assets/models/street): one mesh for each node of a file, and one
## picture for all of them. Their front is +z.

const FOLDER := "res://assets/models/street/%s.glb"

static var _meshes := {}   # file -> node -> Mesh
static var _paints: Dictionary[StringName, StandardMaterial3D] = {}


static func mesh(file: StringName, node: StringName) -> Mesh:
	if not _meshes.has(file):
		var scene := (load(FOLDER % file) as PackedScene).instantiate()
		var found := {}
		for piece: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			found[StringName(piece.name)] = piece.mesh
		scene.free()
		_meshes[file] = found
	return _meshes[file][node]


static func paint(file: StringName) -> StandardMaterial3D:
	if not _paints.has(file):
		var some := mesh(file, _any_of(file))
		var look := StandardMaterial3D.new()
		look.albedo_texture = (some.surface_get_material(0) as BaseMaterial3D).albedo_texture
		_paints[file] = look
	return _paints[file]


## A node that shows `name` of `file`, drawn together with all others of it, or `alone`.
static func part(file: StringName, node: StringName, alone := false) -> MeshInstance3D:
	var out: MeshInstance3D = MeshInstance3D.new() if alone else BatchedMesh.new()
	out.mesh = mesh(file, node)
	out.material_override = paint(file)
	return out


static func _any_of(file: StringName) -> StringName:
	return {&"cafe": &"cup", &"washing": &"shirt", &"band": &"stage", &"statues": &"small_foot", &"stamp": &"stamp",
			&"queue": &"post"}[file]
