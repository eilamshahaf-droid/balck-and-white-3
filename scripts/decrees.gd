class_name Decrees
extends Node
## Stamped decrees: the god signs, and a building of his changes overnight. One of them
## today: more floors (more rows for rooms). Only on his own buildings, as Districts
## counts them; paid in paperwork and in money. It also puts up the sign of what a
## building is used for (a shop), which Rooms decides.

## A decree was carried out on `building`: &"floors" or &"use".
signal decree_issued(kind: StringName, building: Node3D)
## The roof of `building` is `drop` metres below where its new floors put it (0: it is
## there). What stands on a roof follows it while the floors push up.
signal roof_moved(building: Node3D, drop: float)
## `building` got something for `paperwork` and `money`.
signal paid(building: Node3D, paperwork: float, money: float)

## Group of the buildings with a shop.
const SHOPS := &"shops"
const D: DecreeSettings = preload("res://data/decrees.tres")
const DecreeLooks := preload("res://scripts/decree_looks.gd")
const Sfx := preload("res://scripts/sfx.gd")

@export var faith: Faith
@export var districts: Districts
@export var treasury: Treasury


## What `building` is used for ("" for plain homes).
func use_of(building: Node3D) -> String:
	return building.get_meta(&"decree_use", "")


## The floors decree can't be signed for `building` again: there is a limit, and none at all go on a
## chest of drawers (GiftHouse).
func is_done(_kind: StringName, building: Node3D) -> bool:
	return districts.is_guest(districts.index_of(building)) or building.get_meta(&"decree_floors", 0) >= D.max_floor_decrees


## City Hall signs no extension for a building with a seal on it (Seals).
func is_sealed(building: Node3D) -> bool:
	return building.has_meta(Seals.MARK)


## Are there paperwork and money enough for `kind` on `building`?
func can_afford(kind: StringName, building: Node3D) -> bool:
	return faith.belief_pool >= cost(kind, building) and treasury.can_afford(money_cost(kind, building))


## The money more floors cost on `building`: every further decree costs more.
func money_cost(_kind: StringName, building: Node3D) -> float:
	return D.floors_money * _growth(building)


## The paperwork more floors cost, dearer the same way.
func cost(_kind: StringName, building: Node3D) -> float:
	return D.floors_cost * _growth(building)


func _growth(building: Node3D) -> float:
	return pow(D.floors_money_growth, building.get_meta(&"decree_floors", 0))


func price(kind: StringName, building: Node3D) -> String:
	return "%d paperwork + $%d" % [roundi(cost(kind, building)), roundi(money_cost(kind, building))]


## Sign the floors decree (`kind` &"floors") for `building`. False when it is not yours,
## is done already, or can't be paid for.
func issue(kind: StringName, building: Node3D) -> bool:
	if not districts.plans(districts.index_of(building)) or is_done(kind, building) or is_sealed(building) \
			or not can_afford(kind, building):
		return false
	var money := money_cost(kind, building)
	var paperwork := cost(kind, building)
	faith.spend(paperwork, &"floors")
	treasury.spend_money(money)
	building.set_meta(&"decree_floors", building.get_meta(&"decree_floors", 0) + 1)
	var growth := DecreeLooks.grow(building, D.floors_per_decree)
	growth.roof_moved.connect(func(drop: float) -> void: roof_moved.emit(building, drop))
	Sfx.play(get_tree(), building.global_position, &"new_floor")
	decree_issued.emit(kind, building)
	growth.start()
	paid.emit(building, paperwork, money)
	return true


## `building` now has a shop in it (or no longer): its sign goes up or comes down.
func show_shop(building: Node3D, on: bool) -> void:
	if on == (use_of(building) == D.shop_use):
		return
	if on:
		building.set_meta(&"decree_use", D.shop_use)
		building.add_to_group(SHOPS)
	else:
		building.remove_meta(&"decree_use")
		building.remove_from_group(SHOPS)
	DecreeLooks.redecorate(building)


## What a saved city keeps of this (Saving): how often each building was raised.
func to_save() -> Dictionary:
	var saved := {}
	for i in districts.buildings.size():
		if districts.buildings[i].has_meta(&"decree_floors"):
			saved[i] = districts.buildings[i].get_meta(&"decree_floors")
	return saved


func from_save(saved: Dictionary) -> void:
	for i: int in saved:
		var building := districts.buildings[i]
		building.set_meta(&"decree_floors", saved[i])
		DecreeLooks.raise(building, saved[i] * D.floors_per_decree)
		roof_moved.emit(building, 0.0)
