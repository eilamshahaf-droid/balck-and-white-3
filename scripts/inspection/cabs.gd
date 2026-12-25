class_name Cabs
extends Node
## Taxis for City Hall's men: one who was thrown so far that he wouldn't make it on foot waves down the nearest parked
## one, once, rides to the corner nearest his door and walks from there. City Hall pays one ride for each block it loses,
## from the second on; what nobody used by the next is gone. One at a time; not the clerk, nor whoever came as a
## neighbour. `-- --taxi=0` turns them off for a game (`InspectorSettings.taxi_on`).

## `who` waves; he gets in; he gets out.
signal hailed(who: Inspector)
signal boarded(who: Inspector)
signal let_out(who: Inspector)

enum Step { NONE, COMING, BOARDING, RIDING }

const I: InspectorSettings = preload("res://data/inspectors.tres")
const Sfx := preload("res://scripts/sfx.gd")
const TRIES := 8   # places it looks at before it parks close to another

@export var inspectors: Inspectors
@export var districts: Districts

var is_on := I.taxi_on

var _is_paid := false    # there is a ride for whoever needs it next
var _was_said := false   # the Secretary told of the first
var _step := Step.NONE
var _who: Inspector
var _cab: Taxi
var _taxis: Array[Taxi] = []
var _corner := Vector2.ZERO         # in the middle of the street
var _kerb := Vector3.ZERO           # where he gets out
var _on_foot: Array[Vector3] = []   # his way from there
var _comes := 0.0                   # metres a second it comes with
var _ride := 0.0                    # seconds from here to the corner
var _boards_in := 0.0
var _is_heard := false   # it was heard to stop, on this way
var _hat: Node3D

@onready var city: City = get_parent()


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--taxi="):
			is_on = arg != "--taxi=0"
	set_physics_process(false)
	districts.block_changed.connect(func(_block: int, state: Districts.State) -> void:
		if state in [Districts.State.TAKEN, Districts.State.FREE] and districts.settled_count() >= I.taxi_from_blocks:
			_is_paid = true)
	inspectors.sent.connect(func(who: Inspector, _from: Node3D) -> void: who.on_his_feet.connect(_look_for_one.bind(who)))


func to_save() -> Dictionary:
	return {"paid": _is_paid, "said": _was_said}


func from_save(saved: Dictionary) -> void:
	_is_paid = saved.get("paid", false)
	_was_said = saved.get("said", false)


## Who waits for one or sits in it, or null.
func rider() -> Inspector:
	return _who


func cab() -> Taxi:
	return _cab


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_who) or _who.is_queued_for_deletion() or _step == Step.COMING and not _who.is_waiting():
		_send_away()
		return
	if _step != Step.BOARDING and not _is_heard and _cab.metres_left() < I.taxi_heard:
		_is_heard = true
		if _step == Step.COMING:
			_sound(&"cab_stops")
		else:   # wherever the player looks: he is back
			Sfx.ui(get_tree(), &"cab_back")
	match _step:
		Step.COMING:
			_who.ride_left = _cab.metres_left() / _comes + _ride + I.taxi_boards
		Step.BOARDING:
			_who.ride_left = _boards_in + _ride
			_boards_in -= delta
			if _boards_in <= 0.0:
				_set_off()
		Step.RIDING:
			_who.ride_left = _cab.metres_left() / I.taxi_speed


## He stands up where he was thrown.
func _look_for_one(who: Inspector) -> void:
	if not is_on or not _is_paid or _step != Step.NONE or who.has_ridden or who.look == Inspector.Look.NEIGHBOUR:
		return
	var walks := who.seconds_away()
	if who.age + walks <= I.patience_seconds or walks <= I.taxi_walks * 2.0:
		return
	_cab = _nearest(who.global_position)
	if _cab == null:
		return
	_who = who
	_find_corner(who)
	var at := _on_street(who.global_position)
	_ride = _length(who.global_position, _way(at, _corner)) / I.taxi_speed
	var side := (Vector2(who.global_position.x, who.global_position.z) - at).normalized()
	_step = Step.COMING
	who.gets_out = _kerb
	who.walks_left = _length(_kerb, _on_foot) / I.speed
	who.hail(_on_ground(at + side * I.taxi_kerb))
	_cab.arrived.connect(_on_there)
	var way := _way(_flat(_cab.global_position), at)
	_comes = maxf(I.taxi_speed, _length(_cab.global_position, way) / I.taxi_comes)
	_is_heard = false
	_cab.drive(way, _comes, false)
	set_physics_process(true)
	hailed.emit(who)
	Voice.say(who, I.taxi_calls, Voice.When.NOW)
	if not _was_said:
		_was_said = true
		Voice.say_as(self, &"secretary", I.taxi_news)


func _sound(event: StringName) -> void:
	Sfx.play(get_tree(), _cab.global_position, event)


func _on_there() -> void:
	match _step:
		Step.COMING:
			_step = Step.BOARDING
			_boards_in = I.taxi_boards
			_sound(&"cab_door")
			_hat = _who.spare_hat()
			_is_paid = false
			_who.get_in(_cab)
			boarded.emit(_who)
		Step.RIDING:
			var who := _who
			_finish()
			who.get_out(_kerb, _on_foot)
			Voice.say(who, Voice.one_of(I.taxi_out), Voice.When.NOW)
			let_out.emit(who)


## With his hat on the roof: that is how one knows who sits in it.
func _set_off() -> void:
	_step = Step.RIDING
	if _hat:
		_cab.add_child(_hat)
		_hat.position = Vector3(0.0, _cab.high / 2.0, 0.0)
		_hat.rotation = Vector3(I.taxi_hat_leans, 0.0, 0.0)
	var stops := Vector2(_kerb.x, _kerb.z)
	var way := _way(_flat(_cab.global_position), _corner)
	way[-1] = _on_ground(_corner + (stops - _corner).normalized() * I.taxi_lane)
	_is_heard = false
	_sound(&"cab_leaves")
	_cab.drive(way, I.taxi_speed, true)


## The hand has him, or he is gone: the taxi parks where it is.
func _send_away() -> void:
	if is_instance_valid(_cab):
		var way: Array[Vector3] = [_free_place(_flat(_cab.global_position))]
		_cab.arrived.disconnect(_on_there)
		if _flat(way[0]).distance_to(_flat(_cab.global_position)) > I.taxi_heard:
			_sound(&"cab_leaves")
		_cab.drive(way, I.taxi_speed, true)
	_finish()


func _finish() -> void:
	if is_instance_valid(_cab) and _cab.arrived.is_connected(_on_there):
		_cab.arrived.disconnect(_on_there)
	if is_instance_valid(_hat):
		_hat.queue_free()
	_hat = null
	_cab = null
	_who = null
	_step = Step.NONE
	set_physics_process(false)


## The place on his way to the door from which he walks the last seconds, and that way.
func _find_corner(who: Inspector) -> void:
	var way := who.route_left().duplicate()
	var left := I.taxi_walks * I.speed
	_on_foot = []
	while way.size() > 1:
		var end: Vector3 = way[-1]
		var before: Vector3 = way[-2]
		_on_foot.push_front(end)
		var far := end.distance_to(before)
		if far >= left:
			var stop := end.move_toward(before, left)
			_corner = Vector2(stop.x, stop.z)
			break
		left -= far
		way.pop_back()
		_corner = _flat(before)
	var along := _corner.direction_to(_flat(_on_foot[0]))
	for n in TRIES:   # not onto another taxi
		if _is_free(_corner + along.orthogonal() * I.taxi_lane):
			break
		_corner -= along * I.taxi_apart / 2.0
	_kerb = _on_ground(_corner + along.orthogonal() * I.taxi_kerb)


func _free_place(near: Vector2) -> Vector3:
	var spot := city.plan.on_road(near)
	for n in TRIES * 2:   # this way and that
		var along := spot.along + ceilf(n / 2.0) * I.taxi_apart / 2.0 * (1.0 if n % 2 else -1.0)
		var middle := city.plan.on_way(spot.road, clampf(along, 0.0, city.plan.length_of(spot.road)))
		if _is_free(middle.origin + middle.x * I.taxi_lane):
			return _on_ground(middle.origin + middle.x * I.taxi_lane)
	return _on_ground(near)


func _is_free(p: Vector2) -> bool:
	for taxi in _taxis:
		if taxi != _cab and is_instance_valid(taxi) and _flat(taxi.global_position).distance_to(p) < I.taxi_apart:
			return false
	return true


func _nearest(to: Vector3) -> Taxi:
	if _taxis.is_empty():
		_taxis.assign(city.get_children().filter(func(child: Node) -> bool: return child is Taxi))
	var best: Taxi = null
	var least := INF
	for taxi in _taxis:
		if not is_instance_valid(taxi) or not taxi.is_parked():
			continue
		var metres := city.way_length(city.nearest_node(taxi.global_position), to)
		if metres < least:
			least = metres
			best = taxi
	return best


## Along the streets from `from` to `to`, both on one.
func _way(from: Vector2, to: Vector2) -> Array[Vector3]:
	var points := PackedVector2Array([_middle(from)])
	for n in city.route(city.plan.nearest_node(from), city.plan.nearest_node(to)):
		points.append(city.plan.nodes[n])
	points.append(to)
	if points.size() > 3 and _turns_back(points[0], points[1], points[2]):
		points.remove_at(1)
	if points.size() > 3 and _turns_back(points[-3], points[-2], points[-1]):
		points.remove_at(points.size() - 2)
	if points.size() == 3 and _turns_back(points[0], points[1], points[2]):
		points.remove_at(1)
	var way: Array[Vector3] = []
	for p in points.slice(1):
		way.append(_on_ground(p))
	return way


## Would it go past `b` only to come back.
func _turns_back(a: Vector2, b: Vector2, c: Vector2) -> bool:
	return a.direction_to(b).dot(b.direction_to(c)) < -0.5


func _length(from: Vector3, way: Array[Vector3]) -> float:
	var metres := 0.0
	for p in way:
		metres += _flat(from).distance_to(_flat(p))
		from = p
	return metres


func _on_street(p: Vector3) -> Vector2:
	return _middle(_flat(p))


func _middle(p: Vector2) -> Vector2:
	var spot := city.plan.on_road(p)
	return city.plan.on_way(spot.road, spot.along).origin


func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _on_ground(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y)
