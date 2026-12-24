class_name PlotPictures
extends Node
## Photographs of the special plots for the papers about them, each taken once, when first asked
## for: the empty lawn, a lawn with all of one kind on it, and a single piece.

const D: DollhouseSettings = preload("res://data/dollhouse.tres")
const ALL := -1

## The picture somebody waited for is ready.
signal taken

var settings: PlotSettings

var _pictures := {}   # [kind id, place] -> ImageTexture, null while it is being taken
var _queue: Array[Array] = []
var _busy := false
var _viewport := SubViewport.new()
var _camera := Camera3D.new()


func _init(s: PlotSettings) -> void:
	settings = s


func _ready() -> void:
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.size = settings.picture
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = settings.picture_street
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = D.ambient
	env.environment.ambient_light_energy = settings.picture_ambient
	_viewport.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, 150.0, 0.0)
	sun.light_energy = settings.picture_sun
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	_viewport.add_child(sun)
	_camera.fov = 30.0
	_viewport.add_child(_camera)


## All of `kind` on a lawn, or only the piece for `place`; the empty lawn without a kind. Null
## while it is being taken.
func picture(kind: PlotKind, place := ALL) -> Texture2D:
	var key := [kind.id if kind else &"", place]
	if not _pictures.has(key):
		_pictures[key] = null
		_queue.append([key, kind, place])
		_work()
	return _pictures[key]


func _work() -> void:
	if _busy or DisplayServer.get_name() == "headless":
		return
	_busy = true
	while not _queue.is_empty():
		var asked: Array = _queue.pop_front()
		var stage := _build(asked[1], asked[2])
		_viewport.add_child(stage)
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var image := _viewport.get_texture().get_image()
		stage.queue_free()
		image.generate_mipmaps()
		_pictures[asked[0]] = ImageTexture.create_from_image(image)
		taken.emit()
	_busy = false


func _build(kind: PlotKind, place: int) -> Node3D:
	var stage := Node3D.new()
	stage.add_to_group(&"no_toon")   # its own soft light, not the city's
	var size := settings.picture_plot
	var part := (size - Vector2.ONE * settings.path_width * 3.0) / 2.0
	var middle := Vector3.ZERO
	var far := settings.picture_from
	if place == ALL:
		_put(stage, PlotLawn.path_mesh(size, settings), settings.path_color, middle)
	else:
		far *= 0.5
		size = part * 1.6
	_put(stage, SharedMeshes.box(Vector3(size.x, 0.02, size.y)), settings.grass, middle)
	for n in Plots.PLACES:
		if kind and place in [ALL, n]:
			var off := (part + Vector2.ONE * settings.path_width) / 2.0
			var at := PlotLawn.place_offset(n, off) if place == ALL else Vector3.ZERO
			_put(stage, PlotModels.mesh(kind.id, n), Color.WHITE, at, true)
	_camera.position = Vector3(-0.45, 1.0, -1.0).normalized() * far
	_camera.look_at_from_position(_camera.position, Vector3(0.0, 0.6, 0.0))
	return stage


func _put(stage: Node3D, mesh: Mesh, color: Color, at: Vector3, tinted := false) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.vertex_color_use_as_albedo = tinted
	paint.vertex_color_is_srgb = tinted
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint
	part.position = at
	stage.add_child(part)
