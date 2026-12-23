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

@export_group("Opening a closed room")
## There must be enough for its upkeep for this many seconds.
@export var reopen_seconds := 20.0


func kind(id: StringName) -> RoomKind:
	for k in kinds:
		if k.id == id:
			return k
	return null
