class_name StrayHouse
extends Resource
## The house that follows whoever starts in a later district (Carried): nobody knows whose it is. A
## medium one, planned, with the gift of Freedom.

@export var title := ""
## Its box: along the street, one floor up, and back from it; the seed of its walls.
@export var box := Vector3(14.4, 3.8, 8.4)
@export var look := 0
@export var kind := &"residential"
@export var columns := 5
@export var stairs := PackedInt32Array([2, 2, 2, 2])
## Who lived in it before.
@export var tenant: HouseTenant
## The other rooms: ids of their kinds, and where each stands.
@export var rooms: Dictionary[Vector2i, StringName] = {}


## It and all that comes with it.
func carried() -> Carried:
	var out := Carried.new()
	out.had_fixer = true   # whoever starts here knows how that goes
	var there: Array[Dictionary] = [_room(tenant.kind, tenant.at, true)]
	for at in rooms:
		there.append(_room(rooms[at], at, false))
	var layout := {"columns": columns, "stairs": stairs, "rooms": there}
	out.house = {"box": box, "kind": kind, "facade": &"", "look": look, "address": title, "layout": layout, "stray": true}
	var plan := layout.duplicate(true)
	plan.office = false
	out.plans = [plan]
	return out


func _room(id: StringName, at: Vector2i, is_tenant: bool) -> Dictionary:
	return {"kind": id, "origin": at, "open": true, "closed_for": &"", "paid": 0.0, "paid_paperwork": 0.0, "age": Carried.AGED,
			"moved_in": 1.0, "course_left": 0.0, "tenant": is_tenant, "greeted": true, "came": true}
