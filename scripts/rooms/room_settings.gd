class_name RoomSettings
extends Resource
## Every number of the rooms inside buildings: the kinds of room and what taking one out
## gives back. Load with load(): its array is typed. The grid of every building is in the
## stage map (CityPlan).

@export var kinds: Array[RoomKind] = []

@export_group("The grid, as it is drawn")
@export var bay_width := 4.0
@export var floor_height := 3.2

@export_group("Taking a room out")
## All of the price within this many seconds of placing it, this share of the money later.
@export var regret_seconds := 30.0
@export_range(0.0, 1.0) var refund_share := 0.5

## The swap or the taking out just done can be undone for so long.
@export var undo_seconds := 30.0

@export_group("In pencil")
## Rooms that can wait for their money at once, and the seconds between two that are built.
@export var pencil_most := 12
@export var pencil_gap := 1.0
## From so many settled blocks on an empty house can have another's plan (HousePlan), and its
## builders always leave you so much money and paperwork.
@export var plans_from := 2
@export var builders_leave := Vector2(100, 30)
@export var pencil_full := "%d rooms are waiting already"

@export_group("Tenants")
## Who has a room in a building from the moment it signs over or asks you in, and stays: by the
## building's index in the stage map.
@export var tenants: Dictionary[int, HouseTenant] = {}

@export_group("Opening a closed room")
## There must be enough for its upkeep for this many seconds.
@export var reopen_seconds := 20.0


## The least points a home adds to the pull.
func home_points() -> float:
	var least := INF
	for k in kinds:
		if k.sort == RoomKind.Sort.HOME:
			least = minf(least, k.points)
	return least


func kind(id: StringName) -> RoomKind:
	for k in kinds:
		if k.id == id:
			return k
	return null
