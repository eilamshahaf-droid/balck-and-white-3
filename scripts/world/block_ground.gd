class_name BlockGround
extends RefCounted
## The pavement round the houses of a block that stand together with its office: a way all round them, its corners,
## and where there is room for something.

const BRIDGE := 5.0       # houses less than twice this apart stand together
const TOO_SHORT := 0.9    # a jog in the walls that the way cuts off
const TURN := 0.8         # radians: from here on it is a corner
const NEAR := 3.0         # a door so near the way looks out on it

## The way, closed, with the houses on its right hand and the street on its left.
var points := PackedVector2Array()
var length := 0.0
var office: Node3D
## The house it begins at: the office, or, where others stand before that, the nearest one with its door on the way;
## and where on the way that door is.
var house: Node3D
var door := 0.0

var _districts: Districts
var _starts := PackedFloat32Array()   # how far along each point lies


## `out` metres from the walls.
func _init(districts: Districts, block: int, out: float) -> void:
	_districts = districts
	office = districts.buildings[districts.office_of(block)]
	points = _round_them(districts.block_members(block), out)
	var on := (points[1] - points[0]).normalized()
	if Geometry2D.is_point_in_polygon((points[0] + points[1]) / 2.0 + Vector2(on.y, -on.x) * 0.05, points):
		points.reverse()
	for k in points.size():
		_starts.append(length)
		length += points[k].distance_to(points[(k + 1) % points.size()])
	var near: Array[Node3D] = []
	for index in districts.block_members(block):
		near.append(districts.buildings[index])
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(office.global_position) < b.global_position.distance_squared_to(office.global_position))
	house = office
	door = _nearest(office)
	for other in near:
		var along := _nearest(other)
		if place(along).origin.distance_to(BuildingBox.door_of(other)) < NEAR:
			house = other
			door = along
			break


## The place `along` metres from the way's beginning, round and round: the street at -z, the way on at x.
func place(along: float) -> Transform3D:
	along = fposmod(along, length)
	var k := points.size() - 1
	while k > 0 and _starts[k] > along:
		k -= 1
	var on := (points[(k + 1) % points.size()] - points[k]).normalized()
	var at := points[k] + on * (along - _starts[k])
	return Transform3D(Basis(Vector3(on.x, 0.0, on.y), Vector3.UP, Vector3(-on.y, 0.0, on.x)), Vector3(at.x, 0.0, at.y))


## Where on the way the door of `building` is nearest.
func _nearest(building: Node3D) -> float:
	var before := BuildingBox.door_of(building)
	var best := 0.0
	var least := INF
	for step in floori(length * 2.0):
		var gap := place(step / 2.0).origin.distance_squared_to(before)
		if gap < least:
			least = gap
			best = step / 2.0
	return best


## Where the way turns between two of its places, in the order from `from` on: every such point.
func bends(from: float, to: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for lap in 2:
		for start in _starts:
			var there := start + lap * length
			if there > from + TOO_SHORT and there < to - TOO_SHORT:
				out.append(there)
	return out


## The outer corners with room for something `wide`, the nearest to where it begins first, each at least `apart` from the others.
func corners(wide: float, apart: float) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for k in points.size():
		var into := points[k] - points[k - 1]
		var out := points[(k + 1) % points.size()] - points[k]
		if into.angle_to(out) < TURN or minf(into.length(), out.length()) < wide:
			continue
		var at := points[k] + (into.normalized() - out.normalized()).normalized() * wide * 0.15
		if has_room(at, wide / 2.0, wide):
			found.append(Vector3(at.x, 0.0, at.y))
	var home := BuildingBox.door_of(house)
	found.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(home) < b.distance_squared_to(home))
	var kept: Array[Vector3] = []
	for at in found:
		if kept.all(func(other: Vector3) -> bool: return other.distance_to(at) >= apart):
			kept.append(at)
	if kept.is_empty():   # no corner is free: beside the house then
		kept.append(place(door + BuildingBox.size_of(house).x / 2.0).origin)
	return kept


## Does `at` lie on a special plot, or within `radius` of one.
func is_on_lawn(at: Vector2, radius: float) -> bool:
	for unit in _districts.city.plan.units:
		var there := (at - unit.plot).rotated(-unit.plot_angle).abs() - unit.plot_size / 2.0
		if unit.plot_size != Vector2.ZERO and maxf(there.x, there.y) < radius:
			return true
	return false


## Is there nothing within `radius` of `at`: no lawn, no wall, no tree, and no door within `from_doors`.
func has_room(at: Vector2, radius: float, from_doors: float) -> bool:
	if is_on_lawn(at, radius):
		return false
	for building in _districts.buildings:
		if not building.visible:   # somebody may leave it there later (GiftHouse)
			continue
		var size := BuildingBox.size_of(building)
		var there := (building.global_transform.affine_inverse() * Vector3(at.x, building.global_position.y, at.y)).abs()
		if Vector2(maxf(there.x - size.x / 2.0, 0.0), maxf(there.z - size.z / 2.0, 0.0)).length() < radius:
			return false
		if _flat(BuildingBox.door_of(building)).distance_to(at) < from_doors:
			return false
	for tree in _districts.city.plan.trees:
		if Vector2(tree.x, tree.y).distance_to(at) < radius + 0.4:
			return false
	return true


## Where something `wide` and very tall stands near the office: off the walls and the doors, not where everybody
## walks, and with neither a door nor the office's board behind it for somebody who looks at it from the street.
func tall_place(wide: float) -> Vector3:
	var front := -house.global_basis.z
	var side := office.global_basis.x
	var size := BuildingBox.size_of(office)
	var door_at := BuildingBox.door_of(office)
	var best := corners(wide / 2.0, 1.0)[0]
	var most := -INF
	for step in floori(length / 1.5):
		var there := place(step * 1.5)
		for off: float in [0.6, 1.8, 3.0, 4.2]:
			var at := there.origin - there.basis.z * off
			if not has_room(_flat(at), wide / 2.0 + 0.3, wide):
				continue
			var to := at - door_at
			var good := -at.distance_to(BuildingBox.door_of(house)) / 12.0
			if to.dot(front) > -size.z and absf(to.dot(side)) < size.x / 2.0 + wide / 2.0:
				good -= 3.0
			good -= 2.0 if _hides_a_door(at, front, wide) else 0.0
			var crossing := _districts.city.node_position(_districts.city.nearest_node(at))
			good -= 1.5 * float(Vector2(crossing.x - at.x, crossing.z - at.z).length() < wide)
			if good > most:
				most = good
				best = at
	return best


func _hides_a_door(at: Vector3, front: Vector3, wide: float) -> bool:
	for building in _districts.buildings:
		var to := at - BuildingBox.door_of(building)
		if to.length() < 24.0 and to.dot(front) > 0.0 and (to - front * to.dot(front)).length() < wide / 2.0 + 0.7:
			return true
	return false


# --- The way ---

## The outline of the office and of whatever house of `members` stands near enough, one after another.
func _round_them(members: PackedInt32Array, out: float) -> PackedVector2Array:
	var whole := _walls(office, BRIDGE)
	var left: Array[Node3D] = []
	for index in members:
		if _districts.buildings[index] != office:
			left.append(_districts.buildings[index])
	var grew := true
	while grew:
		grew = false
		for building: Node3D in left.duplicate():
			var walls := _walls(building, BRIDGE)
			if Geometry2D.intersect_polygons(whole, walls).is_empty():
				continue
			whole = _largest(Geometry2D.merge_polygons(whole, walls))
			left.erase(building)
			grew = true
	return _smooth(_largest(Geometry2D.offset_polygon(whole, out - BRIDGE, Geometry2D.JOIN_MITER)))


static func _walls(building: Node3D, out: float) -> PackedVector2Array:
	var half := BuildingBox.size_of(building) / 2.0 + Vector3(out, 0.0, out)
	var walls := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		walls.append(_flat(building.global_transform * Vector3(corner.x * half.x, 0.0, corner.y * half.z)))
	return walls


static func _largest(polygons: Array[PackedVector2Array]) -> PackedVector2Array:
	var best := PackedVector2Array()
	var most := 0.0
	for polygon in polygons:
		var area := 0.0
		for k in polygon.size():
			area += polygon[k - 1].cross(polygon[k])
		if absf(area) > most:
			most = absf(area)
			best = polygon
	return best


static func _smooth(polygon: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in polygon:
		if out.is_empty() or out[-1].distance_to(point) > TOO_SHORT:
			out.append(point)
	if out.size() > 3 and out[0].distance_to(out[-1]) <= TOO_SHORT:
		out.remove_at(out.size() - 1)
	return out


static func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)
