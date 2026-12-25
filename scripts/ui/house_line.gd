class_name HouseLine
extends RefCounted
## The line round a house on the screen, piece by piece: where another house stands before it, it is thin and
## dashed, so that one always sees whose line it is.

const S: UiSettings = preload("res://data/ui.tres")
const LAYER_WORLD := 1
## How much of the way to the house is looked along: at its own walls and the ground under it the look ends.
const NEARLY := 0.985

## The closed line, in pieces no longer than `S.line_piece`; empty when part of the house is behind the camera.
var points := PackedVector2Array()
## For each piece, from `points[k]` to `points[k + 1]`: 1 when something stands before it.
var _behind := PackedByteArray()


## The line round `building`, seen by `camera`; the houses in `through` hide nothing (they are glass now).
static func of(camera: Camera3D, building: Node3D, through: Array[RID] = []) -> HouseLine:
	var half := BuildingBox.size_of(building) / 2.0
	var corners: Array[Vector3] = []
	for x: float in [-half.x, half.x]:
		for y: float in [-half.y, half.y]:
			for z: float in [-half.z, half.z]:
				corners.append(building.global_transform * Vector3(x, y, z))
	return _round(camera, corners, building, through)


## The same round its roof alone.
static func of_roof(camera: Camera3D, building: Node3D, through: Array[RID] = []) -> HouseLine:
	var half := BuildingBox.size_of(building) / 2.0
	var corners: Array[Vector3] = []
	for x: float in [-half.x, half.x]:
		for z: float in [-half.z, half.z]:
			corners.append(building.global_transform * Vector3(x, half.y, z))
	return _round(camera, corners, building, through)


static func _round(camera: Camera3D, corners: Array[Vector3], building: Node3D, through: Array[RID]) -> HouseLine:
	var out := HouseLine.new()
	var where: Dictionary[Vector2, Vector3] = {}   # on the screen -> in the city
	for corner in corners:
		if camera.is_position_behind(corner):
			return out
		where[camera.unproject_position(corner)] = corner
	var hull := Geometry2D.convex_hull(PackedVector2Array(where.keys()))
	hull.remove_at(hull.size() - 1)
	if Geometry2D.is_polygon_clockwise(hull):   # which the screen, with y down, shows the other way round
		hull.reverse()
	var first := 0
	for k in hull.size():
		if hull[k].x + hull[k].y < hull[first].x + hull[first].y:
			first = k
	var ring := PackedVector2Array()
	for k in hull.size():
		ring.append(hull[(first + k) % hull.size()])
	var eye := camera.global_position
	var space := camera.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = LAYER_WORLD
	query.from = eye
	query.exclude = through + ([(building as CollisionObject3D).get_rid()] if building is CollisionObject3D else [])
	for k in ring.size():
		var from := ring[k]
		var to := ring[(k + 1) % ring.size()]
		var a := _corner_off(ring, k)
		var b := _corner_off(ring, (k + 1) % ring.size())
		var pieces := maxi(1, ceili(from.distance_to(to) / S.line_piece))
		for n in pieces:
			out.points.append(a.lerp(b, float(n) / pieces))
			query.to = eye.lerp(_between(eye, where[from], where[to], (n + 0.5) / pieces), NEARLY)
			var hit := space.intersect_ray(query)
			out._behind.append(int(not hit.is_empty() and BuildingBox.building_of(hit.collider) not in [null, building]))
	if not out.points.is_empty():
		out.points.append(out.points[0])
	return out


## Corner `k` of `ring`, a little off the walls.
static func _corner_off(ring: PackedVector2Array, k: int) -> Vector2:
	var before := (ring[k] - ring[(k + ring.size() - 1) % ring.size()]).normalized()
	var after := (ring[(k + 1) % ring.size()] - ring[k]).normalized()
	var out := Vector2(before.y, -before.x) + Vector2(after.y, -after.x)   # both away from the middle
	return ring[k] + out / maxf(out.length_squared() / 2.0, 0.5) * S.mark_margin


## What is seen `share` of the way from `a` to `b` on the screen: nearer things take more of it.
static func _between(eye: Vector3, a: Vector3, b: Vector3, share: float) -> Vector3:
	var near := share / maxf(eye.distance_to(b), 0.01)
	return a.lerp(b, near / (near + (1.0 - share) / maxf(eye.distance_to(a), 0.01)))


func is_empty() -> bool:
	return points.is_empty()


## How much of it is behind other houses, 0 to 1.
func hidden_share() -> float:
	return float(_behind.count(1)) / maxi(_behind.size(), 1)


## What of the screen the part of it takes that can be seen; all of it when none can.
func seen_bounds() -> Rect2:
	var box := Rect2()
	for k in _behind.size():
		if _behind[k] == 0:
			for at: Vector2 in [points[k], points[k + 1]]:
				box = Rect2(at, Vector2.ZERO) if box == Rect2() else box.expand(at)
	if box == Rect2() and not points.is_empty():
		box = Rect2(points[0], Vector2.ZERO)
		for at in points:
			box = box.expand(at)
	return box


## The yellow line round the house the hand is on, or could go to, under all paper of `paper`'s desk.
func draw_marked(paper: Control) -> void:
	UnderPaper.add(paper, func(low: CanvasItem) -> void:
		draw(low, S.ink, S.mark_width + 4.0, S.line_thin + 2.0)
		draw(low, S.yellow, S.mark_width, S.line_thin))


## Draw the first `share` of it, from its top left corner on, `wide`; what is hidden `thin` and dashed.
func draw(on: CanvasItem, color: Color, wide: float, thin: float, share := 1.0) -> void:
	var whole := 0.0
	for k in _behind.size():
		whole += points[k].distance_to(points[k + 1])
	var left := whole * clampf(share, 0.0, 1.0)
	var run := PackedVector2Array()
	for k in _behind.size():
		if left <= 0.0:
			break
		var from := points[k]
		var far := from.distance_to(points[k + 1])
		var to := points[k + 1] if far <= left else from.lerp(points[k + 1], left / far)
		left -= far
		if _behind[k] == 1:
			_draw_run(on, run, color, wide)
			run = PackedVector2Array()
			on.draw_line(from.lerp(to, 0.25), from.lerp(to, 0.75), color, thin, true)
			continue
		if run.is_empty():
			run.append(from)
		run.append(to)
	_draw_run(on, run, color, wide)


static func _draw_run(on: CanvasItem, run: PackedVector2Array, color: Color, wide: float) -> void:
	if run.size() > 1:
		on.draw_polyline(run, color, wide, true)
