class_name Carriers
extends Node3D
## A house on the hands of its neighbours: they get under it, lift, and walk off with it along the street, or bring it
## and set it down. After Freedom everybody walks at their own pace and it rocks; after Control they are Reps, in
## step, and it stands still in the air. All that hangs on the house goes along (Districts.house_moved).

const S: AlongSettings = preload("res://data/along.tres")
const FURNITURE := "res://assets/models/kenney_furniture/%s.glb"
enum Trip { NONE, LEAVES, COMES }

const BESIDE := 1.2   # metres from the corner of the house to the first of them

var districts: Districts

## Metres on its way from where it stands: first out to the middle of the street, then along it.
var gone := 0.0
## How high it is, 0 (on the ground) to 1 (on their hands).
var up := 0.0
## How crooked it stands, 0 to 1.
var crooked := 0.0
## They lean on it to straighten it.
var leaning := false

var _index := -1
var _house: Node3D
var _stands := Transform3D()   # where it does
var _half := Vector3.ZERO
var _in_step := false
var _crew := Node3D.new()      # goes with it, and stays level
var _people: Array[Neighbour] = []
var _places: Array[Vector3] = []
var _clock := 0.0
var _goes_in: Tween
var _road := 0
var _along := 0.0              # where on the road it comes out,
var _way := 1.0                # which way it goes from there,
var _out := 0.0                # and how far off that is
var _start := Vector2.ZERO     # the way the road runs there


func _init(all: Districts) -> void:
	districts = all
	add_child(_crew)
	set_process(false)


## Get under house `index`. `how` it ended says who comes; on a `trip` the sofa, the lamp and the Secretary come too,
## and stand as they walk: away from its place, or to it.
func take(index: int, how: Carried.How, trip := Trip.NONE) -> void:
	_index = index
	_house = districts.buildings[index]
	_stands = _house.global_transform
	_half = BuildingBox.size_of(_house) / 2.0
	_in_step = how == Carried.How.CONTROL
	if _house.has_meta(&"door"):
		var door: Node3D = _house.get_meta(&"door")
		if door.get_parent() != _house:
			door.reparent(_house)
	_find_way()
	for k in S.before + S.behind:
		var front := k < S.before
		var row := S.before if front else S.behind
		var at := (k if front else k - S.before) / maxf(row - 1.0, 1.0)
		_add(Vector3(lerpf(-1.0, 1.0, at) * (_half.x - BESIDE), 0.0, -_half.z - 0.5 if front else _half.z + 0.5),
				S.rep_color if _in_step else S.colors[k % S.colors.size()])
	if trip != Trip.NONE:
		var ahead := _side() * (1.0 if trip == Trip.LEAVES else -1.0)
		_add(Vector3(ahead * (_half.x + S.ahead), 0.0, -_half.z), S.secretary_color)
		if not _in_step:
			_add(Vector3(-ahead * (_half.x + S.trail), 0.0, -_half.z * 0.6), S.colors[6], &"loungeSofa")
			_add(Vector3(-ahead * (_half.x + S.trail * 2.0), 0.0, -_half.z), S.colors[3], &"lampSquareFloor")
	set_process(true)
	_show()


## Let go of it: it stands where it stood.
func leave() -> void:
	gone = 0.0
	up = 0.0
	crooked = 0.0
	leaning = false
	_show()
	set_process(false)
	if _goes_in:
		_goes_in.kill()
	for one in _people:
		one.queue_free()
	_people.clear()
	_places.clear()


## The middle of its place on the ground.
func stands() -> Vector3:
	return Vector3(_stands.origin.x, 0.0, _stands.origin.z)


## Its place, as a building stands there.
func lot() -> Transform3D:
	return _stands


## Under the middle of the house, wherever it is now.
func is_over() -> Vector3:
	return _crew.global_position


## Metres from its place to the middle of the street.
func to_street() -> float:
	return _out


## They go in through the door in `seconds`.
func go_in(seconds: float) -> void:
	var door := Vector3(0.0, 0.0, -_half.z)
	_goes_in = create_tween().set_parallel()
	for k in _people.size():
		_goes_in.tween_method(func(share: float) -> void:
			_places[k] = _places[k].lerp(door, share)
			_people[k].scale = Vector3.ONE * (1.0 - maxf(share - 0.8, 0.0) * 4.9), 0.0, 1.0, seconds * (0.6 + 0.4 * k / _people.size()))


func _process(delta: float) -> void:
	_clock += delta
	_show()


## Which way local x of the house it goes.
func _side() -> float:
	var x := Vector2(_stands.basis.x.x, _stands.basis.x.z)
	return signf(x.dot(_start) * _way)


func _find_way() -> void:
	var plan := districts.city.plan
	var front := _stands * Vector3(0.0, 0.0, -_half.z)
	var spot := plan.on_road(Vector2(front.x, front.z))
	_road = spot.road
	_along = spot.along
	_way = 1.0 if plan.length_of(_road) - _along > _along else -1.0   # the longer way there is
	var there := plan.on_way(_road, _along)
	_start = there.y
	_out = Vector2(_stands.origin.x, _stands.origin.z).distance_to(there.origin)


func _add(at: Vector3, color: Color, brings := &"") -> void:
	var one := Neighbour.new(S.tall, color, _in_step)
	one.raise_arms()
	if brings != &"":
		var thing: Node3D = (load(FURNITURE % brings) as PackedScene).instantiate()
		thing.scale = Vector3.ONE * S.tall
		one.hold(thing)
	_crew.add_child(one)
	_people.append(one)
	_places.append(at)


## Where it would stand on the ground now.
func _ground() -> Transform3D:
	var plan := districts.city.plan
	var there := plan.on_way(_road, _along)
	var from := Vector2(_stands.origin.x, _stands.origin.z)
	if gone <= _out:
		var at := from.move_toward(there.origin, gone)
		return Transform3D(_stands.basis, Vector3(at.x, 0.0, at.y))
	there = plan.on_way(_road, _along + (gone - _out) * _way)
	return Transform3D(_stands.basis.rotated(Vector3.UP, -_start.angle_to(there.y)), Vector3(there.origin.x, 0.0, there.origin.y))


func _show() -> void:
	var ground := _ground()
	_crew.global_transform = ground
	var rock := 0.0 if _in_step else sin(_clock * TAU / S.rocks_every) * deg_to_rad(S.rocks) * up * minf(gone, 1.0)
	var lean := rock + deg_to_rad(S.leans) * crooked
	var turned := Basis(Vector3.UP, deg_to_rad(S.crooked) * crooked) * Basis(Vector3.BACK, lean)
	districts.move_house(_index, ground * Transform3D(turned, Vector3.UP * (S.tall * 0.98 * up)) \
			* Transform3D(Basis(), Vector3.UP * _half.y))
	var walks := gone > 0.0 and up > 0.0
	for k in _people.size():
		var beat := _clock * S.steps * TAU * (1.0 if _in_step else 0.8 + 0.13 * (k % 4)) + (0.0 if _in_step else k * 1.7)
		var hop := absf(sin(beat / 2.0)) * S.hop if walks and up >= 1.0 else 0.0
		_people[k].position = _places[k] + Vector3.UP * hop
		_people[k].rotation.z = deg_to_rad(18.0) if leaning and k < 2 else 0.0
