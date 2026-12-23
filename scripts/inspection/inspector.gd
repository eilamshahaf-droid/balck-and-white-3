class_name Inspector
extends RigidBody3D
## One City Hall inspector: he walks the streets from a key building to the door he was
## sent to. The hand can lift him and set him down (or throw him) somewhere else; he
## lies there a moment, gets up and starts walking again. Inspectors decides what
## happens when he arrives.

## The hand let go of him (thrown or set down).
signal thrown
## He set out along a new way (InspectorTrails draws it).
signal set_out
## He lay there once too often: he goes back to his office.
signal had_enough

enum State { WALKING, HELD, FLYING }

const I: InspectorSettings = preload("res://data/inspectors.tres")
const BODY := Vector3(0.6, 1.0, 0.4)
const HEAD := Vector3(0.38, 0.38, 0.38)
const HAT := Vector3(0.5, 0.12, 0.5)
const HEIGHT := 1.8
const REST_SPEED := 0.4
const LOST_BELOW := -30.0

## The building he is after: one of yours, or a key building with the Fixer at its door.
var building: Node3D
var arrived := false
## Seconds since he left his office.
var age := 0.0
## He was at a door and asked for his paperwork: he asks only once.
var asked := false
## And got so much of it.
var took := 0.0
## Seconds he still has to look around at the door.
var inspecting_left := I.inspect_seconds
## Fell off the world.
var lost := false

var _state := State.WALKING
var _throws := 0
var _goes_home := false
var _down := 0.0
var _city: City
var _goal := Vector3.ZERO
var _route: Array[Vector3] = []
var _rest := 0.0
var _body := Node3D.new()   # what is seen of him, apart from his physics
var _hint: Tween


func build(coat: Material, skin: Material) -> void:
	add_to_group("god_grabbable")
	set_meta("surface", &"flesh")
	mass = I.mass
	add_child(_body)
	collision_layer = 4
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(BODY.x, HEIGHT, BODY.z)
	shape.shape = box
	shape.position.y = HEIGHT / 2.0
	add_child(shape)
	_part(BODY, Vector3(0.0, 0.5 + BODY.y / 2.0, 0.0), coat)
	_part(HEAD, Vector3(0.0, 0.5 + BODY.y + HEAD.y / 2.0, 0.0), skin)
	_part(HAT, Vector3(0.0, 0.5 + BODY.y + HEAD.y + HAT.y / 2.0, 0.0), coat)
	_part(Vector3(BODY.x * 0.8, 0.5, BODY.z), Vector3(0.0, 0.25, 0.0), coat)


## The hand is over him: he rises a little off the street, to say he can be lifted.
func show_liftable(on: bool) -> void:
	if _hint:
		_hint.kill()
	_hint = create_tween()
	_hint.tween_property(_body, ^"position:y", I.hover_lift if on else 0.0, I.hover_seconds)


## The corners of the walk left, from where he stands to the door; empty when he isn't
## walking.
func route_left() -> Array[Vector3]:
	return _route if _state == State.WALKING else ([] as Array[Vector3])


## Seconds of walking left to the door from where he is, were he to walk all the way.
func seconds_away() -> float:
	var metres := 0.0
	var from := global_position
	from.y = 0.0
	for p in _route:
		metres += from.distance_to(p)
		from = p
	return metres / I.speed


## Seconds until he gives up and goes home.
func patience_left() -> float:
	return I.patience_seconds - age


## Walk along the streets of `city` to `goal`, from wherever he stands now.
func head_for(city: City, goal: Vector3) -> void:
	_city = city
	_goal = goal
	_route.clear()
	for n in city.route(city.nearest_node(global_position), city.nearest_node(goal)):
		_route.append(city.node_position(n))
	_route.append(Vector3(goal.x, 0.0, goal.z))
	arrived = false
	_state = State.WALKING
	set_out.emit()


## Back to his office at `door`, where he is seen no more.
func go_home(city: City, door: Vector3) -> void:
	_goes_home = true
	head_for(city, door)


func _physics_process(delta: float) -> void:
	age += delta
	match _state:
		State.WALKING:
			_walk(delta)
		State.FLYING:
			_fly(delta)


func on_grabbed() -> void:
	_state = State.HELD
	arrived = false
	freeze = false


func on_released(_throw_velocity: Vector3) -> void:
	lie_down(I.stun_seconds * pow(1.0 - I.stun_shortens, _throws))
	_throws += 1
	thrown.emit()


## Drop where he is and stay down `seconds` once he has come to rest (the balance bot's
## stand-in for a throw uses it too).
func lie_down(seconds: float) -> void:
	_state = State.FLYING
	freeze = false
	arrived = false
	_rest = 0.0
	_down = seconds


func is_walking() -> bool:
	return _state == State.WALKING


## Where the hand should aim to pick him.
func aim_point() -> Vector3:
	return global_position + Vector3.UP * (HEIGHT / 2.0)


func _walk(delta: float) -> void:
	if _route.is_empty():
		arrived = true
		if _goes_home:
			queue_free()
		return
	var to_point := _route[0] - global_position
	to_point.y = 0.0
	var reach := I.arrive_radius if _route.size() == 1 else I.speed * delta + 0.5
	if to_point.length() <= reach:
		_route.pop_front()
		return
	var dir := to_point.normalized()
	rotation = Vector3(0.0, atan2(dir.x, dir.z), 0.0)
	global_position = Vector3(global_position.x + dir.x * I.speed * delta, 0.0,
			global_position.z + dir.z * I.speed * delta)


## Thrown or dropped: once he has come to rest he lies there a moment, then gets up.
func _fly(delta: float) -> void:
	if global_position.y < LOST_BELOW:
		lost = true
		return
	if linear_velocity.length() > REST_SPEED:
		_rest = 0.0
		return
	_rest += delta
	if _rest < _down:
		return
	freeze = true
	global_position.y = 0.0
	if I.throws_home > 0 and _throws >= I.throws_home:
		had_enough.emit()
	else:
		head_for(_city, _goal)


func _part(size: Vector3, at: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = SharedMeshes.box(Vector3.ONE)
	mesh.material_override = material
	mesh.scale = size
	mesh.position = at
	_body.add_child(mesh)


## What a saved city keeps of him (Saving). One who is in the air or lies on the street is
## on his feet again when it opens.
func to_save() -> Dictionary:
	return {"at": Vector2(global_position.x, global_position.z), "age": age, "throws": _throws,
			"asked": asked, "took": took, "inspecting_left": inspecting_left}


func from_save(saved: Dictionary) -> void:
	global_position = Vector3(saved.at.x, 0.0, saved.at.y)
	age = saved.age
	_throws = saved.throws
	asked = saved.asked
	took = saved.get("took", 0.0)
	inspecting_left = saved.inspecting_left
	head_for(_city, _goal)
