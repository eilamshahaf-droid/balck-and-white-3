class_name RoomPictures
extends Node
## Photographs each kind of room for the room editor: builds it once as a little open box
## with the furniture it was given in the room designer, in a world of its own, takes one
## picture a floor from in front and keeps it. A room is only pictured when it is first
## asked for, one floor a frame, so opening the editor never hitches.

## The picture of room kind `id` is ready.
signal taken(id: StringName)

const PLAIN := &"plain"
const WALL := 0.08

var settings: DollhouseSettings

var _designer: RoomDesignerSettings = load("res://data/room_designer.tres")
var _store := DesignStore.new(_designer)
var _catalog := FurnitureCatalog.new(_designer)
var _plain := RoomKind.new()
var _pictures := {}   # room kind id -> ImageTexture
var _asked := {}      # room kind id -> true
var _queue: Array[RoomKind] = []
var _busy := false
var _viewport := SubViewport.new()
var _camera := Camera3D.new()
var _stripes: ImageTexture


func _init(s: DollhouseSettings) -> void:
	settings = s


func _ready() -> void:
	_plain.id = PLAIN
	_plain.color = settings.plain_wall
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = settings.ambient
	env.environment.ambient_light_energy = settings.ambient_energy
	_viewport.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(settings.sun_degrees.x, settings.sun_degrees.y, 0.0)
	sun.light_color = settings.sun
	sun.light_energy = settings.sun_energy
	sun.shadow_enabled = true
	sun.shadow_opacity = settings.sun_shadow
	sun.directional_shadow_max_distance = settings.picture_distance + _designer.depth * 2.0
	_viewport.add_child(sun)
	_viewport.add_child(_camera)
	var stripe := Image.create(2, 1, false, Image.FORMAT_RGB8)
	stripe.set_pixel(0, 0, Color.WHITE)
	stripe.set_pixel(1, 0, Color.WHITE.darkened(0.07))
	_stripes = ImageTexture.create_from_image(stripe)


## The picture of `kind` over the box round its cells (clear where it has none), or null
## while it is being taken.
func picture(kind: RoomKind) -> Texture2D:
	if not _pictures.has(kind.id) and not _asked.has(kind.id):
		_asked[kind.id] = true
		_queue.append(kind)
		_work()
	return _pictures.get(kind.id)


## The picture of a plain flat: a place nobody has fitted a room into.
func plain() -> Texture2D:
	return picture(_plain)


func _work() -> void:
	# There is nothing to look at, nor a renderer to look with, in a headless run.
	if _busy or DisplayServer.get_name() == "headless":
		return
	_busy = true
	while not _queue.is_empty():
		var kind: RoomKind = _queue.pop_front()
		await _take(kind)
		taken.emit(kind.id)
	_busy = false


func _take(kind: RoomKind) -> void:
	var bay := _designer.bay_width
	var storey := _designer.floor_height
	var px := settings.picture_width
	var high := roundi(px * storey / bay)
	var box := box_of(kind)
	var stage := _build(kind)
	_viewport.add_child(stage)
	var whole := Image.create(box.x * px, box.y * high, false, Image.FORMAT_RGBA8)
	for row in box.y:
		var first := box.x
		var last := -1
		for c in kind.cells:
			if c.y == row:
				first = mini(first, c.x)
				last = maxi(last, c.x)
		var bays := last - first + 1
		_viewport.size = Vector2i(bays * px, high)
		# The near plane is the room's open front, so the picture is exactly its opening.
		var eye := storey * settings.picture_height
		_camera.position = Vector3((first + bays / 2.0) * bay, row * storey + eye,
				_designer.depth / 2.0 + settings.picture_distance)
		_camera.set_frustum(storey, Vector2(0.0, storey / 2.0 - eye), settings.picture_distance,
				settings.picture_distance + _designer.depth * 2.0)
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var shot := _viewport.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		whole.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()),
				Vector2i(first * px, (box.y - 1 - row) * high))
	stage.queue_free()
	whole.generate_mipmaps()
	_pictures[kind.id] = ImageTexture.create_from_image(whole)


## Bays across and floors up of the box round `kind`'s cells.
static func box_of(kind: RoomKind) -> Vector2i:
	var box := Vector2i.ZERO
	for c in kind.cells:
		box = box.max(c + Vector2i.ONE)
	return box


## The open box of `kind`, its left edge at x = 0, its ground floor at y = 0.
func _build(kind: RoomKind) -> Node3D:
	var stage := Node3D.new()
	# Its own soft light, not the city's toon shading.
	stage.add_to_group(&"no_toon")
	var bay := _designer.bay_width
	var storey := _designer.floor_height
	var deep := _designer.depth
	var paper := _material(kind.color.lerp(Color.WHITE, settings.stripe_light), _stripes,
			Vector3(bay / settings.stripe_metres, 1.0, 1.0))
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var planks := _material(Color.WHITE, settings.wood,
			Vector3(bay, deep, 1.0) / settings.wood_metres)
	var side := _material(kind.color.darkened(settings.side_shade))
	for c in kind.cells:
		var corner := Vector3(c.x * bay, c.y * storey, 0.0)
		var wall := QuadMesh.new()
		wall.size = Vector2(bay, storey)
		_add(stage, wall, paper, corner + Vector3(bay / 2.0, storey / 2.0, -deep / 2.0))
		var ground := PlaneMesh.new()
		ground.size = Vector2(bay, deep)
		_add(stage, ground, planks, corner + Vector3(bay / 2.0, 0.0, 0.0))
		for step: int in [0, 1]:
			if not kind.cells.has(c + Vector2i(step * 2 - 1, 0)):
				var end := BoxMesh.new()
				end.size = Vector3(WALL, storey, deep)
				_add(stage, end, side, corner + Vector3(step * bay, storey / 2.0, 0.0))
	for o in _store.furnished(kind).items:
		_stand(stage, o)
	return stage


func _stand(stage: Node3D, o: RoomDesign.Item) -> void:
	var packed := _catalog.scene(o.model)
	if packed == null:
		return
	var holder := Node3D.new()
	var model := packed.instantiate() as Node3D
	model.position = _catalog.info(o.model).offset
	holder.add_child(model)
	holder.position = Vector3(o.x, o.row * _designer.floor_height + o.y, o.z)
	holder.rotation.y = -o.rot * PI / 2.0
	holder.scale = Vector3.ONE * o.scale * _catalog.scale_of(o.model)
	stage.add_child(holder)


func _add(stage: Node3D, mesh: PrimitiveMesh, mat: Material, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	mesh.material = mat
	node.mesh = mesh
	node.position = at
	# The walls stand in nobody's light: only the furniture casts shadows.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(node)


func _material(color: Color, texture: Texture2D = null, tiles := Vector3.ONE) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = texture
	mat.uv1_scale = tiles
	mat.roughness = 1.0
	return mat
