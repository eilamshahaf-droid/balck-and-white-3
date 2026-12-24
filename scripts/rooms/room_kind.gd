class_name RoomKind
extends Resource
## One kind of room the player can fit into a building: its shape on the building's
## grid of bays and floors, where it may go, what it costs, and what it gives. Rooms are
## never turned (Eilam, 2026-11-16). All rates are per second.

## What it is for. Rooms close in the order Economy gives (training, offices, utilities).
enum Sort { HOME, UTILITY, SHOP, OFFICE, TRAINING }
## Which buildings it may stand in.
enum Where { ANY, ORDINARY, OFFICE }
## Must it touch the ground, or keep off it.
enum Ground { ANY, ON, OFF }

@export var id := &""
@export var title := ""
## In the middle of a sentence, where that is shorter than the title.
@export var called := ""
## What it is for, in a sentence, under the hand (its card shows RoomSigns).
@export var note := ""
@export var color := Color.WHITE
@export var sort := Sort.HOME
## The cells it covers, from its bottom-left corner (x across, y up).
@export var cells: Array[Vector2i] = [Vector2i.ZERO]
@export var money := 0.0
@export var paperwork := 0.0

@export_group("What it gives")
## People it houses once it is full, and the points it adds to the pull.
@export var residents := 0
@export var points := 0.0
## What level the people are who live here (2: they can do the better jobs).
@export var level := 1
## People it needs to work at full rate, of any level and of level 2, and what it then
## brings in.
@export var workers := 0
@export var skilled_workers := 0
@export var makes_money := 0.0
@export var makes_paperwork := 0.0
## What somebody who works here does, before the number of the house.
@export var job := ""
## Units it trains and keeps for as long as it is open.
@export var reps := 0
@export var fixers := 0

@export_group("What it costs to run")
@export var upkeep := 0.0
@export var upkeep_paperwork := 0.0

@export_group("Where it fits")
@export var where := Where.ANY
## Its card is on offer in the other buildings too, pale, and says where it goes.
@export var tell_elsewhere := false
@export var ground := Ground.ANY
## Only one in a building.
@export var one_each := false
## Goes into the cellar of the headquarters too.
@export var cellar := false
## Rooms of these kinds must be open in the same building, or this one gives half.
@export var needs: Array[StringName] = []
## Blocks that must be settled before it can be had.
@export var after_blocks := 0
## The kind that must have been built once before this one can be had (its id).
@export var after_room := &""
## And only once so many houses are yours besides the headquarters.
@export var after_houses := 0
## What opens it, on its card until then (ClosedRooms).
@export var locked_words := "Opens with your first block"
## Free of paperwork while you have none: without an office there is no paperwork at all.
@export var first_free := false
## The very first one costs nothing at all: it comes with what opened it.
@export var first_given := false


## Its places with its corner at `origin`.
func cells_at(origin: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in cells:
		out.append(origin + c)
	return out


## Everybody who works here.
func seats() -> int:
	return workers + skilled_workers


## What it brings in for each worker, for who gets workers first.
func earns() -> float:
	return (makes_money + makes_paperwork) / maxi(seats(), 1)
