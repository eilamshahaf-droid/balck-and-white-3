class_name SillPictures
extends Node
## A photograph of each thing that hangs under a window, taken once, when first asked for.

const D: DollhouseSettings = preload("res://data/dollhouse.tres")
const SIDE := 256

signal taken

var _pictures: Dictionary[StringName, Texture2D] = {}   # null while it is being taken
var _queue: Array[SillKind] = []
var _viewport := SubViewport.new()
var _camera := Camera3D.new()
var _stage := MeshInstance3D.new()


func _ready() -> void:
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.size = Vector2i.ONE * SIDE
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = D.ambient
	env.environment.ambient_light_energy = 0.9
	_viewport.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	_viewport.add_child(sun)
	_camera.fov = 24.0
	_viewport.add_child(_camera)
	_stage.add_to_group(&"no_toon")
	_viewport.add_child(_stage)


func picture(kind: SillKind) -> Texture2D:
	if not _pictures.has(kind.id) and DisplayServer.get_name() != "headless":
		_pictures[kind.id] = null
		_queue.append(kind)
		if _queue.size() == 1:
			_work()
	return _pictures.get(kind.id)


func _work() -> void:
	while not _queue.is_empty():
		var kind := _queue[0]
		_stage.mesh = SillModels.mesh(kind.file(0))
		_stage.material_override = SillModels.paint()
		var box := _stage.mesh.get_aabb()
		var away := box.size.length() / (2.0 * tan(deg_to_rad(_camera.fov / 2.0))) * 0.92
		var middle := box.get_center()
		_camera.look_at_from_position(middle + Vector3(0.45, 0.4, 1.0).normalized() * away, middle)
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var image := _viewport.get_texture().get_image()
		image.generate_mipmaps()
		_pictures[kind.id] = ImageTexture.create_from_image(image)
		_queue.pop_front()
		taken.emit()
