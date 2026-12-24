class_name SillModels
extends RefCounted
## The Artist's things that hang under a window (Sills): their meshes and the one paint of them all. The back is on the
## wall at z = 0, the window's lower edge at y = 0, the front is +z.

const FOLDER := "res://assets/models/sills/%s.glb"

static var _parts := {}   # file -> its meshes by name
static var _paint: StandardMaterial3D


static func mesh(file: String, part := "") -> Mesh:
	if not _parts.has(file):
		_parts[file] = {}
		var scene := (load(FOLDER % file) as PackedScene).instantiate()
		for one: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			_parts[file][String(one.name)] = one.mesh
		scene.free()
	return _parts[file].get(part if part else file)


static func paint() -> Material:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.albedo_texture = (mesh("air").surface_get_material(0) as BaseMaterial3D).albedo_texture
	return _paint
