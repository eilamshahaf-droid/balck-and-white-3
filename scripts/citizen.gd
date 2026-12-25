class_name Citizen
extends CharacterBody3D
## The body of a city resident: walks between intersections near home, falls, gets up,
## goes where he is sent. Who the person is (name, home, family, rank) lives on the
## Resident record, so it outlasts this body.

## Back on our feet after the hand dropped or threw us.
signal set_down
## The hand tapped him.
signal tapped

enum State { WALKING, HELD, FALLING, DOWN, GETTING_UP }

const UPRIGHT := Quaternion.IDENTITY
const U: UnitSettings = preload("res://data/units.tres")
# Loaded at run time: a parse-time preload would load the element scripts before
# their class_name is registered and break the typed arrays.
var _people: PeopleSettings = load("res://data/people.tres")

var city: Node3D
## Used by the god's hand: heavier things lag and swing more when held.
var mass := 1.0
var fall_gravity := _people.gravity
var grid := 0
var state := State.WALKING
var speed := 3.0
var target := Vector3.ZERO
var lane_offset := Vector3.ZERO

## Population hands every resident's body its record before adding it. A body
## spawned without one (a passer-by, an inspector) keeps this anonymous record.
var resident := Resident.new()
## The street node nearest home: people wander around it.
var home := 0
## Stand still instead of walking the streets.
var idle := false
## Sent to work: walking to a building, or standing at it.
var on_errand := false
## On an errand and already standing at the spot.
var errand_arrived := false

## The body's pose (tumbling, lying down). The crowd (crowd.gd) draws every
## body; this mesh stays hidden and gives the hand its size, and shows only
## while the hand outlines this person, since the outline is drawn on it.
var _came_from := -1   # the node walked from, so people don't turn back at every step
var _body: MeshInstance3D

var _own_mat: StandardMaterial3D
var _fall_speed := 0.0
var _pause := 0.0
var _spin := Vector3.ZERO      # tumble while flying, radians per second around this axis
var _down_timer := 0.0
var _lying := Quaternion.IDENTITY
var _errand_route: Array[Vector3] = []
var _errand_time := 0.0
var _errand_line := ""
var _errand_face := Vector3.ZERO
var _errand_say := 0.0
var _yawn_left := 0.0          # seconds of a yawn still to come
## Hanging draws him on the screen instead.
var is_on_paper := false
var _from_hand := false       # the fall in progress started in the hand


func _ready() -> void:
	add_to_group("citizens")
	add_to_group("god_grabbable")

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)

	_body = MeshInstance3D.new()
	_body.mesh = SharedMeshes.capsule(0.35, 1.8)
	_body.position.y = 0.9
	_body.visible = false
	add_child(_body)
	Crowd.join(self)

	speed = randf_range(_people.walk_speed_min, _people.walk_speed_max)
	if resident.id < 0:
		resident.color = Color.from_hsv(randf(), 0.45, 0.85)
	if resident.home:
		grid = city.nearest_node(resident.home.global_position)
	home = grid
	lane_offset = Vector3(randf_range(-_people.lane_spread, _people.lane_spread), 0, randf_range(-_people.lane_spread, _people.lane_spread))
	position = city.node_position(grid) + lane_offset + Vector3.UP * 0.1
	_pick_next_target()


func _physics_process(delta: float) -> void:
	_yawn_left -= delta
	var alone := _body.material_overlay != null and not is_on_paper
	if alone != _body.visible:
		_show_own_body(alone)
	match state:
		State.HELD:
			move_and_slide()  # The god's hand drives our velocity through a spring.
		State.FALLING:
			velocity.y -= fall_gravity * delta
			_fall_speed = maxf(_fall_speed, -velocity.y)
			move_and_slide()
			if _spin != Vector3.ZERO:
				_body.quaternion = (Quaternion(_spin.normalized(), _spin.length() * delta) * _body.quaternion).normalized()
			if is_on_floor():
				_land()
			elif global_position.y < -30.0:
				_respawn()
		State.DOWN:
			# Lie where we fell, sliding to a stop, then get up.
			velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
			velocity.y -= fall_gravity * delta
			move_and_slide()
			_body.quaternion = _body.quaternion.slerp(_lying, 1.0 - exp(-12.0 * delta))
			_body.position.y = lerpf(_body.position.y, 0.35, 1.0 - exp(-12.0 * delta))
			_down_timer -= delta
			if _down_timer <= 0.0:
				state = State.GETTING_UP
				_down_timer = _people.get_up_time
		State.GETTING_UP:
			var w := 1.0 - exp(-8.0 * delta)
			_body.quaternion = _body.quaternion.slerp(UPRIGHT, w)
			_body.position.y = lerpf(_body.position.y, 0.9, w)
			_down_timer -= delta
			if _down_timer <= 0.0:
				_stand_up()
		State.WALKING:
			if idle:
				return
			if _pause > 0.0:
				_pause -= delta
				return
			if on_errand:
				_walk_errand(delta)
				return
			var to_target := target - global_position
			to_target.y = 0
			if to_target.length() < 0.6:
				_pick_next_target()
			else:
				_step_toward(target, speed, delta)


func _exit_tree() -> void:
	Crowd.leave(self)


## Where the crowd draws this body (nowhere while it shows its own mesh).
func body_transform() -> Transform3D:
	if _body.visible or is_on_paper:
		return Transform3D(Basis.from_scale(Vector3.ZERO), global_position)
	var t := global_transform * _body.transform
	if _yawn_left > 0.0:   # he stretches, from the feet up
		var far := sin(PI * _yawn_left / _people.yawn_seconds) * _people.yawn_stretch
		t = Transform3D(t.basis.scaled(Vector3(1.0 - far * 0.4, 1.0 + far, 1.0 - far * 0.4)),
				global_position + (t.origin - global_position) * (1.0 + far))
	if not resident.is_priest():
		return t
	# Grow about the feet, so a priest doesn't sink into the street.
	var s := _people.priest_scale
	return Transform3D(t.basis.scaled(Vector3.ONE * s), global_position + (t.origin - global_position) * s)


## Which way his head points while he flies.
func body_up() -> Vector3:
	return (global_basis * _body.basis).y


## It is catching: he stretches, and walks on.
func yawn() -> void:
	_yawn_left = _people.yawn_seconds


## The body's colour: by rank for the cult's people (UnitSettings.rank_colors),
## their own for everyone else. With the debug view on (B): gold = believer.
func body_color() -> Color:
	if city.show_belief:
		return Color(1.0, 0.8, 0.1) if resident.is_believer() else Color.WHITE
	if resident.is_believer():
		return U.color(resident.rank)
	return resident.color


func _turn_to(p: Vector3) -> void:
	var d := p - global_position
	rotation.y = atan2(d.x, d.z)


## Go to work: walk to `spot` (by the corner nearest to it, or straight there from nearer by), then stand there facing `face` for
## `stay` seconds, now and then saying `line`.
func send_on_errand(spot: Vector3, face: Vector3, stay: float, line: String) -> void:
	on_errand = true
	errand_arrived = false
	var corner: Vector3 = city.node_position(city.nearest_node(spot))
	var door := Vector3(spot.x, corner.y, spot.z)
	_errand_route = [door]
	if door.distance_to(Vector3(global_position.x, corner.y, global_position.z)) > door.distance_to(corner):
		_errand_route.push_front(corner + lane_offset * 0.3)
	_errand_time = stay
	_errand_line = line
	_errand_face = face
	# Start at different moments, so a group doesn't chant in unison.
	_errand_say = randf_range(0.0, _people.errand_line_max)


## Free to be sent: walking the streets, not busy with anything else.
func can_answer() -> bool:
	return state == State.WALKING and not on_errand and not idle


## Seconds he still lies where he was thrown; 0 for one on his feet.
func down_seconds() -> float:
	return _down_timer if state == State.DOWN else 0.0


## Seconds he still walks on his errand.
func errand_seconds() -> float:
	var far := 0.0
	var from := global_position
	for spot in _errand_route:
		far += Vector2(spot.x - from.x, spot.z - from.z).length()
		from = spot
	return far / speed if on_errand else 0.0


func end_errand() -> void:
	if not on_errand:
		return
	on_errand = false
	errand_arrived = false
	resume_walking()


func _walk_errand(delta: float) -> void:
	if not _errand_route.is_empty():
		var to_point := _errand_route[0] - global_position
		to_point.y = 0
		if to_point.length() < 0.8:
			_errand_route.pop_front()
			return
		_step_toward(_errand_route[0], speed, delta)
		return
	errand_arrived = true
	_turn_to(_errand_face)
	_errand_say -= delta
	if _errand_say <= 0.0:
		_errand_say = randf_range(_people.errand_line_min, _people.errand_line_max)
		# Only some speak each time, so a crowd's lines stay readable.
		if _errand_line != "" and randf() < _people.errand_line_chance:
			Voice.say(self, _errand_line, Voice.When.MUMBLED)
	_errand_time -= delta
	if _errand_time <= 0.0:
		end_errand()


## The hand outlines what it hovers by drawing over its meshes, so a hovered
## person leaves the crowd and shows a mesh of their own until it lets go.
func _show_own_body(on: bool) -> void:
	_body.visible = on
	if not on:
		return
	if _own_mat == null:
		_own_mat = StandardMaterial3D.new()
		_body.material_override = _own_mat
		ArtStyle.restyle(_body)
	_own_mat.albedo_color = body_color()


## Walk toward `point` without the physics engine: the streets are flat, so a
## walker only needs a position. Up on a roof or a kerb, physics keeps them
## from walking through walls and lets them step down.
func _step_toward(point: Vector3, pace: float, delta: float) -> void:
	var dir := point - global_position
	dir.y = 0.0
	dir = dir.normalized()
	rotation.y = atan2(dir.x, dir.z)
	if global_position.y > point.y + 0.5:
		velocity = Vector3(dir.x * pace, -1.0, dir.z * pace)
		move_and_slide()
		return
	global_position = Vector3(global_position.x + dir.x * pace * delta, point.y,
			global_position.z + dir.z * pace * delta)


func on_grabbed() -> void:
	_from_hand = true
	on_errand = false
	errand_arrived = false
	state = State.HELD
	velocity = Vector3.ZERO
	_spin = Vector3.ZERO
	_body.quaternion = UPRIGHT
	_body.position.y = 0.9


## Tapped by the hand.
func on_tapped(from: Vector3) -> void:
	notice(from)
	tapped.emit()


## Something happened at `from` (a tap, a knock, a car alarm): stop and look.
func notice(from: Vector3) -> void:
	if state != State.WALKING:
		return
	_pause = randf_range(_people.notice_pause_min, _people.notice_pause_max)
	_turn_to(from)


## Where the hand should aim to pick this person.
func aim_point() -> Vector3:
	return global_position + Vector3.UP * 0.9


func on_released(throw_velocity: Vector3) -> void:
	state = State.FALLING
	_fall_speed = 0.0
	var throw_speed := throw_velocity.length()
	# Who has work to go to is set down more often than thrown: a hand that still moves a little is no throw.
	if resident and (resident.preaches() or resident.rank == Resident.Rank.AGENT) and throw_speed < _people.set_down_speed:
		throw_velocity = Vector3.ZERO
		throw_speed = 0.0
	velocity = throw_velocity
	if throw_speed > _people.tumble_min_speed:
		var axis := throw_velocity.cross(Vector3.UP)
		if axis.length() < 0.01:
			axis = Vector3.RIGHT
		_spin = axis.normalized() * clampf(throw_speed * 0.5, 2.0, 14.0)
	else:
		_spin = Vector3.ZERO


func _land() -> void:
	var impact := _fall_speed + Vector2(velocity.x, velocity.z).length() * 0.5
	# A gentle drop from the hand lands on its feet, even from the height the hand carries people at.
	var soft_limit := _people.set_down_max_impact if _from_hand else _people.hard_landing_speed * 0.6
	if _spin == Vector3.ZERO and impact < soft_limit:
		_body.quaternion = UPRIGHT
		_stand_up()
		return
	# Knocked down: lie flat, facing the way we were flying, for longer the harder the fall.
	_spin = Vector3.ZERO
	state = State.DOWN
	_down_timer = clampf(1.0 + impact * 0.1, 1.0, 4.0)
	var heading := atan2(velocity.x, velocity.z) - rotation.y
	_lying = Quaternion(Vector3.UP, heading) * Quaternion(Vector3.RIGHT, PI / 2.0)


func _stand_up() -> void:
	_body.quaternion = UPRIGHT
	_body.position.y = 0.9
	state = State.WALKING
	velocity = Vector3.ZERO
	grid = city.nearest_node(global_position)
	target = city.node_position(grid) + lane_offset
	if _from_hand:
		_from_hand = false
		set_down.emit()


## Fell off the world: back home.
func _respawn() -> void:
	state = State.WALKING
	grid = home
	global_position = city.node_position(grid) + lane_offset + Vector3.UP * 0.1
	velocity = Vector3.ZERO
	_spin = Vector3.ZERO
	_body.quaternion = UPRIGHT
	_body.position.y = 0.9
	_pick_next_target()


## Back to walking the streets from wherever this person is now.
func resume_walking() -> void:
	idle = false
	grid = city.nearest_node(global_position)
	target = city.node_position(grid) + lane_offset


## Moved house: start again from the corner nearest the new home.
func settle_at_home() -> void:
	move_out()
	grid = home
	global_position = city.node_position(grid) + lane_offset + Vector3.UP * 0.1
	resume_walking()


## Become `r`, who just stepped out of their home: the body is reused for
## someone else instead of making a new one (Population keeps a fixed number
## of people on the street).
func become(r: Resident) -> void:
	resident = r
	speed = randf_range(_people.walk_speed_min, _people.walk_speed_max)
	end_errand()
	idle = false
	_pause = 0.0
	settle_at_home()


## The home (or post) changed while this person is out: from now on they wander
## around the new one, walking there instead of appearing at it.
func move_out() -> void:
	var base: Node3D = resident.post if resident.post else resident.home
	home = city.nearest_node(base.global_position)


func _pick_next_target() -> void:
	# Everyone has a neighbourhood: believers gather where they live.
	var next: int = city.random_neighbor(grid, _came_from)
	for attempt in 4:
		if city.node_position(next).distance_to(city.node_position(home)) <= _people.home_range + resident.strays:
			break
		next = city.random_neighbor(grid, _came_from)
	_came_from = grid
	grid = next
	target = city.node_position(grid) + lane_offset
