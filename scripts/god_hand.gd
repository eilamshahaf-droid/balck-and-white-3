class_name GodHand
extends Node3D
## The god's hand is the whole interface, as in Black & White.
##
## Left button on the ground or a roof: grab the city and drag it.
## Left button on a person or taxi: pick it up (drag, or hold past a tap).
## Release while still = put down; release while moving = throw.
## Short click without moving = tap. Double-click = fly the camera there.
## Left button held still on a building = ask for its tags (hand_tools.gd). While they are
## open the hand stays beside them and points where the mouse goes.
##
## Held things hang from the hand on a damped spring, so heavy things lag and
## swing. Throw speed is the hand's motion averaged over the last moments.

const S: HandSettings = preload("res://data/hand_settings.tres")
const Sfx = preload("res://scripts/sfx.gd")
const HandVisual = preload("res://scripts/hand_visual.gd")

## The hand picked `body` up.
signal lifted(body: Node3D)
## The hand let go of `body`, thrown at `speed` metres a second or, with 0, put down.
signal released(body: Node3D, speed: float)
## The left button was held still on `hit` (a raycast result: position, collider).
signal long_pressed(hit: Dictionary, screen_pos: Vector2)
## A double click on a building of yours (it opens its rooms; elsewhere the camera flies).
signal own_building_clicked(building: Node3D)
## A short click on the paper that stands for `what` (`papers`).
signal paper_clicked(what: Node3D)
## A click on something the hand could lift.
signal tapped(body: Node3D)
## A click on a building that isn't yours: `hit` is what the ray met, at `screen_pos`.
signal building_clicked(hit: Dictionary, screen_pos: Vector2)
## The loose end of `what` (`ends`) was pulled: it is off, and in the hand until the button goes up.
signal end_pulled(what: Node3D)
signal end_let_go
const RAY_LENGTH := 3000.0
const RIGID_GRAVITY := 9.8
const LAYER_WORLD := 1
const LAYER_CITIZENS := 2
const LAYER_PROPS := 4
const LAYER_CRITTERS := 8
## Extra reach of the wind query: a tree feels the wind at its crown, above its base.
const WIND_QUERY_MARGIN := 4.0
## Looks round a double click that hit no house, for one of yours.
const NEAR_LOOKS := 8
## Samples kept for throw speed: half a second at up to 120 physics ticks.
const HISTORY_SIZE := 64

## A click on `building` (null: on nothing) while something hangs from the finger (`carried`).
signal carried_to(building: Node3D)

enum Press { NONE, PENDING_GROUND, PENDING_OBJECT, DRAG_GROUND, HOLDING, PULLING }

@export var districts: Districts
@export var inspectors: Inspectors
@export var population: Population

@onready var rig: Node3D = get_node("../CameraRig")

var held: Node3D = null
var hovered: Node3D = null
## What hangs from its finger until a click sets it down somewhere (CellarMan): meanwhile a click is only
## that, and nothing else can be lifted. Whoever hangs it there draws it, and the hand.
var carried: Node3D = null
## Where on the screen that is set down, from the fingertip.
var carried_foot := Vector2.ZERO
## While that hangs there a drag doesn't move the city.
var keeps_map := false
## Smoothed hand velocity; drives wind and throws.
var hand_velocity := Vector3.ZERO
## The one building under the cursor, or whose paper is, not its whole unit (kept solid by the camera).
var pointed_part: Node3D = null
## Whose sign is at a place on the screen (Vector2 -> Node3D or null): grabbing the sign grabs
## whoever is under it. Set by whoever draws the signs (InspectorSigns).
var handles: Array[Callable] = []
## Papers that stand for a building or an inspector (Vector2 on the screen -> Node3D or null): a press on one
## is a press on that. Whoever draws them adds how to find them.
var papers: Array[Callable] = []
## Papers in the city that only say something (Vector2 on the screen -> bool): a click on one goes no
## further, whatever stands behind it.
var shields: Array[Callable] = []
## What comes off with one pull (Vector2 on the screen -> Node3D or null), whatever is behind it: TapeScraps.
var ends: Array[Callable] = []

var _visual: Node3D
var _shadow: MeshInstance3D
var _shadow_mat := StandardMaterial3D.new()
var _arc_mesh := ImmediateMesh.new()
var _arc_mat := StandardMaterial3D.new()
var _outline_mat := StandardMaterial3D.new()

var _press := Press.NONE
var _press_frame := 0    # which one it came in
var _press_time := 0.0
var _press_pos := Vector2.ZERO
var _press_hit := {}
var _press_target: Node3D = null
var _is_near_miss := false   # the press was only beside him
var _press_paper: Node3D = null   # the building whose paper was pressed
var _pressed_end: Node3D = null   # what the hand pulls at; null once that is off
var _by_sign := false   # what the hand holds it took by his sign
var _press_yours: Node3D = null   # the building of yours that was pressed: a click opens it
var _surface := Vector3.ZERO
# Recent hand samples, oldest first, for throw velocity.
var _history_time := PackedFloat64Array()
var _history_pos := PackedVector3Array()
var _history_mouse := PackedVector2Array()
var _windy := {}           # wind_reactive nodes the wind reached last tick (used as a set)
var _pick_query := PhysicsShapeQueryParameters3D.new()
var _wind_query := PhysicsShapeQueryParameters3D.new()
var _tap_timer := 0.0
var _snatch_timer := 0.0
var _point_anchor := Vector3.INF   # while a wheel is open: where the hand stays
var _point_from := Vector2.ZERO     # the wheel's centre on screen
var _point_zoom := 1.0              # how much bigger the hand is drawn while pointing


func _ready() -> void:
	# The hand replaces the mouse cursor; its index fingertip is the hotspot.
	Pointer.refresh()
	_visual = HandVisual.new()
	_visual.scale = Vector3.ONE * S.hand_scale
	_visual.position = HandVisual.FINGERTIP_OFFSET * S.hand_scale
	add_child(_visual)

	# Soft round shadow under the hand: the main depth cue.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, 0.7))
	gradient.set_color(1, Color(0, 0, 0, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_shadow_mat.albedo_texture = tex
	_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var plane := PlaneMesh.new()
	plane.size = Vector2(3, 3)
	_shadow = MeshInstance3D.new()
	_shadow.mesh = plane
	_shadow.material_override = _shadow_mat
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.top_level = true
	add_child(_shadow)

	_arc_mat.albedo_color = Color(1, 1, 1, 0.6)
	_arc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var arc := MeshInstance3D.new()
	arc.mesh = _arc_mesh
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arc.top_level = true
	add_child(arc)

	_outline_mat.albedo_color = Color(1.0, 0.9, 0.5)
	_outline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_outline_mat.cull_mode = BaseMaterial3D.CULL_FRONT
	_outline_mat.grow = true
	_outline_mat.grow_amount = 0.08

	# The pick and the wind only look at what is near the hand; the physics
	# engine already knows where everything is.
	_pick_query.shape = SphereShape3D.new()
	_pick_query.collision_mask = LAYER_CITIZENS | LAYER_PROPS
	_wind_query.shape = SphereShape3D.new()
	(_wind_query.shape as SphereShape3D).radius = S.wind_fade_radius + WIND_QUERY_MARGIN
	_wind_query.collision_mask = LAYER_PROPS | LAYER_CRITTERS
	_wind_query.collide_with_areas = true


func _physics_process(delta: float) -> void:
	var foot := carried_foot if carried else Vector2.ZERO
	var hit := _raycast_mouse(0xFFFFFFFF, true, foot)
	var first_wall := _raycast_mouse(LAYER_WORLD, false, foot)
	pointed_part = null
	var on_paper := get_viewport().gui_get_hovered_control() != null   # what lies under it is out of reach
	if not on_paper and _press != Press.PULLING and first_wall and BuildingBox.building_of(first_wall.collider):
		pointed_part = first_wall.collider
	if held == null and carried == null and paper_at(get_viewport().get_mouse_position()):   # a paper is what it stands for
		pointed_part = BuildingBox.building_of(paper_at(get_viewport().get_mouse_position()))
	# While holding, ride over streets and buildings only: hopping onto every tree
	# crown or taxi roof under the cursor would jerk the held thing (and fling it).
	var surface_hit := _raycast_mouse(LAYER_WORLD) if held else hit
	if surface_hit:
		_surface = surface_hit.position
	_update_press()
	var target: Node3D = null
	if not held and carried == null and not on_paper and _press != Press.DRAG_GROUND and _point_anchor == Vector3.INF:
		target = _pick_target(hit)
		if target == null and not get_tree().paused:
			target = _near_man()

	# Sit on the mouse ray, a little in front of the surface, so the fingertip
	# is drawn exactly where the cursor points.
	var camera := get_viewport().get_camera_3d()
	var ray_dir := camera.project_ray_normal(get_viewport().get_mouse_position())
	var lift: float = S.hold_height if held else S.hover_height
	var goal := _surface - ray_dir * clampf(lift / maxf(-ray_dir.y, 0.15), 0.0, 25.0)
	if target and (not hit or hit.collider != target):
		# Lean gently toward a nearby target without jumping onto it.
		goal += (_aim_point(target) - _surface) * S.magnet_strength
	if _point_anchor != Vector3.INF:
		goal = _point_anchor
	global_position = global_position.lerp(goal, 1.0 - exp(-S.follow_rate * delta))
	rotation.y = rig.yaw - _point_angle()
	_update_point_zoom(delta)
	_record_history()
	hand_velocity = _motion().limit_length(S.throw_max_speed)
	_blow()

	if held:
		if is_instance_valid(held):
			_pull_held(delta)
		else:
			held = null
			_press = Press.NONE
	_update_hover(target)
	_update_shadow()
	_update_arc()
	_update_pose(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and can_process():
		Pointer.refresh()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_PAUSED:
		_let_go()


## The button coming up always ends what its press began, even over a HUD button or
## panel that would swallow it: otherwise whatever the hand holds stays stuck to it.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and not event.pressed:
		_on_release()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_on_press(event)
	elif event is InputEventScreenTouch and event.pressed and event.index == 1:
		_let_go()   # the second finger: the two of them zoom (GodCamera)


## The place in the city the hand is over.
func over() -> Vector3:
	return _surface


## No: wag the finger (RefusalNote says why).
func refuse() -> void:
	_visual.wag(S.wag_seconds, S.wag_angle, S.wag_swings)


# --- Pointing at a wheel ---

## Whether a wheel of tags is open and the hand points at it.
func is_pointing() -> bool:
	return _point_anchor != Vector3.INF


## Stay where the hand is and point from `screen_pos` toward the mouse.
func start_pointing(screen_pos: Vector2) -> void:
	_point_anchor = global_position
	_point_from = screen_pos
	# Seen from high up the hand is a speck; grow it to fill the wheel's hole.
	var px_per_m := _screen_radius(get_viewport().get_camera_3d(), global_position, 1.0)
	var hand_px := px_per_m * S.hand_scale * HandVisual.LENGTH
	_point_zoom = maxf(1.0, S.wheel_dead_zone_px * 1.3 / maxf(hand_px, 0.01))


func stop_pointing() -> void:
	_point_anchor = Vector3.INF
	_point_zoom = 1.0


## Grow or shrink the drawn hand. While pointing, its middle (not its
## fingertip) sits on the wheel's centre, so the finger reaches out to a slice.
func _update_point_zoom(delta: float) -> void:
	var w := 1.0 - exp(-12.0 * delta)
	var size: float = lerpf(_visual.scale.x, S.hand_scale * _point_zoom, w)
	var offset := HandVisual.FINGERTIP_OFFSET
	if _point_anchor != Vector3.INF:
		offset.z -= HandVisual.LENGTH * 0.5
	_visual.scale = Vector3.ONE * size
	_visual.position = _visual.position.lerp(offset * size, w)


## Clockwise screen angle from straight up to the mouse, while pointing at a wheel.
func _point_angle() -> float:
	if _point_anchor == Vector3.INF:
		return 0.0
	var d := get_viewport().get_mouse_position() - _point_from
	return atan2(d.x, -d.y) if d.length() > S.wheel_dead_zone_px else 0.0


# --- Press handling: drag the city, pick up, tap, or fly ---

## Whose handle is at `at` on the screen, or null.
func _by_handle(at: Vector2) -> Node3D:
	for handle in handles:
		var who: Node3D = handle.call(at)
		if who:
			return who
	return null


## The hand has whoever's sign is under the press, whatever is behind it. False without one.
func _take_by_sign(at: Vector2) -> bool:
	if get_tree().paused:
		return false
	var who := _by_handle(at)
	if who == null:
		return false
	_press_yours = null
	_press_time = _time()
	_press_frame = Engine.get_process_frames()
	_press_pos = at
	_grab(who)
	_by_sign = true
	return true


## The hand closes on a loose end under the press. False without one.
func _take_end(at: Vector2) -> bool:
	if get_tree().paused:
		return false
	for find in ends:
		_pressed_end = find.call(at)
		if _pressed_end:
			_press = Press.PULLING
			_press_pos = at
			return true
	return false


func _come_off() -> void:
	if is_instance_valid(_pressed_end):
		end_pulled.emit(_pressed_end)
	_pressed_end = null


func _on_press(event: InputEventMouseButton) -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return
	if carried == null and (_take_by_sign(event.position) or _take_end(event.position)):
		return
	var hit := _raycast_mouse(0xFFFFFFFF, true, carried_foot if carried else Vector2.ZERO)
	var paper := paper_at(event.position) if carried == null else null
	if carried == null and paper == null and _near_man() == null and shields.any(func(is_at: Callable) -> bool: return is_at.call(event.position)):
		_press = Press.PENDING_GROUND   # the city can still be dragged by it
		_press_time = _time()
		_press_frame = Engine.get_process_frames()
		_press_pos = event.position
		_press_hit = {}
		_press_yours = null
		_press_paper = null
		return
	if paper:
		hit = {"collider": paper, "position": paper.global_position}
	var yours := _own_building_at(paper) if carried == null else null
	_press_yours = null
	if event.double_click and not yours and not paper is PlotLawn and carried == null:
		_press = Press.NONE
		if hit:
			rig.fly_to(hit.position, _is_grabbable(hit.collider))
		return
	_press_yours = yours
	_press_time = _time()
	_press_frame = Engine.get_process_frames()
	_press_pos = event.position
	_press_hit = hit
	_press_paper = paper
	# While the player has the game paused nothing can be lifted: the city stands still.
	_press_target = null if get_tree().paused or paper or carried else _pick_target(hit)
	_is_near_miss = false
	if _press_target == null and not get_tree().paused and carried == null:
		_press_target = _near_man()   # a near miss never drags the city
		_is_near_miss = _press_target != null
	# Over empty sky the city can still be grabbed: the grip goes on the street plane.
	_press = Press.PENDING_OBJECT if _press_target else Press.PENDING_GROUND


## The building you plan under the mouse or a few pixels beside it, whatever walks before it;
## null over somebody else's. A `paper` hides what is behind it.
func _own_building_at(paper: Node3D) -> Node3D:
	if paper:
		return paper if districts.plans(districts.index_of(paper)) else null
	for k in range(-1, NEAR_LOOKS):
		var beside := Vector2.ZERO if k < 0 else Vector2.from_angle(TAU * k / NEAR_LOOKS) * S.near_house_px
		var hit := _raycast_mouse(LAYER_WORLD, true, beside)
		var building: Node3D = BuildingBox.building_of(hit.collider) if hit else null
		if building and districts.plans(districts.index_of(building)):
			return building
		if building and k < 0:
			return null
	return null


func _on_release() -> void:
	match _press:
		Press.PENDING_OBJECT:
			if _is_near_miss and is_instance_valid(_press_paper):
				paper_clicked.emit(_press_paper)
			elif _is_house_meant():
				_knock_at_house()
			else:
				_tap(_press_target)
		Press.PENDING_GROUND:
			# However slow: a press that is still waiting has opened no tags.
			if carried:
				carried_to.emit(BuildingBox.building_of(_press_hit.get("collider")))
			elif not _press_hit.is_empty():
				if is_instance_valid(_press_paper):
					paper_clicked.emit(_press_paper)
				elif BuildingBox.building_of(_press_hit.collider) == null and _near_man(S.missed_px):
					_snatch()
				else:
					_knock_at_house()
		Press.DRAG_GROUND:
			rig.end_ground_drag()
		Press.PULLING:
			_come_off()   # a plain click does it too
			end_let_go.emit()
		Press.HOLDING:
			if _by_sign and _is_tap():
				_put_back()
			else:
				_release()
	_press = Press.NONE


## A click on a house goes to it, whatever lies or walks before it, unless that is somebody the hand gives
## orders to or an inspector.
func _is_house_meant() -> bool:
	if not is_instance_valid(_press_yours) and BuildingBox.building_of(_press_hit.get("collider")) == null:
		return false
	var who := _press_target as Citizen
	return is_instance_valid(_press_target) and (_is_near_miss or not _press_target is Inspector) \
			and (who == null or who.resident.rank == Resident.Rank.BELIEVER)


## He was just out of reach: the fingers close on air.
func _snatch() -> void:
	_snatch_timer = S.snatch_seconds
	Sfx.play(get_tree(), _press_hit.position, &"cloth", 0.8)


func _knock_at_house() -> void:
	_knock(_press_hit.position, Sfx.surface_of(_press_hit.collider))
	_click_building()


## Is the press so far no more than a click.
func _is_tap() -> bool:
	return _time() - _press_time <= S.tap_max_time \
			and get_viewport().get_mouse_position().distance_to(_press_pos) <= S.drag_threshold_px


func _click_building() -> void:
	if is_instance_valid(_press_yours):
		own_building_clicked.emit(_press_yours)
	elif BuildingBox.building_of(_press_hit.collider):
		building_clicked.emit(_press_hit, _press_pos)


## The window lost focus: the button-up will never arrive, so finish whatever
## the press was doing. A held thing is put down, not thrown.
func _let_go() -> void:
	match _press:
		Press.DRAG_GROUND:
			rig.end_ground_drag()
		Press.HOLDING:
			_release(false)
		Press.PULLING:
			end_let_go.emit()
	_press = Press.NONE


func _update_press() -> void:
	if _press == Press.PULLING:
		if _pressed_end and get_viewport().get_mouse_position().distance_to(_press_pos) > S.pull_px:
			_come_off()
		return
	if _press != Press.PENDING_GROUND and _press != Press.PENDING_OBJECT:
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_press = Press.NONE  # both buttons = camera zoom
		return
	var moved := get_viewport().get_mouse_position().distance_to(_press_pos) > S.drag_threshold_px
	# Where the game runs slowly a quick click lasts a frame or two, however long those take.
	var may_hold := Engine.get_process_frames() - _press_frame >= S.hold_frames
	var long := may_hold and _time() - _press_time > S.tap_max_time
	if _press == Press.PENDING_OBJECT and (moved or long):
		if is_instance_valid(_press_target):
			_grab(_press_target)
		else:
			_press = Press.NONE
	elif _press == Press.PENDING_GROUND and moved and not (carried and keeps_map):
		rig.begin_ground_drag(_press_pos)
		_press = Press.DRAG_GROUND
		_press_yours = null
	elif _press == Press.PENDING_GROUND and may_hold and carried == null and not _press_hit.is_empty() \
			and _time() - _press_time > S.wheel_hold_time:
		# Holding still: the hand rests on the spot and asks what to do there.
		_press = Press.NONE
		_press_yours = null
		long_pressed.emit(_press_hit, _press_pos)


# --- Holding and throwing ---

func _grab(obj: Node3D) -> void:
	held = obj
	_by_sign = false
	_press = Press.HOLDING
	Sfx.play(get_tree(), obj.global_position, Sfx.surface_of(obj), 0.5)
	if held is RigidBody3D:
		_hold_rigid(held)
	if held.has_method("on_grabbed"):
		held.on_grabbed()
	lifted.emit(held)


func _hold_rigid(body: RigidBody3D) -> void:
	body.gravity_scale = 0.0
	body.angular_damp = 6.0
	body.linear_damp = 0.0
	body.sleeping = false


func _pull_held(delta: float) -> void:
	var anchor := global_position - Vector3.UP * 1.2
	var to_anchor := anchor - held.global_position
	if to_anchor.length() > 40.0:
		held.global_position = anchor  # stuck behind something; don't stretch forever
		to_anchor = Vector3.ZERO
	var m := _mass(held)
	var k: float = S.spring_stiffness * m
	var c := 2.0 * S.spring_damping * sqrt(k * m)
	var with_hand := _motion() * S.spring_lead
	if held is RigidBody3D:
		held.apply_central_force(k * to_anchor - c * (held.linear_velocity - with_hand))
	else:
		held.velocity += (k * to_anchor - c * (held.velocity - with_hand)) / m * delta


func _release(allow_throw := true) -> void:
	if not held:
		return
	var v := _throw_velocity() if allow_throw else Vector3.ZERO
	# Intent comes from the mouse: a mouse at rest means "put it down", whatever the hand did.
	if v.length() < S.place_max_speed or _mouse_speed() < S.place_max_mouse_speed:
		v = Vector3.ZERO
	if held is RigidBody3D:
		held.gravity_scale = S.thrown_weight if v != Vector3.ZERO else 1.0
		held.angular_damp = 0.0
		held.linear_damp = S.thrown_drag if v != Vector3.ZERO else 0.0
		held.linear_velocity = v
		held.angular_velocity = Vector3.UP.cross(v).normalized() * minf(v.length() * S.tumble_share, S.tumble_max)
	if held.has_method("on_released"):
		held.on_released(v)
	var body := held
	held = null
	released.emit(body, v.length())


## A click on his sign: up and down again, and that is no throw.
func _put_back() -> void:
	var who := held as Inspector
	if who == null:
		var other := held
		_release(false)
		tapped.emit(other)
		return
	who.gravity_scale = 1.0
	who.angular_damp = 0.0
	held = null
	who.put_back()
	tapped.emit(who)


func _throw_velocity() -> Vector3:
	var v := _motion() * S.throw_multiplier
	# The hand hops up onto every roof it passes: that is no part of the throw.
	var along := Vector2(v.x, v.z).length()
	v.y = clampf(v.y, -along, along * S.throw_lob)
	return v.limit_length(S.throw_max_speed)


## How fast the hand moves, over its last tenth of a second.
func _motion() -> Vector3:
	var oldest := _throw_window_start()
	if oldest < 0:
		return Vector3.ZERO
	var last := _history_time.size() - 1
	var dt := _history_time[last] - _history_time[oldest]
	return (_history_pos[last] - _history_pos[oldest]) / dt


func _record_history() -> void:
	var now := _time()
	if _history_time.size() >= HISTORY_SIZE:
		_drop_oldest_sample()
	_history_time.append(now)
	_history_pos.append(global_position)
	_history_mouse.append(get_viewport().get_mouse_position())
	while _history_time.size() > 2 and now - _history_time[0] > 0.5:
		_drop_oldest_sample()


func _drop_oldest_sample() -> void:
	_history_time.remove_at(0)
	_history_pos.remove_at(0)
	_history_mouse.remove_at(0)


## Index of the sample one throw window before the newest, or -1 if there is
## no time span to measure over.
func _throw_window_start() -> int:
	var last := _history_time.size() - 1
	if last < 1:
		return -1
	var i := last - 1
	while i > 0 and _history_time[last] - _history_time[i] < S.throw_window:
		i -= 1
	return i if _history_time[last] > _history_time[i] else -1


## Mouse speed in pixels per second over the throw window.
func _mouse_speed() -> float:
	var oldest := _throw_window_start()
	if oldest < 0:
		return 0.0
	var last := _history_time.size() - 1
	return _history_mouse[last].distance_to(_history_mouse[oldest]) / (_history_time[last] - _history_time[oldest])


func _tap(obj: Node3D) -> void:
	_tap_timer = 0.25
	if not is_instance_valid(obj):
		return
	Sfx.play(get_tree(), obj.global_position, Sfx.surface_of(obj), 0.6)
	if obj is RigidBody3D:
		var away := obj.global_position - global_position
		away.y = 0
		obj.apply_central_impulse((away.normalized() * 0.5 + Vector3.UP * 0.6) * S.tap_impulse * obj.mass)
	if obj.has_method("on_tapped"):
		obj.on_tapped(global_position)
	tapped.emit(obj)


## A tap on a wall or the street: the nearest door swings open and people nearby look.
func _knock(where: Vector3, surface: StringName) -> void:
	_tap_timer = 0.25
	Sfx.play(get_tree(), where, surface, 0.8)
	var best: Node3D = null
	for door in get_tree().get_nodes_in_group("doors"):
		var d: float = door.global_position.distance_to(where)
		if d < S.knock_radius and (best == null or d < best.global_position.distance_to(where)):
			best = door
	if best:
		best.knock()
	for c in get_tree().get_nodes_in_group("citizens"):
		if c.global_position.distance_to(where) < S.notice_radius:
			c.notice(where)


## Tell everything within the wind's reach about it, plus whatever it reached
## last tick, so things that just fell out of reach can settle.
func _blow() -> void:
	_wind_query.transform = Transform3D(Basis.IDENTITY, global_position)
	var reached := {}
	for near in get_world_3d().direct_space_state.intersect_shape(_wind_query, 128):
		var node: Node = near.collider
		if node.is_in_group("wind_reactive"):
			reached[node] = true
	# Untyped: a tree removed since last tick is a freed key here, and a typed
	# loop variable would fail on it before the validity check.
	for node: Variant in _windy:
		if is_instance_valid(node) and not reached.has(node):
			(node as Node).on_hand_wind(self)
	for node: Node in reached:
		node.on_hand_wind(self)
	_windy = reached


## How strongly the hand's wind reaches `p`: full and sharpening inside the
## inner radius, fading smoothly to zero at the outer one; a moving hand blows harder.
func wind_strength(p: Vector3) -> float:
	var d := global_position.distance_to(p)
	var s := 0.0
	if d < S.wind_full_radius:
		s = 0.5 + 0.5 * pow(1.0 - d / S.wind_full_radius, 2.0)
	elif d < S.wind_fade_radius:
		s = 0.5 * (1.0 - smoothstep(S.wind_full_radius, S.wind_fade_radius, d))
	var motion := clampf(hand_velocity.length() / S.wind_speed_full, 0.0, 1.0)
	return s * lerpf(S.wind_idle, 1.0, motion)


# --- Feedback: hover outline, shadow, throw arc, pose ---

## What the hand is reaching for. One rule for everything grabbable, with no
## per-object code: the whole drawn hand is the grab area, and each object
## counts by its real size on screen, so a big tree is as easy to catch as it
## looks and a far-away person still gets a fair margin. An inspector goes before whatever
## else is there, and his sign is a handle.
func _pick_target(hit: Dictionary) -> Node3D:
	var camera := get_viewport().get_camera_3d()
	var mouse := get_viewport().get_mouse_position()
	var signed := _by_handle(mouse)
	if signed:
		return signed
	var under: Node3D = hit.collider if hit and _is_grabbable(hit.collider) else null
	if under and (under is Inspector or inspectors.out.is_empty()):
		return under
	var reach := maxf(S.pick_assist_px, _screen_radius(camera, global_position, S.hand_scale)) * S.grab_reach
	var px_per_m := _screen_radius(camera, global_position, 1.0)
	var best: Node3D = null
	var best_score := reach
	# Only things near the hand in the world can be under it on screen.
	(_pick_query.shape as SphereShape3D).radius = reach / maxf(px_per_m, 0.01) * 2.0 + 2.0
	_pick_query.transform = Transform3D(Basis.IDENTITY, global_position)
	var seen := {}
	for near in get_world_3d().direct_space_state.intersect_shape(_pick_query, 64):
		var obj: Node3D = near.collider
		if seen.has(obj) or not _is_grabbable(obj) or under and not obj is Inspector:
			continue
		seen[obj] = true
		var bounds := _pick_bounds(obj)
		var center: Vector3 = obj.global_transform * bounds.position
		var radius: float = bounds.size.x
		if camera.is_position_behind(center):
			continue
		# Size helps only up to the hand's own reach, so a big tree crown can't
		# swallow the people standing under it.
		var score := camera.unproject_position(center).distance_to(mouse) - minf(_screen_radius(camera, center, radius), reach)
		if score < reach and obj is Inspector:
			score -= reach * 4.0   # before taxis and passers-by
		if score < best_score:
			best = obj
			best_score = score
	if best:
		var query := PhysicsRayQueryParameters3D.create(camera.global_position, _aim_point(best), LAYER_WORLD)
		query.exclude = rig.faded_rids()
		if get_world_3d().direct_space_state.intersect_ray(query):
			return under  # hidden behind a building
	return best if best else under


## The building whose paper lies at `at` on the screen, or null.
func paper_at(at: Vector2) -> Node3D:
	for find in papers:
		var building: Node3D = find.call(at)
		if building:
			return building
	return null


## The inspector the hand is within `reach` pixels of, or null. The camera makes what hides
## him glass.
func near_inspector(reach: float = S.glass_reach_px) -> Node3D:
	var camera := get_viewport().get_camera_3d()
	var mouse := get_viewport().get_mouse_position()
	var best: Node3D = null
	var best_d := reach
	for inspector in inspectors.out:
		var at := inspector.global_position + Vector3.UP
		var d := camera.unproject_position(at).distance_to(mouse)
		if inspector != held and not camera.is_position_behind(at) and d < best_d:
			best = inspector
			best_d = d
	return best


## Whoever may be lifted (an inspector, a Rep, the Fixer) and is nearest to the hand on the screen,
## near enough for a press to take him, or null. One who hides has to be hit.
func _near_man(reach := S.near_miss_px) -> Node3D:
	var camera := get_viewport().get_camera_3d()
	var mouse := get_viewport().get_mouse_position()
	var best: Node3D = null
	var least := reach
	for body: Node3D in inspectors.out + population.liftable():
		var at := body.global_position + Vector3.UP
		var far := camera.unproject_position(at).distance_to(mouse)
		if far < least and not camera.is_position_behind(at) and not (body is Inspector and (body as Inspector).is_hiding()):
			best = body
			least = far
	return best


## An object's grab sphere, measured once from its meshes: position = centre in
## the object's own space, size.x = radius.
func _pick_bounds(obj: Node3D) -> AABB:
	if obj.has_meta("pick_bounds"):
		return obj.get_meta("pick_bounds")
	var into_obj := obj.global_transform.affine_inverse()
	var box := AABB()
	var first := true
	for mesh in obj.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (into_obj * mesh.global_transform) * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var bounds := AABB(box.get_center(), Vector3.ONE * box.size.length() * 0.3)
	obj.set_meta("pick_bounds", bounds)
	return bounds


func _screen_radius(camera: Camera3D, at: Vector3, world_radius: float) -> float:
	if camera.is_position_behind(at):
		return 0.0
	var edge := at + camera.global_transform.basis.x * world_radius
	return camera.unproject_position(edge).distance_to(camera.unproject_position(at))


func _aim_point(obj: Node3D) -> Vector3:
	return obj.global_transform * _pick_bounds(obj).position


func _update_hover(h: Node3D) -> void:
	if h == hovered:
		return
	if hovered and is_instance_valid(hovered):
		_set_outline(hovered, false)
		if hovered is Inspector:
			(hovered as Inspector).show_liftable(false)
	hovered = h
	if hovered:
		_set_outline(hovered, true)
		if hovered is Inspector:
			(hovered as Inspector).show_liftable(true)
			(hovered as Inspector).look_up()
		elif hovered is Citizen:
			(hovered as Citizen).notice(global_position)


func _set_outline(node: Node, on: bool) -> void:
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = _outline_mat if on else null
		if mesh is BatchedMesh:
			(mesh as BatchedMesh).stand_out(on, BatchedMesh.Why.OUTLINE)


func _update_shadow() -> void:
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position - Vector3.UP * 500.0, LAYER_WORLD | LAYER_PROPS)
	if held is CollisionObject3D:
		query.exclude = [held.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit:
		_shadow.visible = false
		return
	_shadow.visible = true
	var height: float = global_position.y - hit.position.y
	_shadow.global_position = hit.position + Vector3.UP * 0.05
	_shadow.scale = Vector3.ONE * clampf(0.8 + height * 0.08, 0.8, 3.0)
	_shadow_mat.albedo_color.a = clampf(1.0 - height / 25.0, 0.25, 1.0)


func _update_arc() -> void:
	_arc_mesh.clear_surfaces()
	if not held or not S.show_arc:
		return
	var v := _throw_velocity()
	if v.length() < S.arc_min_speed:
		return
	if not (held is RigidBody3D or held is Citizen):
		return  # rooted things don't fly
	var g: float = RIGID_GRAVITY * S.thrown_weight if held is RigidBody3D else (held as Citizen).fall_gravity
	var space := get_world_3d().direct_space_state
	var p: Vector3 = held.global_position
	var step := 0.05
	_arc_mesh.surface_begin(Mesh.PRIMITIVE_LINES, _arc_mat)
	for i in 80:
		var next := p + v * step
		v.y -= g * step
		var query := PhysicsRayQueryParameters3D.create(p, next, LAYER_WORLD)
		var hit := space.intersect_ray(query)
		if hit:
			next = hit.position
		if i % 2 == 0 or hit:
			_arc_mesh.surface_add_vertex(p)
			_arc_mesh.surface_add_vertex(next)
		if hit:
			break
		p = next
	_arc_mesh.surface_end()


func _update_pose(delta: float) -> void:
	_tap_timer -= delta
	_snatch_timer -= delta
	if _tap_timer > 0.0:
		_visual.set_pose(HandVisual.Pose.TAP)
	elif held or _press == Press.DRAG_GROUND or _press == Press.PULLING or _snatch_timer > 0.0:
		_visual.set_pose(HandVisual.Pose.GRAB)
	elif _visual.is_wagging():
		_visual.set_pose(HandVisual.Pose.POINT)
	elif hovered is Inspector:
		_visual.set_pose(HandVisual.Pose.OPEN)   # ready to lift him
	elif hovered or _point_anchor != Vector3.INF:
		_visual.set_pose(HandVisual.Pose.POINT)
	else:
		_visual.set_pose(HandVisual.Pose.OPEN)


# --- Helpers ---

func _is_grabbable(obj: Object) -> bool:
	return obj != null and obj is Node and obj.is_in_group("god_grabbable")


func _mass(obj: Node3D) -> float:
	if obj is RigidBody3D:
		return (obj as RigidBody3D).mass
	if obj is Citizen:
		return (obj as Citizen).mass
	return 1.0


func _time() -> float:
	return Time.get_ticks_msec() / 1000.0


func _raycast_mouse(mask := 0xFFFFFFFF, through_faded := true, beside := Vector2.ZERO) -> Dictionary:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return {}
	var mouse := get_viewport().get_mouse_position() + beside
	var from := camera.project_ray_origin(mouse)
	var query := PhysicsRayQueryParameters3D.create(from, from + camera.project_ray_normal(mouse) * RAY_LENGTH, mask)
	# See-through buildings don't block the hand.
	var exclude: Array[RID] = []
	if through_faded:
		exclude = rig.faded_rids()
	if held is CollisionObject3D:
		exclude.append(held.get_rid())
	query.exclude = exclude
	return get_world_3d().direct_space_state.intersect_ray(query)


## How warm the hand looks: 0 = among skeptics, 1 = among your believers.
func set_power(t: float) -> void:
	_visual.set_power(t)
