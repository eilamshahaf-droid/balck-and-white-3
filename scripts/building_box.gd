class_name BuildingBox
## A building's box, read from its collision shape, so props, markers and effects fit it
## even after a decree adds floors.

const PAVEMENT := 1.5   # metres out from the wall


## Width, height and depth of `building`.
static func size_of(building: Node3D) -> Vector3:
	for child in building.get_children():
		if child is CollisionShape3D and child.shape is BoxShape3D:
			return child.shape.size
	return Vector3.ONE * 10.0


## The pavement in front of `building`, `along` metres from the middle of its street side (local
## -z, see PlanBuilder).
static func door_of(building: Node3D, along := 0.0) -> Vector3:
	var half := size_of(building) / 2.0
	var spot := building.global_transform * Vector3(along, -half.y, -half.z - PAVEMENT)
	spot.y = 0.0
	return spot


## `node` as a building, or null when it is not one.
static func building_of(node: Object) -> Node3D:
	var n := node as Node3D
	return n if n and n.is_in_group("buildings") else null
