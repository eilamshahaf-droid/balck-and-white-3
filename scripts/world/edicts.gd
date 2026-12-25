class_name Edicts
extends Node
## The god's decrees: for every block you take you choose one of three things for its streets. The same one again
## makes it bigger in every block that has it. They change no number: only how the city looks, and with that who
## you turn out to be. EdictCards asks, EdictShow puts it on the street, and the Secretary says something about it.

## `block` got `edict`; `at_once` in a city that comes out of a file.
signal issued(block: int, edict: Edict, at_once: bool)
## A block waits for its decree, or no longer.
signal changed

enum Edict { STATUE, STAMP, QUEUE }

const LEVELS := 3

@export var districts: Districts

var settings: EdictSettings = load("res://data/edicts.tres")

## The blocks that wait, the one that waits longest first.
var waiting: Array[int] = []

var _chosen: Dictionary[int, int] = {}   # block -> Edict, in the order they were chosen


func _ready() -> void:
	districts.block_changed.connect(_on_block_changed)


## What `block` got, or -1.
func edict_of(block: int) -> int:
	return _chosen.get(block, -1)


## The blocks with `edict`, the first of them first.
func blocks_with(edict: Edict) -> Array[int]:
	var out: Array[int] = []
	for block in _chosen:
		if _chosen[block] == edict:
			out.append(block)
	return out


## How often `edict` was chosen, three at most: how big it is.
func level(edict: Edict) -> int:
	return mini(_chosen.values().count(edict), LEVELS)


## So `block` has it. False when it doesn't wait for one.
func choose(block: int, edict: Edict) -> bool:
	if not waiting.has(block):
		return false
	waiting.erase(block)
	_chosen[block] = edict
	issued.emit(block, edict, false)
	changed.emit()
	return true


func _on_block_changed(block: int, state: Districts.State) -> void:
	var waits := state == Districts.State.TAKEN and not _chosen.has(block)
	if waits == waiting.has(block):
		return
	if waits:
		waiting.append(block)
	else:
		waiting.erase(block)
	changed.emit()


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"chosen": _chosen.duplicate(), "waiting": waiting.duplicate()}


## Back in a saved city; the blocks taken in one filed before there were decrees wait for theirs.
func from_save(saved: Dictionary) -> void:
	_chosen.clear()
	for block: int in saved.get("chosen", {}):
		_chosen[block] = saved.chosen[block]
		issued.emit(block, _chosen[block] as Edict, true)
	waiting.clear()
	waiting.assign(saved.get("waiting", []))
	for block in districts.block_count():
		if districts.state_of(block) == Districts.State.TAKEN and not _chosen.has(block) and not waiting.has(block):
			waiting.append(block)
	changed.emit()
