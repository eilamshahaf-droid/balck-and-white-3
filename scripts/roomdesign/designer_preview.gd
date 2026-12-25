class_name DesignerPreview
extends Control
## The room designer's view, in 3D, over the whole mat: with a model in the hand, click a
## floor to put it there (or drag one in from the drawer), half there while the hand looks for a
## place; with the hand empty, click an item and drag it across
## its floor (left and right, back and front), or click where on that floor it goes. Floor furniture takes whole squares of the
## grid drawn on the floors and never overlaps (FurnitureSpots); pictures slide along the
## back wall; small things snap finer. Drag the mat to turn the room, the wheel zooms, a double
## click on the mat brings the first view back; on a phone two fingers zoom and a double tap
## goes close to one storey.

signal edit_started
signal edited
signal picked(item: RoomDesign.Item)
signal placed(item: RoomDesign.Item)
## The piece from the drawer was put back without going in the room.
signal put_down
## The room was turned or zoomed.
signal turned
## The picked piece, or the way it is looked at, moved on the screen.
signal marks_moved

const Sfx := preload("res://scripts/sfx.gd")

const ORBIT_SPEED := 0.01
const ZOOM_STEP := 0.08
const ZOOM_NEAR := 0.3
const ZOOM_FAR := 2.5
const MIN_PITCH := -0.1
const MAX_PITCH := 1.3
const ABOVE_FLOOR := 0.02   # what is drawn on a floor, over it

var settings: RoomDesignerSettings
var catalog: FurnitureCatalog
var finishes: RoomFinishes
var kind: RoomKind
var design: RoomDesign
var selected: RoomDesign.Item
var armed: StringName = &""
## Where on the screen the room has to fit.
var place := Rect2():
	set(v):
		place = v
		_look()
## Whether the floors show their squares.
var shows_grid := true:
	set(v):
		shows_grid = v
		_lines.visible = v
## Fingers, not a mouse.
var touch := false

var _viewport := SubViewport.new()
var _camera := RoomCamera.new()
var _room := Node3D.new()
var _lines := Node3D.new()
var _nodes := {}   # item -> its Node3D
var _shell: RoomShell
var _marks := PieceMarks.new()
var _squares := MeshInstance3D.new()
var _squares_paint := StandardMaterial3D.new()
var _framed: RoomKind   # what the view was last set to show
var _near_row := -1   # the storey looked at from close by; -1 for the whole room
var _orbiting := false
var _orbit_at := Vector2.ZERO   # where the hand was when the room last turned
var _turned := false
var _moving: RoomDesign.Item
var _move_y := 0.0
var _grab := Vector2.ZERO
var _moved := false
var _sent: RoomDesign.Item   # picked when the hand came down beside it: a click there sends it over
var _refused := Rect2()   # the squares the hand wants and can't have, and on which floor
var _refused_row := 0
var _pinch := Pinch.new()
var _tap := Vector2.INF    # where a finger came down that has done nothing yet: a second may come
var _ghost := Node3D.new()   # the piece in the hand, half there
var _ghost_of := &""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true   # the room stands on the cutting mat
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.82, 0.78)
	env.environment.ambient_light_energy = settings.sky_energy
	_viewport.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.45, 0.0)
	sun.light_energy = settings.sun_energy
	_viewport.add_child(sun)
	_camera.fov = settings.view_fov
	_camera.yaw = settings.view_yaw
	_camera.pitch = settings.view_pitch_floor
	_camera.spare = settings.view_spare
	_viewport.add_child(_camera)
	_viewport.add_child(_room)
	_viewport.add_child(_lines)
	_viewport.add_child(_ghost)
	_squares_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_squares_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	sheet.material = _squares_paint
	_squares.mesh = sheet
	_squares.visible = false
	_squares_paint.albedo_color = settings.squares_good
	_viewport.add_child(_squares)
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_marks)
	mouse_exited.connect(_forget_trial)
	resized.connect(_resize)
	_resize()


## The room, and its shadow on the mat.
func _draw() -> void:
	var picture := _viewport.get_texture()
	draw_texture_rect(picture, Rect2(settings.shadow_offset, size), false, settings.shadow_color)
	draw_texture_rect(picture, Rect2(Vector2.ZERO, size), false)


## As many pixels as the window has there, not as the screen was drawn for.
func _resize() -> void:
	_viewport.size = Vector2i((size * get_viewport_transform().get_scale()).max(Vector2.ONE))
	queue_redraw()
	_look()


## Look at the room from `pitch` above, tipping there; never while a piece is held.
func tip(pitch: float) -> void:
	if _moving == null:
		_camera.tip(pitch, settings.view_seconds, _look)


## Build the room and its furniture again from the design.
func rebuild() -> void:
	for child in _room.get_children() + _lines.get_children():
		child.queue_free()
	_nodes.clear()
	if kind == null:
		return
	_shell = null
	dress(design)
	for c in kind.cells:
		_lines.add_child(FloorSquares.new(c, _width(), settings))
	for o in design.items:
		var packed := catalog.scene(o.model)
		if packed == null:
			continue
		var holder := Node3D.new()
		var model := packed.instantiate() as Node3D
		model.position = catalog.info(o.model).offset
		holder.add_child(model)
		_room.add_child(holder)
		_nodes[o] = holder
		_place(o)
	if kind != _framed:
		_framed = kind
		_near_row = -1
		_camera.zoom = 1.0
	refresh_selection()
	_look()


## The walls and floors in the wallpaper and floor of `look`, which may be one that is
## only being looked at.
func dress(look: RoomDesign) -> void:
	if _shell:
		_shell.queue_free()
	_shell = RoomShell.new(kind, look, finishes, settings)
	_shell.position.x = -_width() / 2.0
	_room.add_child(_shell)
	_hide_near_walls()


## Move item `o`'s model to where the design says.
func _place(o: RoomDesign.Item) -> void:
	var holder: Node3D = _nodes.get(o)
	if holder == null:
		return
	_set_down(holder, o)


## Stand `holder` where the design says `o` is.
func _set_down(holder: Node3D, o: RoomDesign.Item) -> void:
	holder.position = Vector3(o.x - _width() / 2.0, o.row * settings.floor_height + o.y, o.z)
	holder.rotation.y = -o.rot * PI / 2.0
	holder.scale = Vector3.ONE * o.scale * catalog.scale_of(o.model)


func refresh_selection() -> void:
	if selected and _nodes.has(selected):
		_place(selected)
	_show_squares()
	_mark()


## The line round the picked piece, or round where the one in the hand would be (`trial`).
func _mark(trial: RoomDesign.Item = null) -> void:
	var seen := PackedVector2Array()
	var o := trial if trial else selected
	if o and (trial or _nodes.has(o)):
		var box := RoomAim.box_of(o, catalog)
		box.position.x -= _width() / 2.0
		for k in 8:
			seen.append(_seen(box.get_endpoint(k)))
	_marks.surround(seen, _refused.has_area())
	_marks.forbid(_seen_squares() if _refused.has_area() else PackedVector2Array())
	marks_moved.emit()


## The corners of the squares the hand can't have, as they are seen.
func _seen_squares() -> PackedVector2Array:
	var seen := PackedVector2Array()
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var p := _refused.position + corner * _refused.size
		seen.append(_seen(Vector3(p.x - _width() / 2.0, _refused_row * settings.floor_height, p.y)))
	return seen


func _seen(p: Vector3) -> Vector2:
	return _camera.unproject_position(p) * size / Vector2(_viewport.size)


## Where the picked piece is on the screen; no area for none.
func marked() -> Rect2:
	return _marks.bounds()


func is_moving() -> bool:
	return _moving != null and _moved


## The squares on the floor that the piece in the hand would take (`trial`), or the picked
## one takes. Those the hand can't have are only drawn round (PieceMarks).
func _show_squares(trial: RoomDesign.Item = null) -> void:
	var o := trial if trial else selected
	_squares.visible = o != null and not _refused.has_area() and (trial != null or armed == &"") \
			and FurnitureSpots.type_of(o, catalog) == FurnitureCatalog.Place.Type.FLOOR
	if not _squares.visible:
		return
	var r := FurnitureSpots.area(o, catalog)
	_squares.position = Vector3(r.get_center().x - _width() / 2.0,
			o.row * settings.floor_height + ABOVE_FLOOR, r.get_center().y)
	_squares.scale = Vector3(r.size.x, 1.0, r.size.y)


## The hand is gone from the room: nothing lights up.
func _forget_trial() -> void:
	_refused = Rect2()
	_ghost.visible = false
	_show_squares()
	_mark()


func _gui_input(event: InputEvent) -> void:
	if touch and _on_fingers(event):
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb.pressed:
				_zoom_by(1.0 - ZOOM_STEP if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 + ZOOM_STEP)
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if mb.double_click and armed == &"" and (touch or _is_mat(mb.position)):
				_go_close(mb.position)
			elif touch:
				_tap = mb.position
			else:
				_press(mb.position)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if _tap != Vector2.INF:
				_press(_tap)
				_tap = Vector2.INF
			_release()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			put_down.emit()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _tap != Vector2.INF and mm.position.distance_to(_tap) > settings.tap_px:
			_press(_tap)
			_tap = Vector2.INF
		if _moving:
			_drag_to(mm.position)
		elif _orbiting:
			# A hand that only clicks shakes a little: that turns nothing.
			if _orbit_at.distance_to(mm.position) < settings.tap_px and not _turned:
				return
			_turned = true
			var by := mm.position - _orbit_at
			_orbit_at = mm.position
			_camera.turn_by(by * ORBIT_SPEED, MIN_PITCH, MAX_PITCH, deg_to_rad(settings.view_widest),
					deg_to_rad(settings.view_soft))
			_look()
			turned.emit()
		elif armed != &"" and not touch:
			_try_at(mm.position)


## Two fingers zoom. True while the event is theirs.
func _on_fingers(event: InputEvent) -> bool:
	var by := _pinch.feed(event)
	if by != 1.0:
		_zoom_by(by)
	elif event is InputEventScreenTouch and _pinch.is_on():
		_tap = Vector2.INF
		_release()
	return _pinch.is_on()


func _zoom_by(by: float) -> void:
	_camera.zoom = clampf(_camera.zoom * by, ZOOM_NEAR, ZOOM_FAR)
	_look()
	turned.emit()


## Is there nothing of the room under screen point `at`.
func _is_mat(at: Vector2) -> bool:
	var ray := _ray(at)
	return RoomAim.floor_hit(ray[0], ray[1], kind, settings).x < 0.0 \
			and RoomAim.item_hit(ray[0], ray[1], design, catalog) == null


## To the storey under the finger; beside the room, back to the first view of all of it.
func _go_close(at: Vector2) -> void:
	var ray := _ray(at)
	var hit := RoomAim.floor_hit(ray[0], ray[1], kind, settings)
	_near_row = int(hit.z) if _near_row < 0 and hit.x >= 0.0 else -1
	if _is_mat(at):
		_camera.face(settings.view_yaw, settings.view_seconds, func() -> void:
			_look()
			turned.emit())
		return
	_camera.zoom = 1.0
	_look()


func _can_drop_data(at: Vector2, data: Variant) -> bool:
	if not (data is Dictionary and (data as Dictionary).has("model")):
		return false
	_try_at(at, StringName(str((data as Dictionary)["model"])))
	return true


func _drop_data(at: Vector2, data: Variant) -> void:
	_put(StringName(str((data as Dictionary)["model"])), at)


func _press(at: Vector2) -> void:
	var ray := _ray(at)
	if armed != &"" and RoomAim.floor_hit(ray[0], ray[1], kind, settings).x >= 0.0:
		_put(armed, at)
		return
	# With a piece in the hand nothing else is picked up: the hand looks through it.
	var hit := RoomAim.item_hit(ray[0], ray[1], design, catalog) if armed == &"" else null
	if hit:
		picked.emit(hit)
		_moving = hit
		_moved = false
		_move_y = hit.row * settings.floor_height + hit.y
		var p: Variant = RoomAim.on_plane(ray[0], ray[1], _move_y)
		_grab = (p as Vector2) - Vector2(hit.x, hit.z) if p != null else Vector2.ZERO
		return
	_sent = selected
	picked.emit(null)
	_orbiting = true
	_orbit_at = at
	_turned = false


func _release() -> void:
	if _orbiting and not _turned and _sent:
		_send(_sent, _orbit_at)
	_sent = null
	var was_moved := _moving != null and _moved
	_moving = null
	_orbiting = false
	_refused = Rect2()
	if was_moved:
		edited.emit()


## `o` goes to the spot on its own floor under screen point `at`, if it finds room there.
func _send(o: RoomDesign.Item, at: Vector2) -> void:
	var ray := _ray(at)
	var spot := RoomAim.floor_hit(ray[0], ray[1], kind, settings)
	if spot.x < 0.0 or int(spot.z) != o.row:
		return
	var others := design.items.duplicate()
	others.erase(o)
	if FurnitureSpots.type_of(o, catalog) == FurnitureCatalog.Place.Type.FLOOR \
			and not FurnitureSpots.move_to(o.copy(), spot.x, spot.y, catalog, kind, others):
		Sfx.ui(get_tree(), &"error")
		return
	_moving = o
	_move_y = spot.z * settings.floor_height
	_grab = Vector2.ZERO
	_drag_to(at)


## What `model` would be under screen point `at`: on the squares it would take, or, when
## no squares are free for it, with `_refused` set. Null when there is no floor there.
func _trial(model: StringName, at: Vector2) -> RoomDesign.Item:
	_refused = Rect2()
	var ray := _ray(at)
	var spot := RoomAim.floor_hit(ray[0], ray[1], kind, settings)
	if spot.x < 0.0:
		return null
	var o := catalog.new_item(model, int(spot.z), spot.x, spot.y, design.items)
	match FurnitureSpots.type_of(o, catalog):
		FurnitureCatalog.Place.Type.FLOOR:
			if not FurnitureSpots.settle(o, catalog, kind, design.items):
				_refuse(o, spot.x, spot.y)
		FurnitureCatalog.Place.Type.WALL:
			FurnitureSpots.hang(o, spot.x, catalog, kind)
		_:
			var reach := settings.depth / 2.0 - settings.wall_margin
			var bay := settings.bay_width
			var col := floori(spot.x / bay)
			o.x = clampf(_snap(spot.x), col * bay + 0.1, (col + 1) * bay - 0.1)
			o.z = clampf(_snap(spot.y), -reach, reach)
			o.y = catalog.rest_height(o, design.items)
	return o


func _refuse(o: RoomDesign.Item, x: float, z: float) -> void:
	_refused = FurnitureSpots.wanted(o, x, z, catalog, kind)
	_refused_row = o.row


## Light up the squares the piece in the hand would take.
func _try_at(at: Vector2, model := armed) -> void:
	var trial := _trial(model, at)
	_show_ghost(trial)
	_show_squares(trial)
	_mark(trial)
	_refused = Rect2()


## The piece itself where it would stand, half there; `trial` null: nowhere.
func _show_ghost(trial: RoomDesign.Item) -> void:
	_ghost.visible = trial != null
	if trial == null:
		return
	if _ghost_of != trial.model:
		_ghost_of = trial.model
		for old in _ghost.get_children():
			old.queue_free()
		var packed := catalog.scene(trial.model)
		if packed:
			var model := packed.instantiate() as Node3D
			model.position = catalog.info(trial.model).offset
			_ghost.add_child(model)
			_thin(model)
	_set_down(_ghost, trial)


## Every surface under `model` half there.
func _thin(model: Node3D) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for k in mesh.get_surface_override_material_count():
			var paint := mesh.get_active_material(k) as BaseMaterial3D
			if paint == null:
				continue
			paint = paint.duplicate()
			paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			paint.albedo_color.a = settings.trial_solid
			mesh.set_surface_override_material(k, paint)


## Put a new `model` on the floor under screen point `at`; null when there is none or
## a floor piece has no room there.
func _put(model: StringName, at: Vector2) -> RoomDesign.Item:
	var o := _trial(model, at)
	if o == null:
		return null
	if _refused.has_area():
		_try_at(at, model)   # a finger never rested there: say it in red now
		Sfx.ui(get_tree(), &"error")
		return null
	_ghost.visible = false
	edit_started.emit()
	design.items.append(o)
	placed.emit(o)
	edited.emit()
	return o


func _drag_to(at: Vector2) -> void:
	var ray := _ray(at)
	var p: Variant = RoomAim.on_plane(ray[0], ray[1], _move_y)
	if p == null:
		return
	if not _moved:
		edit_started.emit()
		_moved = true
	var o := _moving
	var to := (p as Vector2) - _grab
	_refused = Rect2()
	match FurnitureSpots.type_of(o, catalog):
		FurnitureCatalog.Place.Type.FLOOR:
			if not FurnitureSpots.move_to(o, to.x, to.y, catalog, kind, design.items):
				_refuse(o, to.x, to.y)
		FurnitureCatalog.Place.Type.WALL:
			FurnitureSpots.hang(o, to.x, catalog, kind)
		_:
			var span := FurnitureSpots.row_span(o.row, catalog, kind)
			var reach := settings.depth / 2.0 - settings.wall_margin
			o.x = clampf(_snap(to.x), span.x + 0.1, span.y - 0.1)
			o.z = clampf(_snap(to.y), -reach, reach)
			if not o.manual:
				o.y = catalog.rest_height(o, design.items)
				_move_y = o.row * settings.floor_height + o.y
	picked.emit(o)


## `v` metres on the small things' grid.
func _snap(v: float) -> float:
	return v if settings.snap <= 0.0 else snappedf(v, settings.snap)


## The camera ray through screen point `at`, in room coordinates (x from the left edge).
func _ray(at: Vector2) -> Array[Vector3]:
	var px := at * Vector2(_viewport.size) / size
	var from := _camera.project_ray_origin(px) + Vector3(_width() / 2.0, 0, 0)
	return [from, _camera.project_ray_normal(px)]


## Show the room, or one storey of it, filling its place.
func _look() -> void:
	if kind == null:
		return
	var corners := PackedVector3Array()
	var half := settings.depth / 2.0
	for c in kind.cells:
		if _near_row >= 0 and c.y != _near_row:
			continue
		var left := c.x * settings.bay_width - _width() / 2.0
		var box := AABB(Vector3(left - RoomShell.WALL, c.y * settings.floor_height - RoomShell.SLAB, -half),
				Vector3(settings.bay_width + RoomShell.WALL, settings.floor_height + RoomShell.SLAB, settings.depth))
		for k in 8:
			corners.append(box.get_endpoint(k))
	_camera.corners = corners
	_camera.place = place
	_camera.screen = size
	_camera.look()
	_hide_near_walls()
	_mark()


## The side wall on the eye's own side would stand in front of the furniture.
func _hide_near_walls() -> void:
	if _shell == null:
		return
	for wall in _shell.sides:
		wall.visible = sin(_camera.yaw) * _shell.sides[wall] < 0.0


func _width() -> float:
	var n := 0
	for c in kind.cells:
		n = maxi(n, c.x + 1)
	return n * settings.bay_width
