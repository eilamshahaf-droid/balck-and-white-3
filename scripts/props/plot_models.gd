class_name PlotModels
extends RefCounted
## The Artist's pieces for a special plot (Plots), household things as large as houses: one mesh
## and one picture each. A piece stands round its own middle and is about 5 by 4 metres; its
## front is -z.

const TRIED: Shader = preload("res://shaders/tried_piece.gdshader")
const FOLDER := "res://assets/models/plots/%s.glb"
const FILES: Dictionary[StringName, Array] = {
	&"park": ["pond", "bandstand", "playground", "kiosk"],
	&"mall": ["corner_store", "fountain", "department_store", "ice_cream_stand"],
	&"health": ["pool", "clinic", "yoga_lawn", "hot_tubs"],
	&"school": ["classroom", "ball_court", "library", "vegetable_beds"],
}

static var _made := {}   # kind id and place -> Mesh
static var _paints := {}   # kind id, place and how solid -> Material


## Have them all in memory before anybody asks (WarmUp).
static func load_all() -> void:
	for kind in FILES:
		for place in FILES[kind].size():
			paint(kind, place)


static func mesh(kind: StringName, place: int) -> Mesh:
	var key := [kind, place]
	if not _made.has(key):
		var scene := (load(FOLDER % FILES[kind][place]) as PackedScene).instantiate()
		_made[key] = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		scene.free()
	return _made[key]


## What that piece is painted with. Less than 1.0 `solid` it is only tried out: seen through,
## but not its own inside.
static func paint(kind: StringName, place: int, solid := 1.0) -> Material:
	var key := [kind, place, solid]
	if not _paints.has(key):
		var picture := (mesh(kind, place).surface_get_material(0) as BaseMaterial3D).albedo_texture
		_paints[key] = _toy(picture) if solid >= 1.0 else _tried(picture, solid)
	return _paints[key]


static func _toy(picture: Texture2D) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_texture = picture
	return look


static func _tried(picture: Texture2D, solid: float) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = TRIED
	look.set_shader_parameter(&"picture", picture)
	look.set_shader_parameter(&"solid", solid)
	# After the art style's blur, which knows nothing of what is seen through and covers it.
	look.render_priority = Material.RENDER_PRIORITY_MAX
	return look
