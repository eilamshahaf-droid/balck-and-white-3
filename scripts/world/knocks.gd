class_name Knocks
extends Node
## A click on a house that is joining is a knock: somebody opens a window and calls down
## (WindowAnswers), and a share of the time still left is gone, once for each house. It works for the
## neighbours who sign over (Campaigns) and for those of a petition (Pull). Where nobody can join
## just now nobody answers.

## Somebody answers at `building`; the knock took `spared` seconds off.
signal answered(building: Node3D, spared: float)

const S: KnockSettings = preload("res://data/knock.tres")

@export var districts: Districts
@export var campaigns: Campaigns
@export var pull: Pull
@export var inspectors: Inspectors

var _knocked: Dictionary[int, bool] = {}   # houses that answered and haven't joined yet (a set)


func _ready() -> void:
	districts.building_joined.connect(func(index: int) -> void: _knocked.erase(index))
	districts.building_changed.connect(func(index: int, _yours: bool) -> void: _knocked.erase(index))


## Would somebody at house `index` answer a knock.
func can(index: int) -> bool:
	return index >= 0 and not _knocked.has(index) and not get_tree().paused and seconds_left(index) < INF


## Seconds until house `index` has joined; INF while it doesn't.
func seconds_left(index: int) -> float:
	var block := districts.block_of(index)
	if campaigns.next_in(block) == index:
		return campaigns.seconds_left(index)
	if pull.next_building(block) == index and pull.is_joining(block) and not inspectors.is_watching():
		return (1.0 - pull.progress_of(index)) * pull.join_seconds(block)
	return INF


## The same once somebody has knocked.
func seconds_after(index: int) -> float:
	return seconds_left(index) * (1.0 - S.spares)


## The god knocks at house `index`. False when nobody answers.
func knock(index: int) -> bool:
	if not can(index):
		return false
	var spared := seconds_left(index) * S.spares
	_knocked[index] = true
	if campaigns.next_in(districts.block_of(index)) == index:
		campaigns.hurry(index, S.spares)
	else:
		pull.hurry(index, S.spares)
	answered.emit(districts.buildings[index], spared)
	return true


## What a saved city keeps of this (Saving).
func to_save() -> Array:
	return _knocked.keys()


func from_save(saved: Array) -> void:
	_knocked.clear()
	for index: int in saved:
		_knocked[index] = true
