class_name Street
extends Node
## The residents who are out on the street: one body for about every
## residents_per_body residents, and at least one from every lived-in home.
## Out of the god's view, a skeptic now and then goes home and a housemate
## comes out in the same body, so everyone gets their turn outside and each
## building keeps its people on its corner. Believers stay out.

## A body the hand let go of is back on its feet.
signal set_down(c: Citizen)
## A body stopped sitting in on a building.
signal stopped_occupying(c: Citizen)


var bodies: Array[Citizen] = []

# Loaded at run time: a parse-time preload would load the element scripts before
# their class_name is registered and break the typed arrays.
var _people: PeopleSettings = load("res://data/people.tres")
var _city: Node3D
var _by_home: Dictionary = {}   # building -> Array[Resident], shared with Population
var _swap_timer := 0.0
var _rng := RandomNumberGenerator.new()


func _physics_process(delta: float) -> void:
	_swap_timer -= delta
	if _swap_timer > 0.0:
		return
	_swap_timer = _people.swap_interval
	_swap_someone()


## Put the first bodies on the street: one from every lived-in home, then a
## random sample up to the ratio.
func fill(city: Node3D, by_home: Dictionary, residents: Array[Resident]) -> void:
	_city = city
	_by_home = by_home
	for home: Node3D in _by_home:
		var people: Array = _by_home[home]
		if not people.is_empty():
			_spawn(people[_rng.randi() % people.size()])
	var wanted := ceili(float(residents.size()) / _people.residents_per_body)
	var order := residents.duplicate()
	order.shuffle()
	for r: Resident in order:
		if bodies.size() >= wanted:
			break
		if r.body == null:
			_spawn(r)


## Bring `r` out onto the street now, in a skeptic's body: a housemate's if
## one is out, else anyone's, else a new one. Someone the Committee needs outside (a
## trainee, a Rep, the Fixer) must never be left without a body: Campaigns can only send
## a Rep who has one, so a bodiless Rep stood idle for good.
func bring_out(r: Resident) -> void:
	for c in bodies:
		if c.resident.home == r.home and _spare(c):
			_give_body(r, c)
			return
	for _attempt in 32:
		if bodies.is_empty():
			break
		var c := bodies[_rng.randi() % bodies.size()]
		if _spare(c):
			_give_body(r, c)
			return
	_spawn(r)


## Take `r` off the street: their body goes to someone of the same home who is
## indoors, or to anyone indoors. With nobody left indoors the body goes too: a Manager
## left on the street passes for a free Rep.
func put_away(r: Resident) -> void:
	var c := r.body
	var other := _indoors_at(r.home)
	var homes := _by_home.keys()
	var start := _rng.randi() % homes.size()
	for k in homes.size():
		if other:
			break
		other = _indoors_at(homes[(start + k) % homes.size()])
	if other:
		_give_body(other, c)
		return
	r.body = null
	bodies.erase(c)
	c.queue_free()


## The resident whose body stands nearest `p` on the ground, within `radius`; null if none.
func resident_near(p: Vector3, radius: float) -> Resident:
	var best: Resident = null
	var best_d := radius
	for c in bodies:
		var d := Vector2(c.global_position.x - p.x, c.global_position.z - p.z).length()
		if d < best_d:
			best_d = d
			best = c.resident
	return best


func _spawn(r: Resident) -> void:
	var c := Citizen.new()
	c.city = _city
	c.resident = r
	c.collision_layer = _city.LAYER_CITIZENS
	c.collision_mask = _city.LAYER_WORLD
	r.body = c
	bodies.append(c)
	_city.add_child(c)
	c.set_down.connect(func() -> void: set_down.emit(c))
	c.stopped_occupying.connect(func() -> void: stopped_occupying.emit(c))
	c.tree_exiting.connect(func() -> void: bodies.erase(c), CONNECT_ONE_SHOT)


func _swap_someone() -> void:
	if bodies.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	for _attempt in 8:
		var c := bodies[_rng.randi() % bodies.size()]
		if not _spare(c) or _seen_by(camera, c.global_position):
			continue
		var home := c.resident.home
		if _seen_by(camera, _city.node_position(_city.nearest_node(home.global_position))):
			continue
		var r := _indoors_at(home)
		if r:
			_give_body(r, c)
			return


## Can `c`'s body go to someone else? Not a member's, and not someone's with a post
## (a trainee walking to the Office still needs it).
func _spare(c: Citizen) -> bool:
	return c.can_answer() and not c.resident.is_believer() \
			and c.resident.job == Resident.Job.FREE


## A random resident of `home` who is indoors and could go out, or null. A Manager stays
## in: on the street he would pass for a free Rep.
func _indoors_at(home: Node3D) -> Resident:
	var people: Array = _by_home.get(home, [])
	if people.is_empty():
		return null
	var start := _rng.randi() % people.size()
	for k in people.size():
		var r: Resident = people[(start + k) % people.size()]
		if r.body == null and r.job != Resident.Job.MANAGER:
			return r
	return null


func _give_body(r: Resident, c: Citizen) -> void:
	c.resident.body = null
	r.body = c
	c.become(r)


func _seen_by(camera: Camera3D, p: Vector3) -> bool:
	return camera != null and camera.is_position_in_frustum(p)
