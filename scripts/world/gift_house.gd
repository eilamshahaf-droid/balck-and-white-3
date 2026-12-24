class_name GiftHouse
extends Resource
## A house that isn't in the district's map: it stands in an open yard on your own block one
## morning, for nobody else wants it (Shrine). City Hall never finds its address: it belongs to no
## block, nobody signs it over, no inspector is sent there and no floor can be added to it.
## StageProfile.gift_house says which district has one.

@export var title := ""
@export_group("Where it stands")
## Metres on the ground plane, and where its front looks: the angle of its street side, as in the map.
@export var middle := Vector2.ZERO
@export var angle_degrees := 0.0
## Its box: along the street, up, and back from it.
@export var box := Vector3(14.0, 15.0, 8.0)
## The yard is that much larger all round: no tree stands there.
@export var yard := 3.0

@export_group("Inside")
@export var columns := 5
@export var stairs := PackedInt32Array([4, 4, 4, 4])
## The rooms that were in it when it came, and stay; the first is what the house is for.
@export var tenants: Array[HouseTenant] = []
## What sorts of room go in there.
@export var sorts: Array[RoomKind.Sort] = [RoomKind.Sort.HOME, RoomKind.Sort.UTILITY]


## The house as one more building of `plan`, in the block the player starts in.
func add_to(plan: CityPlan) -> void:
	var building := CityPlan.Building.new()
	building.centre = middle
	building.size = Vector2(box.x, box.z)
	building.angle = deg_to_rad(angle_degrees)
	building.floors = stairs.size()
	building.storey = box.y / stairs.size()
	building.district = plan.district_at(middle)
	building.unit = plan.units.find_custom(func(u: CityPlan.Unit) -> bool: return u.start)
	building.columns = columns
	building.stairs = stairs
	building.gift = true
	plan.buildings.append(building)
	var half := building.size / 2.0 + Vector2.ONE * yard
	var kept := PackedVector3Array()
	for tree in plan.trees:
		var there := (Vector2(tree.x, tree.y) - middle).rotated(-building.angle).abs()
		if there.x > half.x or there.y > half.y:
			kept.append(tree)
	plan.trees = kept
