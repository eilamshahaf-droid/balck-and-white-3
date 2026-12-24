class_name GodCamera
extends Node3D
## God camera in the spirit of Black & White. The hand grabs the city and drags
## it, double-click flies to a point, middle-drag orbits around the point under
## the cursor, and the wheel zooms toward the cursor. The keyboard stays as a
## full alternative (WASD pan, Q/E rotate, R/F tilt).
##
## Input only changes the target pose; the rendered pose glides toward it, so
## the response is instant while the motion stays smooth.

## `building` is in the way and nearly gone, or it is back: what hangs on it goes and comes with it.
signal seen_through(building: Node3D, on: bool)

const S: HandSettings = preload("res://data/hand_settings.tres")
const LAYER_WORLD := 1
const NEAREST := 0.05          # the near plane when right up against something
const RAY_LENGTH := 3000.0
const SHOW_LOOKS: Array[float] = [-0.75, -0.25, 0.25, 0.75]   # over the screen, from its middle to its edges
const PROPS_GO := 0.5          # so far faded a building loses what hangs on it
const MIN_RAY_DOWN := 0.12      # ignore drag rays this close to the horizon: they jump wildly

@onready var camera: Camera3D = $Camera3D
@onready var city: Node3D = get_parent()
@onready var hand: Node3D = get_node("../GodHand")

# Target pose (what input changes). Pitch is measured downward from the horizon.
var target_pivot := Vector3.ZERO
var target_yaw := 0.0
var target_pitch := deg_to_rad(50.0)
var target_distance := 160.0
## Nothing nearer than so many metres before what it looks at is drawn, once it is there; 0: everything.
var clear_before := 0.0
## How near the horizon it may look (radians).
var least_pitch := deg_to_rad(S.pitch_min_deg)

# Current pose (what is rendered).
var pivot := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var distance := 0.0

var _ground_drag := false
var _grab_point := Vector3.ZERO
var _orbiting := false
var _pinch := Pinch.new()
var _orbit_point := Vector3.ZERO
var _flying := false
var _fly_t := 0.0
var _fly_from_pivot := Vector3.ZERO
var _fly_to_pivot := Vector3.ZERO
var _fly_from_distance := 0.0
var _fly_to_distance := 0.0

# Buildings between the camera and what it looks at fade out, like the Sims' cutaway walls.
var _fade := {}                 # building body -> current fade (0 solid .. 1 fully faded)
var _in_the_way := {}           # building bodies to fade, as a set
var _shown: Array[Node3D] = []  # nothing may hide these buildings
var _look_in := 0.0             # seconds until the next look for them
var _probe := CapsuleShape3D.new()


func _ready() -> void:
	pivot = target_pivot
	yaw = target_yaw
	pitch = target_pitch
	distance = target_distance
	_place_camera()


func _process(delta: float) -> void:
	_keyboard(delta)
	if _flying:
		_update_fly(delta)
	_clamp_targets()

	var w := 1.0 - exp(-S.smoothing * delta)
	pivot = pivot.lerp(target_pivot, w)
	yaw = lerpf(yaw, target_yaw, w)
	pitch = lerpf(pitch, target_pitch, w)
	distance = lerpf(distance, target_distance, w)

	# Ground drag skips smoothing: the grabbed point must stay exactly under the hand.
	if _ground_drag:
		_update_ground_drag()
	_place_camera()


func _unhandled_input(event: InputEvent) -> void:
	var pinched := _pinch.feed(event)
	if pinched != 1.0:
		zoom_toward(_point_under(_pinch.middle()), pinched)
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					zoom_toward(cursor_point(), 1.0 / S.zoom_step)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					zoom_toward(cursor_point(), S.zoom_step)
			MOUSE_BUTTON_MIDDLE:
				_orbiting = event.pressed
				if _orbiting:
					_orbit_point = cursor_point()
					_flying = false
	elif event is InputEventMouseMotion:
		if _orbiting:
			var dyaw: float = -event.relative.x * S.orbit_sensitivity
			target_pivot = _orbit_point + (target_pivot - _orbit_point).rotated(Vector3.UP, dyaw)
			target_yaw += dyaw
			target_pitch += event.relative.y * S.orbit_sensitivity
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			zoom_toward(_screen_center_point(), exp(event.relative.y * S.zoom_drag_sensitivity))


# --- API used by the hand ---

## Start dragging the city from a screen point. The grip is always on the
## street plane, even over a roof, so far-away drags stay stable.
func begin_ground_drag(screen_pos: Vector2) -> void:
	var p = _ray_plane(camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos), 0.0)
	if p == null:
		return
	_ground_drag = true
	_grab_point = p
	_flying = false


## Buildings currently see-through enough that the hand reaches through them.
func faded_rids() -> Array[RID]:
	var rids: Array[RID] = []
	for body in _fade:
		if _fade[body] > 0.5 and is_instance_valid(body):
			rids.append(body.get_rid())
	return rids


func end_ground_drag() -> void:
	_ground_drag = false


func fly_to(point: Vector3, close: bool, to_distance := -1.0) -> void:
	_flying = true
	_fly_t = 0.0
	_fly_from_pivot = target_pivot
	_fly_to_pivot = point
	_fly_from_distance = target_distance
	_fly_to_distance = S.fly_distance_object if close \
			else clampf(target_distance, S.fly_distance_least, S.fly_distance_ground)
	if to_distance > 0.0:
		_fly_to_distance = to_distance


## Fly to `at` as `fly_to` does, and end where it can be seen: with a wall before it or a roof under the
## camera's nose the view turns, no farther than it has to. `building` is what stands there, if one does.
func show_place(at: Vector3, close := false, building: Node3D = null) -> void:
	fly_to(at, close)
	var spots: Array[Vector3] = [at + Vector3.UP * S.show_spot, at + Vector3.UP * S.show_spot * 2.0]
	if building:
		var size := BuildingBox.size_of(building)
		spots = [BuildingBox.door_of(building) + Vector3.UP * S.show_spot,
				building.to_global(Vector3(0.0, size.y * 0.25, -size.z / 2.0 - 0.5)),
				building.to_global(Vector3(0.0, size.y / 2.0 + 0.5, 0.0))]
	var least := INF
	var best := Vector2(target_yaw, target_pitch)
	for from_above in [target_pitch, maxf(target_pitch, deg_to_rad(S.show_pitch)), deg_to_rad(S.show_pitch_high)]:
		for step in S.show_turns:
			var view := Vector2(target_yaw + TAU * ceilf(step / 2.0) * (1.0 if step % 2 else -1.0) / S.show_turns, from_above)
			var harm := absf(view.x - target_yaw) / PI * S.show_turn_harm + absf(view.y - target_pitch) * S.show_turn_harm
			if harm >= least:
				continue
			harm += _hidden_from(view, spots, building)
			if harm < least:
				least = harm
				best = view
		if least == 0.0:
			break
	turn_to(best)


## How bad the `view` (yaw, pitch) of where it flies to is: the share of `spots` that can't be seen, and of the
## screen that a building near the camera takes.
func _hidden_from(view: Vector2, spots: Array[Vector3], building: Node3D) -> float:
	var back := Vector3(sin(view.x) * cos(view.y), sin(view.y), cos(view.x) * cos(view.y))
	var eye := _fly_to_pivot + back * _fly_to_distance
	var space := get_world_3d().direct_space_state
	var hidden := 0.0
	for spot in spots:
		hidden += float(not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, spot, LAYER_WORLD)).is_empty())
	var look := Basis.looking_at(-back)
	var tall := tan(deg_to_rad(camera.fov / 2.0))
	var near := 0.0
	for x: float in SHOW_LOOKS:
		for y: float in SHOW_LOOKS:
			var way := look * Vector3(x * tall * 1.6, y * tall, -1.0)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + way * _fly_to_distance * S.show_near, LAYER_WORLD))
			near += float(not hit.is_empty() and BuildingBox.building_of(hit.collider) not in [null, building])
	return hidden / spots.size() + near / (SHOW_LOOKS.size() * SHOW_LOOKS.size()) * S.show_near_harm


## From where, `away` metres from `middle`, most of `spots` can be seen: its yaw and pitch. The
## first of the best, so put those you like first. A place with a building within `room` metres
## counts for less.
func best_view(spots: Array[Vector3], middle: Vector3, away: float, yaws: Array[float], pitches: Array[float],
		room := 0.0) -> Vector2:
	var most := -INF
	var best := Vector2(target_yaw, target_pitch)
	for from_above in pitches:
		for round_it in yaws:
			var eye := middle + Vector3(sin(round_it) * cos(from_above), sin(from_above),
					cos(round_it) * cos(from_above)) * away
			var seen := 0.0 if room <= 0.0 else -2.0 * _bodies_between(eye, eye + Vector3.UP * 0.1, room).size()
			for spot in spots:
				seen += float(get_world_3d().direct_space_state.intersect_ray(
						PhysicsRayQueryParameters3D.create(spot, eye, LAYER_WORLD)).is_empty())
			if seen > most:
				most = seen
				best = Vector2(round_it, from_above)
	return best


## Fly to where the front of `building` can be seen whole from `away` metres: so many degrees `asides` of
## straight before it at most, looking down so steeply (`pitches`), the first that will do.
func face(building: Node3D, away: float, asides: PackedFloat32Array, pitches: PackedFloat32Array) -> void:
	face_at(building.global_transform, BuildingBox.size_of(building), away, asides, pitches)


## The same for a building of `size` that will stand at `place`.
func face_at(place: Transform3D, size: Vector3, away: float, asides: PackedFloat32Array, pitches: PackedFloat32Array) -> void:
	var front := -place.basis.z
	var spots: Array[Vector3] = []   # on the front, just off the wall
	for y: float in [-0.42, 0.0, 0.42]:
		for x: float in [-0.42, 0.0, 0.42]:
			spots.append(place * Vector3(size.x * x, size.y * y, -size.z / 2.0 - 0.3))
	var yaws: Array[float] = []
	for aside in asides:
		yaws.append(atan2(front.x, front.z) + deg_to_rad(aside))
	var steep: Array[float] = []
	for pitch_down in pitches:
		steep.append(deg_to_rad(pitch_down))
	turn_to(best_view(spots, place.origin, away, yaws, steep))
	fly_to(place.origin, false, away)


## Turn to look the way `view` says (yaw, pitch), the short way round.
func turn_to(view: Vector2) -> void:
	target_yaw += angle_difference(target_yaw, view.x)
	target_pitch = view.y


func is_flying() -> bool:
	return _flying


## Whatever hides `building` goes nearly away, however far it is, until this is called with
## null (the end of the district).
func look_through_to(building: Node3D) -> void:
	_shown.clear()
	if building:
		_shown.append(building)


## The same for several, none of which goes away for another.
func look_through_to_all(buildings: Array[Node3D]) -> void:
	_shown = buildings.duplicate()


## Start the game looking at `building` (the cult's first one), with no flight: from
## outside the map inward, so the screen shows the district and not the land around it, and far
## enough back that the first house to join stands clear of the strip at the lower edge.
func start_at(building: Node3D) -> void:
	target_pivot = Vector3(building.global_position.x, 0.0, building.global_position.z)
	if target_pivot.length() > 1.0:
		target_yaw = atan2(target_pivot.x, target_pivot.z)
		yaw = target_yaw
		target_pivot -= target_pivot.normalized() * minf(S.start_lead, target_pivot.length())
	pivot = target_pivot
	target_distance = S.start_distance
	distance = target_distance
	_place_camera()
	var back := Vector3(sin(yaw), 0.0, cos(yaw))
	var first := _neighbour_of(building)
	var lowest := get_viewport().get_visible_rect().size.y * S.start_lowest
	for step in S.start_steps:
		if camera.unproject_position(BuildingBox.door_of(first)).y <= lowest:
			break
		target_pivot += back * S.start_step
		pivot = target_pivot
		_place_camera()


## The nearest house of the same block: the first to join.
func _neighbour_of(building: Node3D) -> Node3D:
	var best := building
	var best_d := INF
	for other in (city as City).building_nodes:
		var d := other.global_position.distance_squared_to(building.global_position)
		if other != building and other.get_meta(&"block", -1) == building.get_meta(&"block") and d < best_d:
			best = other
			best_d = d
	return best


## Zoom by ratio while keeping `point` fixed on screen.
func zoom_toward(point: Vector3, ratio: float) -> void:
	var new_distance := clampf(target_distance * ratio, S.distance_min, S.distance_max)
	var r := new_distance / target_distance
	target_pivot = point + (target_pivot - point) * r
	target_distance = new_distance
	_flying = false


## The world point under the mouse cursor (falls back to street level).
func cursor_point() -> Vector3:
	return _point_under(get_viewport().get_mouse_position())


# --- Internals ---

func _keyboard(delta: float) -> void:
	var input := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input.x += 1
	if input != Vector2.ZERO:
		var forward := Vector3(-sin(target_yaw), 0, -cos(target_yaw))
		var right := Vector3(cos(target_yaw), 0, -sin(target_yaw))
		target_pivot += (right * input.x - forward * input.y).normalized() * S.pan_key_speed * (target_distance / 100.0) * delta
		_flying = false

	if Input.is_key_pressed(KEY_Q):
		target_yaw += S.rotate_key_speed * delta
	if Input.is_key_pressed(KEY_E):
		target_yaw -= S.rotate_key_speed * delta
	if Input.is_key_pressed(KEY_R):
		target_pitch -= S.tilt_key_speed * delta
	if Input.is_key_pressed(KEY_F):
		target_pitch += S.tilt_key_speed * delta


func _update_fly(delta: float) -> void:
	_fly_t = minf(_fly_t + delta / S.fly_duration, 1.0)
	var e := smoothstep(0.0, 1.0, _fly_t)
	target_pivot = _fly_from_pivot.lerp(_fly_to_pivot, e)
	target_distance = lerpf(_fly_from_distance, _fly_to_distance, e)
	if _fly_t >= 1.0:
		_flying = false


func _update_ground_drag() -> void:
	var mouse := get_viewport().get_mouse_position()
	var dir := camera.project_ray_normal(mouse)
	if -dir.y < MIN_RAY_DOWN:
		return
	var hit = _ray_plane(camera.project_ray_origin(mouse), dir, _grab_point.y)
	if hit == null:
		return
	var shift: Vector3 = _grab_point - hit
	shift.y = 0
	shift = shift.limit_length(distance * 0.15)   # no single-frame leaps
	target_pivot += shift
	_clamp_targets()
	pivot.x = target_pivot.x
	pivot.z = target_pivot.z


func _clamp_targets() -> void:
	target_pitch = clampf(target_pitch, least_pitch, deg_to_rad(S.pitch_max_deg))
	target_distance = clampf(target_distance, S.distance_min, S.distance_max)
	# From far away it looks at the middle of the town, whatever was under the cursor on the way there.
	var loose := 1.0 - smoothstep(S.bounds_free, S.distance_max, target_distance)
	var limit: Vector2 = (city.half_size + Vector2.ONE * S.bounds_margin) * loose
	target_pivot.x = clampf(target_pivot.x, -limit.x, limit.x)
	target_pivot.z = clampf(target_pivot.z, -limit.y, limit.y)
	target_pivot.y = clampf(target_pivot.y, 0.0, 300.0)


func _place_camera() -> void:
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var desired := pivot + dir * distance
	# The camera is never pushed around by buildings (that is what made it jump);
	# it only keeps off the street, and whatever is in the way fades out instead.
	desired.y = maxf(desired.y, S.min_clearance)
	camera.global_position = desired
	camera.near = maxf(distance * S.near_share, NEAREST)
	if clear_before > 0.0 and not _flying:
		camera.near = maxf(distance - clear_before, camera.near)
	if not desired.is_equal_approx(pivot):
		camera.look_at(pivot, Vector3.UP)
	_update_fade(get_process_delta_time())


## What stands in the way of the view: three shape queries, so a few times a second.
func _find_blockers() -> void:
	# Fade what hides the centre of the view, and anything the camera is in or
	# brushing against. Never fade the building the hand is on: the hand always
	# sits in front of what it points at, and later it will work with buildings.
	# Nor the building the view is centred on (the pivot is on its roof or at its
	# foot): that is what the player is looking at, not something in the way.
	var wanted := _in_the_way
	wanted.clear()
	for shown in _shown:
		var size := BuildingBox.size_of(shown)
		for way: float in [-0.4, 0.0, 0.4]:
			for body in _bodies_between(camera.global_position,
					shown.to_global(Vector3(size.x * way, -size.y * 0.3, -size.z / 2.0)), S.fade_radius):
				if BuildingBox.building_of(body) not in _shown:
					wanted[body] = true
					if not _fade.has(body):
						_fade[body] = 0.0
	if not _shown.is_empty():
		return
	var cam := camera.global_position
	var to_pivot := pivot - cam
	var end := cam + to_pivot * maxf(0.0, 1.0 - 3.0 / maxf(to_pivot.length(), 0.01))
	for body in _bodies_between(cam, end, S.fade_radius):
		# A building far from the camera is not "in the way" however the tube
		# crosses it; fading it only looks like a random glitch.
		if body.global_position.distance_to(cam) <= S.fade_max_distance:
			wanted[body] = true
	for body in _bodies_between(cam, cam + Vector3.UP * 0.1, S.fade_near_camera):
		wanted[body] = true
	wanted.erase(hand.pointed_part)
	for body in _bodies_between(pivot, pivot + Vector3.UP * 0.1, S.fade_keep_radius):
		wanted.erase(body)
	for body in _bodies_between(cam, cam + Vector3.UP * 0.1, 0.1):
		wanted[body] = true   # except when the camera is in it
	var inspector: Node3D = hand.near_inspector()
	if inspector:
		for body in _bodies_between(cam, inspector.global_position + Vector3.UP * 1.5, 0.3):
			wanted[body] = true
	for body in wanted:
		if not _fade.has(body):
			_fade[body] = 0.0


func _update_fade(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = S.fade_look_every
		_find_blockers()
	if _fade.is_empty():
		return
	var w := 1.0 - exp(-S.fade_speed * delta)
	for body in _fade.keys():
		if not is_instance_valid(body):
			_fade.erase(body)
			continue
		var goal: float = 1.0 if _in_the_way.has(body) else 0.0
		var before: float = _fade[body]
		_fade[body] = lerpf(before, goal, w)
		if (before > PROPS_GO) != (_fade[body] > PROPS_GO):
			seen_through.emit(BuildingBox.building_of(body), _fade[body] > PROPS_GO)
		var done: bool = goal == 0.0 and _fade[body] < 0.01
		for mesh in body.find_children("*", "MeshInstance3D", false, false):
			_set_ghost(mesh, 0.0 if done else _fade[body] * (S.fade_amount if _shown.is_empty() else S.fade_shown))
		if done:
			_fade.erase(body)


## Swap a building's material for a see-through copy (works on every renderer),
## and back to the original once it is solid again.
func _set_ghost(mesh: MeshInstance3D, amount: float) -> void:
	if amount <= 0.0:
		if mesh.has_meta("solid_material"):
			mesh.material_override = mesh.get_meta("solid_material")
			mesh.remove_meta("solid_material")
		return
	if not mesh.has_meta("solid_material"):
		mesh.set_meta("solid_material", mesh.material_override)
		mesh.material_override = ArtStyle.make_ghost(mesh.material_override)
	ArtStyle.set_ghost_alpha(mesh.material_override, 1.0 - amount)


func _bodies_between(from: Vector3, to: Vector3, radius: float) -> Array:
	var length := from.distance_to(to)
	if length < 0.01:
		return []
	_probe.radius = radius
	_probe.height = length + radius * 2.0
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _probe
	params.collision_mask = LAYER_WORLD
	var up := (to - from) / length
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	params.transform = Transform3D(Basis(side, up, side.cross(up)), (from + to) / 2.0)
	var found := []
	for hit in get_world_3d().direct_space_state.intersect_shape(params, 32):
		if BuildingBox.building_of(hit.collider):
			found.append(hit.collider)
	return found


func _point_under(screen_pos: Vector2) -> Vector3:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * RAY_LENGTH)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		return hit.position
	var ground = _ray_plane(from, dir, 0.0)
	return ground if ground != null else target_pivot


func _screen_center_point() -> Vector3:
	return _point_under(get_viewport().get_visible_rect().size / 2.0)


func _ray_plane(origin: Vector3, dir: Vector3, height: float):
	if dir.y > -0.001:
		return null
	return origin + dir * ((height - origin.y) / dir.y)


## What a saved city keeps of this (Saving): where the player was looking.
func to_save() -> Dictionary:
	return {"pivot": target_pivot, "yaw": target_yaw, "pitch": target_pitch,
			"distance": target_distance}


func from_save(saved: Dictionary) -> void:
	target_pivot = saved.pivot
	target_yaw = saved.yaw
	target_pitch = saved.pitch
	target_distance = saved.distance
	pivot = target_pivot
	yaw = target_yaw
	pitch = target_pitch
	distance = target_distance
	_place_camera()
