class_name StudioPictures
extends Node
## Photographs of things for the papers about them, each taken once, when first asked for, in a small world of its own with a
## soft light. Whoever makes one says what stands before the camera (`_build`).

const D: DollhouseSettings = preload("res://data/dollhouse.tres")

## The picture somebody waited for is ready.
signal taken

var _pictures := {}   # what was asked for -> ImageTexture, null while it is being taken
var _queue: Array = []
var _busy := false
var _viewport := SubViewport.new()
var _camera := Camera3D.new()
var _light := DirectionalLight3D.new()   # as the city's sun stands (ArtStyle), unless whoever makes one says else
var _size := Vector2i.ONE
var _street := Color.BLACK
var _ambient := 1.0
var _sun := 1.0


## Pictures of `size`, with `street` behind everything.
func _init(size: Vector2i, street: Color, ambient: float, sun: float) -> void:
	_size = size
	_street = street
	_ambient = ambient
	_sun = sun


func _ready() -> void:
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.size = _size
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = _street
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = D.ambient
	env.environment.ambient_light_energy = _ambient
	_viewport.add_child(env)
	_light.light_energy = _sun
	_viewport.add_child(_light)
	_camera.fov = 30.0
	_viewport.add_child(_camera)


## The picture of `what`; null while it is being taken.
func _ask(what: Variant) -> Texture2D:
	if not _pictures.has(what):
		_pictures[what] = null
		_queue.append(what)
		_work()
	return _pictures[what]


func _work() -> void:
	if _busy or DisplayServer.get_name() == "headless":
		return
	_busy = true
	while not _queue.is_empty():
		var asked: Variant = _queue.pop_front()
		var stage := Node3D.new()
		stage.add_to_group(&"no_toon")   # its own soft light, not the city's
		_viewport.add_child(stage)
		_build(asked, stage)
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var image := _viewport.get_texture().get_image()
		stage.queue_free()
		image.generate_mipmaps()
		_pictures[asked] = ImageTexture.create_from_image(image)
		taken.emit()
	_busy = false


## Put `what` on the `stage`, and the camera before it.
func _build(_what: Variant, _stage: Node3D) -> void:
	pass


func _flat(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	return paint


func _put(stage: Node3D, mesh: Mesh, paint: Material, at: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint
	part.position = at
	stage.add_child(part)
