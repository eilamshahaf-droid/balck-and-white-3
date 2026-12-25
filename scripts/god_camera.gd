class_name GodCamera
extends Node3D
## God camera in the spirit of Black & White. The hand grabs the city and drags
## it, double-click flies to a point, middle-drag orbits around the point under
## the cursor, and the wheel zooms toward the cursor. The keyboard stays as a
## full alternative (WASD pan, Q/E rotate, R/F tilt).
##
## Input only changes the target pose; the rendered pose glides toward it, so
## the response is instant while the motion stays smooth.

const S: HandSettings = preload("res://data/hand_settings.tres")
const LAYER_WORLD := 1
const NEAREST := 0.05          # the near plane when right up against something
const THROUGH_GLASS := 1.5   # a house of glass before it is worse than one spot less
const GRIP_HIGH := 0.5         # no higher than this share of the eye's height is the grip on a roof
const RAY_LENGTH := 3000.0
const SHOW_LOOKS: Array[float] = [-0.75, -0.25, 0.25, 0.75]   # over the screen, from its middle to its edges
const MIN_RAY_DOWN := 0.12      # ignore drag rays this close to the horizon: they jump wildly

@onready var camera: Camera3D = $Camera3D
@onready var city: Node3D = get_parent()
@onready var hand: Node3D = get_node("../GodHand")

## Turns to glass what hides the view.
var glass := SeeThrough.new()

# Target pose (what input changes). Pitch is measured downward from the horizon.
var target_pivot := Vector3.ZERO
## What a line sent the player to see (Sight): it is sharp, whatever roof is nearer, until the camera goes elsewhere.
var sharp_at := Vector3.INF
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

var _opening_view := Vector2.ZERO   # the yaw and pitch of the first picture of the city, and what it looks at
var _opening_pivot := Vector3.ZERO
var _opening_distance := 0.0

var _ground_drag := false
var _grab_point := Vector3.ZERO
var _orbiting := false
var _pinch := Pinch.new()
var _orbit_point := Vector3.ZERO
## Somebody hangs from the hand.
var is_carrying := false
## and is held on a paper that says which way his place lies on the screen (SurprisePapers); else zero.
var led := Vector2.ZERO
var _edge_for := -INF   # seconds the mouse has been at the edge with him; not once in the middle yet
var _flying := false
var _fly_t := 0.0
var _fly_from_pivot := Vector3.ZERO
var _fly_to_pivot := Vector3.ZERO
var _fly_from_distance := 0.0
var _fly_to_distance := 0.0


func _ready() -> void:
	glass.rig = self
	add_child(glass)
	pivot = target_pivot
	yaw = target_yaw
	pitch = target_pitch
	distance = target_distance
	_place_camera()


func _process(delta: float) -> void:
	_keyboard(delta)
	_follow_edge(delta)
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

## Start dragging the city from a screen point. The grip is on what is there, at its own height, but on the
## street where a roof is nearly as high as the eye: there a pixel would be a street.
func begin_ground_drag(screen_pos: Vector2) -> void:
	var on := _point_under(screen_pos).y
	var p = _ray_plane(camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos),
			on if on < camera.global_position.y * GRIP_HIGH else 0.0)
	if p == null:
		return
	_ground_drag = true
	_grab_point = p
	_flying = false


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


## Does nothing stand between the player's eye and `spot`.
func sees(spot: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(spot, camera.global_position, LAYER_WORLD)).is_empty()


## From where, `away` metres from `middle`, most of `spots` can be seen: its yaw and pitch. The
## first of the best, so put those you like first. With `room`, a place with a building within so many metres
## counts for less, and so does one that has to look through a house.
func best_view(spots: Array[Vector3], middle: Vector3, away: float, yaws: Array[float], pitches: Array[float],
		room := 0.0) -> Vector2:
	var most := -INF
	var best := Vector2(target_yaw, target_pitch)
	for from_above in pitches:
		for round_it in yaws:
			var eye := middle + Vector3(sin(round_it) * cos(from_above), sin(from_above),
					cos(round_it) * cos(from_above)) * away
			var seen := 0.0 if room <= 0.0 else -2.0 * glass.bodies_between(eye, eye + Vector3.UP * 0.1, room).size()
			if room > 0.0:
				seen -= THROUGH_GLASS * glass.would_go(eye, middle)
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
	_opening_view = Vector2(yaw, target_pitch)
	_opening_pivot = pivot
	_opening_distance = distance


## Back to the first picture of the city: that way round the player knows it.
func go_home() -> void:
	fly_to(_opening_pivot, false, _opening_distance)
	turn_to(_opening_view)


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


## Zoom by ratio while keeping `point` fixed on screen. On the way out it turns to the middle of the town,
## whatever was under the cursor.
func zoom_toward(point: Vector3, ratio: float) -> void:
	var new_distance := clampf(target_distance * ratio, S.distance_min, S.distance_max)
	var r := new_distance / target_distance
	target_pivot = point + (target_pivot - point) * r
	target_distance = new_distance
	if r > 1.0:
		_keep_within(1.0 - _far())
	_flying = false


## The world point under the mouse cursor (falls back to street level).
func cursor_point() -> Vector3:
	return _point_under(get_viewport().get_mouse_position())


# --- Internals ---

## The city moves on under the player, `way` (x to the right, y down) in seconds of a key held down.
func _move_on(way: Vector2) -> void:
	var forward := Vector3(-sin(target_yaw), 0, -cos(target_yaw))
	var right := Vector3(cos(target_yaw), 0, -sin(target_yaw))
	target_pivot += (right * way.x - forward * way.y) * S.pan_key_speed * (target_distance / 100.0)
	_flying = false


## Whoever carries somebody to the edge of the screen wants to go on there. Not for one who was lifted there.
func _follow_edge(delta: float) -> void:
	if not is_carrying:
		_edge_for = -INF
		return
	var screen := get_viewport().get_visible_rect().size
	var mouse := get_viewport().get_mouse_position()
	var way := Vector2(float(mouse.x > screen.x - S.edge_px) - float(mouse.x < S.edge_px),
			float(mouse.y > screen.y - S.edge_px) - float(mouse.y < S.edge_px))
	if way == Vector2.ZERO:
		way = led
	if way == Vector2.ZERO:
		_edge_for = 0.0
		return
	_edge_for += delta
	if _edge_for >= S.edge_after:
		_move_on(way.normalized() * delta)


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
		_move_on(input.normalized() * delta)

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
	_keep_within(lerpf(1.0, S.bounds_far, _far()))
	target_pivot.y = clampf(target_pivot.y, 0.0, 300.0)


## 0 near the town, 1 from as far away as it goes.
func _far() -> float:
	return smoothstep(S.bounds_free, S.distance_max, target_distance)


## It looks at a place in the town, or a little past its edge: within this `share` of that.
func _keep_within(share: float) -> void:
	var limit: Vector2 = (city.half_size + Vector2.ONE * S.bounds_margin) * share
	target_pivot.x = clampf(target_pivot.x, -limit.x, limit.x)
	target_pivot.z = clampf(target_pivot.z, -limit.y, limit.y)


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
	glass.look(get_process_delta_time())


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
