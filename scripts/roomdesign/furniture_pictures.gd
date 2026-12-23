class_name FurniturePictures
extends Node
## Photographs each piece of furniture for the room designer's catalogue, in a small world
## of its own, from the front corner. One piece every few frames, those of the page that was
## opened last first; until its turn a piece has the flat drawing that came with its kit.

## The picture of `model` is ready.
signal taken(model: StringName)

const FRAMES_BETWEEN := 2

var catalog: FurnitureCatalog
var settings: RoomDesignerSettings

var _pictures := {}   # model -> ImageTexture
var _queue: Array[StringName] = []
var _asked := 0         # of those waiting, so many were asked for in frame `_asked_in`
var _asked_in := -1
var _busy := false
var _viewport := SubViewport.new()
var _camera := Camera3D.new()


func _ready() -> void:
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.size = settings.photo_size
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = settings.photo_ambient
	env.environment.ambient_light_energy = settings.photo_ambient_energy
	_viewport.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = settings.photo_sun_degrees
	sun.light_energy = settings.photo_sun_energy
	_viewport.add_child(sun)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_viewport.add_child(_camera)


## The picture of `model`, or its flat drawing while it waits its turn.
func picture(model: StringName) -> Texture2D:
	if _pictures.has(model):
		return _pictures[model]
	if _asked_in != Engine.get_process_frames():
		_asked_in = Engine.get_process_frames()
		_asked = 0
	_queue.erase(model)
	_queue.insert(mini(_asked, _queue.size()), model)
	_asked += 1
	_work()
	return catalog.icon(model)


func _work() -> void:
	# Nothing to photograph with in a headless run.
	if _busy or DisplayServer.get_name() == "headless":
		return
	_busy = true
	while not _queue.is_empty():
		var model: StringName = _queue.pop_front()
		await _take(model)
		taken.emit(model)
		for i in FRAMES_BETWEEN:
			await get_tree().process_frame
	_busy = false


func _take(model: StringName) -> void:
	var packed := catalog.scene(model)
	if packed == null:
		return
	var stage := Node3D.new()
	# Its own soft light, not the city's toon shading.
	stage.add_to_group(&"no_toon")
	var piece := packed.instantiate() as Node3D
	piece.position = catalog.info(model).offset
	stage.add_child(piece)
	_viewport.add_child(stage)
	_aim(catalog.info(model).size)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_pictures[model] = ImageTexture.create_from_image(_viewport.get_texture().get_image())
	stage.queue_free()


## Fill the picture with a box of `size` standing on the ground.
func _aim(size: Vector3) -> void:
	var from := settings.photo_from_degrees
	if size.y < settings.photo_flat * maxf(size.x, size.z):
		from.x = settings.photo_flat_degrees
	_camera.rotation_degrees = from
	var middle := Vector3.UP * size.y / 2.0
	var turn := _camera.basis
	var half := size / 2.0
	var wide := absf(turn.x.x) * half.x + absf(turn.x.y) * half.y + absf(turn.x.z) * half.z
	var tall := absf(turn.y.x) * half.x + absf(turn.y.y) * half.y + absf(turn.y.z) * half.z
	var aspect := float(settings.photo_size.x) / settings.photo_size.y
	_camera.size = 2.0 * maxf(tall, wide / aspect) * settings.photo_margin
	_camera.position = middle + turn.z * (size.length() + 1.0)
	_camera.far = 2.0 * size.length() + 4.0
