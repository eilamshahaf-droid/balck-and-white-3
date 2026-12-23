class_name DecreeSettings
extends Resource
## Every tunable number for the divine decrees. Open data/decrees.tres in
## Godot and change values in the Inspector.
##
## Every decree costs belief and money. The belief part, like a miracle's, is
## cheaper among believers (see "Miracle power" in data/miracles.tres); the
## money is the builders' bill and costs the same everywhere.

@export_group("Add floors: the building grows overnight, with room for more rooms")
@export var floors_cost := 20.0              # paperwork, more each time like the money
@export var floors_money := 150.0
@export var floors_money_growth := 1.5       # each further floor decree costs this many times more
@export var floors_per_decree := 1
@export var max_floor_decrees := 8            # the rising price is the real limit

@export_group("Open a shop")
## The name on the roof sign, and the key the shop props are listed under.
@export var shop_use := "Shop"
