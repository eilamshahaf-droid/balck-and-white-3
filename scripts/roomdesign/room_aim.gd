class_name RoomAim
extends RefCounted
## What a ray from the eye meets in a room of the room designer: a floor, or a piece of
## furniture. Pure sums on the design, in room metres (x from the room's left edge, z = 0 the
## middle of its depth).


## Where the ray meets the plane at height `y`, as (x, z); null when it doesn't.
static func on_plane(from: Vector3, dir: Vector3, y: float) -> Variant:
	if absf(dir.y) < 0.0001:
		return null
	var t := (y - from.y) / dir.y
	if t < 0.0:
		return null
	var p := from + dir * t
	return Vector2(p.x, p.z)


## The lit floor the ray meets first: (x, z, row), or x < 0 for none.
static func floor_hit(from: Vector3, dir: Vector3, kind: RoomKind,
		settings: RoomDesignerSettings) -> Vector3:
	var best := Vector3(-1, 0, 0)
	var best_t := INF
	var half := settings.depth / 2.0
	for c in kind.cells:
		var y := c.y * settings.floor_height
		if absf(dir.y) < 0.0001:
			continue
		var t := (y - from.y) / dir.y
		var p := from + dir * t
		if t > 0.0 and t < best_t and p.x >= c.x * settings.bay_width \
				and p.x < (c.x + 1) * settings.bay_width and absf(p.z) <= half:
			best_t = t
			best = Vector3(p.x, p.z, c.y)
	return best


static func item_hit(from: Vector3, dir: Vector3, design: RoomDesign,
		catalog: FurnitureCatalog) -> RoomDesign.Item:
	var best: RoomDesign.Item = null
	var best_d := INF
	for o in design.items:
		var box := box_of(o, catalog)
		var p: Variant = box.intersects_ray(from, dir)
		if p != null and from.distance_to(p) < best_d:
			best_d = from.distance_to(p)
			best = o
	return best


## The box `o` fills.
static func box_of(o: RoomDesign.Item, catalog: FurnitureCatalog) -> AABB:
	var s := catalog.size_of(o)
	var base := Vector3(o.x, o.row * catalog.settings.floor_height + o.y, o.z)
	return AABB(base - Vector3(s.x / 2.0, 0, s.z / 2.0), s)
