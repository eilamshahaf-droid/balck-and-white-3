class_name Carried
extends RefCounted
## What comes along from one district to the next: one house as it stood, with its rooms and its people, or
## none; the plans of all the others, the kinds of room that were open, and how it ended there. The new city
## is built with that house in it, so it is chosen before the city is made, as StageProfile is, and the
## head of a save keeps it. `now()` is null in a city that nothing came along to.

enum How { FREEDOM, CONTROL }

## So much older than it is does a room get on the way: nobody takes one back for its whole price.
const AGED := 1000.0

static var _now: Carried
static var _asked := false   # the command line had its say

var how := How.FREEDOM
## Empty when they travel light. "box" is along the street, one floor up, and back from it; "look" the seed its walls
## were made with; "tenant" the building of `from` whose HouseTenant lives in it, or -1.
var house := {}
## The district it all came from.
var from := StageProfile.FIRST
## Ids of the kinds of room that were open there.
var rooms: Array[StringName] = []
## The rooms of the houses planned there: "columns", "stairs", "rooms", and "office" for an office building.
var plans: Array[Dictionary] = []
## The rooms of the headquarters there, as BuildingLayout keeps them; empty for who starts here.
var home := {}
## There was a Fixer, whoever sent him.
var had_fixer := false


static func now() -> Carried:
	if not _asked:
		_asked = true
		for arg in OS.get_cmdline_user_args():   # for checks and pictures: `-- --stage=workers --along=control`
			if arg.begins_with("--along=") and StageProfile.now().stray:
				_now = StageProfile.now().stray.carried()
				_now.how = How.CONTROL if arg.ends_with("control") else How.FREEDOM
				_now.house = {} if arg.contains("light") else _now.house
	return _now


## The next city opened has `what` with it; null: nothing.
static func choose(what: Carried) -> void:
	_asked = true
	_now = what


## Put the house on the free lot of the player's own block in `plan`.
func add_to(plan: CityPlan) -> void:
	var stage := StageProfile.now()
	if house.is_empty() or stage.lot_size == Vector2.ZERO:
		return
	var box: Vector3 = house.box
	var building := CityPlan.Building.new()
	building.centre = stage.lot_middle
	building.size = Vector2(box.x, box.z).min(stage.lot_size)
	building.angle = deg_to_rad(stage.lot_angle_degrees)
	building.columns = house.layout.columns
	building.stairs = house.layout.stairs
	building.floors = building.stairs.size()
	building.storey = box.y
	building.kind = house.kind
	building.facade = house.facade
	building.look = house.look
	building.address = house.address
	building.district = plan.start_district
	building.unit = plan.units.find_custom(func(u: CityPlan.Unit) -> bool: return u.start)
	building.carried = true
	plan.buildings.append(building)
	plan.clear_trees(building, stage.lot_clear)


## Nobody chose it: it followed a player who began here.
func is_stray() -> bool:
	return house.has("stray")


## Who lived in that house before you, or null.
func tenant() -> HouseTenant:
	if house.has("stray"):
		return StageProfile.now().stray.tenant
	return StageProfile.of(from).tenants.get(house.get("tenant", -1))


func to_save() -> Dictionary:
	return {"how": how, "house": house, "from": from, "rooms": rooms, "plans": plans, "home": home, "had_fixer": had_fixer}


## What a save says of it; null for none.
static func from_save(saved: Dictionary) -> Carried:
	if saved.is_empty():
		return null
	var out := Carried.new()
	out.how = saved.how
	out.house = saved.house
	out.from = saved.from
	out.rooms.assign(saved.rooms)
	out.plans.assign(saved.plans)
	out.home = saved.get("home", {})
	out.had_fixer = saved.had_fixer
	return out
