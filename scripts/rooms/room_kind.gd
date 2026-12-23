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
## What it does, in a few words, for the palette.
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
## People it needs to work at full rate, and what it then brings in.
@export var workers := 0
@export var makes_money := 0.0
@export var makes_paperwork := 0.0
## Units it trains and keeps for as long as it is open.
@export var reps := 0
@export var fixers := 0

@export_group("What it costs to run")
@export var upkeep := 0.0
@export var upkeep_paperwork := 0.0

@export_group("Where it fits")
@export var where := Where.ANY
@export var ground := Ground.ANY
## Only one in a building.
@export var one_each := false
## A room of this kind must be open in the same building, or this one gives half; &"" for
## none.
@export var needs := &""
## Free of paperwork while you have none: without an office there is no paperwork at all.
@export var first_free := false


## What it brings in for each worker, for who gets workers first.
func earns() -> float:
	return (makes_money + makes_paperwork) / maxi(workers, 1)
