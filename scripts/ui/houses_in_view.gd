class_name HousesInView
extends RefCounted
## Finds from where a number of houses are in one picture, inside a part of the screen, with as little as can be in
## front of them (HouseChoice).

const LAYER_WORLD := 1
const STEPS := 6          # halvings of the distance,
const MOVES := 8          # and at each so many moves of the picture, only a part of the way:
const CARE := 0.55        # what is near the camera moves more than what it looks at
const LEAST := 40.0       # metres
const LOVED := 3.0        # one that must be seen counts as so many
## Marks on a house that should be seen: shares of its half size.
const MARKS: Array[Vector3] = [Vector3(-0.8, 1.02, -0.8), Vector3(0.8, 1.02, -0.8), Vector3(-0.8, 1.02, 0.8), Vector3(0.8, 1.02, 0.8),
		Vector3(0.0, 0.5, -1.04)]

var pivot := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var distance := 0.0

var _houses: Array[Node3D] = []
var _loved: Array[Node3D] = []
var _under_loved := 0.0
var _region := Rect2()
var _screen := Vector2.ZERO
var _tall := 1.0          # half the picture, a metre before the camera
var _most := 0.0


## Look at `houses` so that all lie in `region` of the camera's screen, and those `loved` with so many pixels free under them.
## From one of so many `turns` round them, the one now first, looking down so steeply (`pitches`), at most `most` metres away.
static func of(camera: Camera3D, houses: Array[Node3D], loved: Array[Node3D], under_loved: float, region: Rect2, from: float, turns: int,
		pitches: PackedFloat32Array, most: float) -> HousesInView:
	var out := HousesInView.new()
	out._houses = houses
	out._loved = loved
	out._under_loved = under_loved
	out._region = region
	out._screen = camera.get_viewport().get_visible_rect().size
	out._tall = tan(deg_to_rad(camera.fov / 2.0))
	out._most = most
	var space := camera.get_world_3d().direct_space_state
	var best := -INF
	var view := []
	for steep in pitches:
		for turn in turns:
			out.yaw = from + TAU * ceilf(turn / 2.0) * (1.0 if turn % 2 else -1.0) / turns
			out.pitch = deg_to_rad(steep)
			out._fit()
			var good := out._seen(space) - out.distance / most
			if good > best:
				best = good
				view = [out.pivot, out.yaw, out.pitch, out.distance]
	out.pivot = view[0]
	out.yaw = view[1]
	out.pitch = view[2]
	out.distance = view[3]
	return out


func _back() -> Vector3:
	return Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))


## Go as near as the houses still fit into the region.
func _fit() -> void:
	pivot = Vector3.ZERO
	for house in _houses:
		pivot += Vector3(house.global_position.x, 0.0, house.global_position.z) / _houses.size()
	var near := LEAST
	var far := _most
	for step in STEPS:
		distance = (near + far) / 2.0
		if _is_in(_centre(_houses)):
			far = distance
		else:
			near = distance
	distance = far
	if far == _most:   # not all of them, then
		_centre(_loved)
	else:
		_centre(_houses)


func _is_in(box: Rect2) -> bool:
	return box.size.x <= _region.size.x + 1.0 and box.size.y <= _region.size.y + 1.0


## Bring `houses` to the middle of the region; what they take of the screen then.
func _centre(houses: Array[Node3D]) -> Rect2:
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var ahead := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var box := _bounds(houses)
	for step in MOVES:
		_shift((_region.get_center() - box.get_center()) * CARE, right, ahead)
		box = _bounds(houses)
	return box


## Move the picture by so many pixels.
func _shift(by: Vector2, right: Vector3, ahead: Vector3) -> void:
	var metres := distance * _tall * 2.0 / _screen.y
	pivot += (-right * by.x + ahead * by.y / sin(pitch)) * metres


func _bounds(houses: Array[Node3D]) -> Rect2:
	var look := Basis.looking_at(-_back())
	var eye := pivot + _back() * distance
	var box := Rect2()
	for house in houses:
		var half := BuildingBox.size_of(house) / 2.0
		var own := Rect2()
		for x: float in [-half.x, half.x]:
			for y: float in [-half.y, half.y]:
				for z: float in [-half.z, half.z]:
					var there := (house.global_transform * Vector3(x, y, z) - eye) * look
					var at := _screen / 2.0 + Vector2(there.x, -there.y) / maxf(-there.z, 1.0) / _tall * _screen.y / 2.0
					own = Rect2(at, Vector2.ZERO) if own == Rect2() else own.expand(at)
		if _loved.has(house):
			own = own.grow_side(SIDE_BOTTOM, _under_loved)
		box = own if box == Rect2() else box.merge(own)
	return box


## How many of the houses can be seen from there.
func _seen(space: PhysicsDirectSpaceState3D) -> float:
	var eye := pivot + _back() * distance
	var seen := 0.0
	for house in _houses:
		var half := BuildingBox.size_of(house) / 2.0
		for mark in MARKS:
			var ray := PhysicsRayQueryParameters3D.create(eye, house.global_transform * (mark * half), LAYER_WORLD)
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or BuildingBox.building_of(hit.collider) == house:
				seen += (LOVED if _loved.has(house) else 1.0) / MARKS.size()
	return seen
