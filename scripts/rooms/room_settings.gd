class_name RoomSettings
extends Resource
## Every number of the rooms inside buildings: the kinds of room and what taking one out
## gives back. Load with load(): its array is typed. The grid of every building is in the
## stage map (CityPlan).

@export var kinds: Array[RoomKind] = []
## Rooms that nobody can put anywhere: they came with their house (GiftHouse).
@export var fixed: Array[RoomKind] = []

@export_group("The grid, as it is drawn")
@export var bay_width := 4.0
@export var floor_height := 3.2

## The cellar of the headquarters: its rows, and what is said about a room that doesn't go there.
@export var cellar_rows := 2
@export var cellar_refusal := "Nobody lives down here. Officially."
## The rooms on its wall in chalk: id -> the corner of each, and in which of its places the words
## stand (from its corner, and in z over how many).
@export var cellar_chalk: Dictionary[StringName, Vector2i] = {&"secret": Vector2i(0, -2), &"rep_center": Vector2i(3, -2)}
@export var cellar_words: Dictionary[StringName, Vector3i] = {&"secret": Vector3i(2, 1, 1), &"rep_center": Vector3i(0, 0, 2)}
## The place under its bulb, and for each thing standing about (DollhouseSettings.cellar_things)
## where in the row (x, in places), which row (y) and how far down it (z, 1 on the floor).
@export var cellar_bulb := Vector2i(1, -1)
@export var cellar_spots: Array[Vector3] = [Vector3(0.45, -1, 0.35), Vector3(0.45, -2, 0.97), Vector3(2.4, -2, 0.97),
		Vector3(4.5, -1, 0.0)]

## Why a room can't go where City Hall's seal is.
@export var sealed_refusal := "sealed. Reason: see seal"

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
@export var pencil_look := 0.2
## A room taken in the hand, or put down from it, holds the line up for so many seconds.
@export var pencil_holds := 10.0
## What is remembered from the last headquarters waits so many seconds before the first of it is built, or fewer
## once the house was opened: time to rub it out.
@export var remembered_holds := 60.0
@export var remembered_look := 12.0
@export var pencil_money := "$%d of %d"
@export var pencil_paper := "%d of %d{paper}"
## From so many settled blocks on, or once so many houses here were furnished by hand, an empty house can have
## another's plan (HousePlan).
@export var plans_from := 1
@export var plans_after := 2
## And still in a house with so many rooms of the player's in it.
@export var plan_begun := 2
## A house of yours lies in an empty one as a plan (HousePlan) only with this share of its places in use.
@export_range(0.0, 1.0) var plan_least := 0.5
## A drawing of this room isn't built by itself any more with so few blocks to go: its ticket asks.
@export var pencil_late := &"secret"
@export var pencil_late_blocks := 1
@export var pencil_still := "still?\n%d block to go"
@export var pencil_full := "%d rooms are waiting already"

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
	for k in fixed:
		if k.id == id:
			return k
	return null
