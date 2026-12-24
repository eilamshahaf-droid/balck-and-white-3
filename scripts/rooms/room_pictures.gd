class_name RoomPictures
extends Node
## Photographs each kind of room for the room editor: builds it once as a little open box
## with the furniture it was given in the room designer, in a world of its own, takes one
## picture a floor from in front and keeps it. A room is only pictured when it is first
## asked for, one floor a frame, so opening the editor never hitches.

## The picture of room kind `id` is ready.
signal taken(id: StringName)

const STAIRS := &"stairs"
const STAIRS_ABOVE := &"stairs_above"   # nothing stands under it
const SHRINE := &"shrine"
const SHRINE_LOOKS := 4
const ROW := &"row"   # on a piece of furniture: the floor it stands on

## A picture to take: a kind of room, for you or as tenants have had it since long ago.
class Shot:
	var kind: RoomKind
	var old := false

	func _init(k: RoomKind, o: bool) -> void:
		kind = k
		old = o

	static func key(k: RoomKind, o: bool) -> StringName:
		return StringName(k.id + "_old") if o else k.id


var settings: DollhouseSettings
## Which of its looks the statue in the Shrine has now (Shrine.look): a room of its own for each.
var look := 0

var _designer: RoomDesignerSettings = load("res://data/room_designer.tres")
var _finishes: RoomFinishes = load("res://data/room_finishes.tres")
var _store := DesignStore.new(_designer)
var _catalog := FurnitureCatalog.new(_designer)
var _old := RoomFinishes.new()   # the one paper and floor of the tenants who stay
var _stairs: RoomKind
var _stairs_above: RoomKind
var _looks: Array[RoomKind] = []   # the Shrine as it looks each time, once it was asked for
var _pictures := {}   # Shot.key() -> ImageTexture
var _asked := {}      # and those asked for
var _people := {}     # room kind id -> Array[Vector2]
var _queue: Array[Shot] = []
var _busy := false
var _viewport := SubViewport.new()
var _camera := Camera3D.new()


func _init(s: DollhouseSettings) -> void:
	settings = s
	_stairs = _place(STAIRS, settings.stairs_wall)
	_stairs_above = _place(STAIRS_ABOVE, settings.stairs_wall)


func _ready() -> void:
	_old.papers = [_tinted(_finishes.paper(settings.tenant_paper), settings.tenant_paper_tint)]
	_old.floors = [_tinted(_finishes.ground(settings.tenant_floor), settings.tenant_floor_tint)]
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


## The picture of `kind` over the box round its cells (clear where it has none), or null
## while it is being taken; `old` as its tenants have it.
func picture(kind: RoomKind, old := false) -> Texture2D:
	var key := Shot.key(kind, old)
	if not _pictures.has(key) and not _asked.has(key):
		_asked[key] = true
		_queue.append(Shot.new(kind, old))
		_work()
	return _pictures.get(key)


## The picture of `piece` as it is now.
func of_piece(piece: BuildingLayout.Piece) -> Texture2D:
	if piece.kind.id != SHRINE:
		return picture(piece.kind, piece.tenant)
	if _looks.is_empty():
		for k in SHRINE_LOOKS:
			var kind: RoomKind = piece.kind.duplicate()
			kind.id = SHRINE if k == 0 else StringName("%s_%d" % [SHRINE, k])
			_looks.append(kind)
			picture(kind)
	return picture(_looks[look])


## Is one being taken, or waiting to be.
func is_busy() -> bool:
	return _busy


## Where the people of `kind` stand in its design, x in places and y in floors; empty where it
## doesn't say.
func people_of(kind: RoomKind) -> Array[Vector2]:
	if not _people.has(kind.id):
		var out: Array[Vector2] = []
		for p in _store.furnished(kind).people:
			out.append(p / Vector2(_designer.bay_width, 1.0))
		_people[kind.id] = out
	return _people[kind.id]


## The picture of one flight of the staircase, from floor `level` to the next.
func stairs(level: int) -> Texture2D:
	return picture(_stairs if level == 0 else _stairs_above)


## Somewhere that isn't a room the player fits.
static func _place(id: StringName, color: Color) -> RoomKind:
	var kind := RoomKind.new()
	kind.id = id
	kind.color = color
	kind.cells = [Vector2i.ZERO]
	return kind


func _tinted(finish: RoomFinish, tint: Color) -> RoomFinish:
	var out: RoomFinish = finish.duplicate()
	out.tint = tint
	return out


func _work() -> void:
	# There is nothing to look at, nor a renderer to look with, in a headless run.
	if _busy or DisplayServer.get_name() == "headless":
		return
	_busy = true
	while not _queue.is_empty():
		var shot: Shot = _queue.pop_front()
		await _take(shot)
		taken.emit(shot.kind.id)
	_busy = false


func _take(asked: Shot) -> void:
	var kind := asked.kind
	var bay := _designer.bay_width
	var storey := _designer.floor_height
	var px := settings.picture_width
	var high := roundi(px * storey / bay)
	var box := box_of(kind)
	var stage := _build(kind, _old if asked.old else _finishes)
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
		# Nothing casts a shadow through a floor: only this one's furniture stands there.
		for piece in stage.get_children():
			piece.visible = piece.get_meta(ROW, row) == row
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
	_pictures[Shot.key(kind, asked.old)] = ImageTexture.create_from_image(whole)


## Bays across and floors up of the box round `kind`'s cells.
static func box_of(kind: RoomKind) -> Vector2i:
	var box := Vector2i.ZERO
	for c in kind.cells:
		box = box.max(c + Vector2i.ONE)
	return box


## The open box of `kind` in one of `finishes`, its left edge at x = 0, its ground floor at y = 0.
func _build(kind: RoomKind, finishes: RoomFinishes) -> Node3D:
	var stage := Node3D.new()
	# Its own soft light, not the city's toon shading.
	stage.add_to_group(&"no_toon")
	var design := _store.furnished(kind)
	FurnitureSpots.bring_in(design, kind, _catalog)
	var shell := RoomShell.new(kind, design, finishes, _designer)
	shell.lighten(1, settings.dark_wall_light)
	stage.add_child(shell)
	for o in design.items:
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
	holder.set_meta(ROW, o.row)
	holder.position = Vector3(o.x, o.row * _designer.floor_height + o.y, o.z)
	holder.rotation.y = -o.rot * PI / 2.0
	holder.scale = Vector3.ONE * o.scale * _catalog.scale_of(o.model)
	stage.add_child(holder)
