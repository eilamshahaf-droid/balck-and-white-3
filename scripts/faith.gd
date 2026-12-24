class_name Faith
extends Node
## Paperwork (the pool that used to be belief; the code keeps the name) and exposure: how much
## City Hall has noticed. The offices fill the pool (Economy, through `settle`).

## Paperwork left the pool, paying for `use` (rep, demand, upkeep, bury, room, ...).
signal spent(amount: float, use: StringName)

const B: Balance = preload("res://data/balance.tres")

## 0..1, shown to the player.
var exposure := 0.0
## The city has noticed something at least once: until then nobody needs to know about it.
var ever_exposed := false
## The paperwork pool: the offices fill it; rooms, floors, exit forms and the Fixer spend it.
var belief_pool := B.belief_start


## Raise (or lower) how much the city has noticed, kept in 0..1.
func add_exposure(amount: float) -> void:
	exposure = clampf(exposure + amount, 0.0, 1.0)


## Take paperwork from the pool for `use` (what it paid for, for the balance bot).
## Returns false (and takes nothing) if there isn't enough.
func spend(amount: float, use := &"other") -> bool:
	if amount > belief_pool:
		return false
	belief_pool -= amount
	spent.emit(amount, use)
	return true


## Paperwork comes back (it may go over what can be kept).
func give(amount: float) -> void:
	belief_pool += amount


## The paperwork of a round, `change` (below 0: the rooms use more than the offices make):
## never under nothing, and what comes in stops at `cap`.
func settle(change: float, cap: float) -> void:
	belief_pool = maxf(belief_pool + change, 0.0) if change < 0.0 \
			else maxf(belief_pool, minf(belief_pool + change, cap))


func _physics_process(delta: float) -> void:
	ever_exposed = ever_exposed or exposure > 0.0
	exposure = maxf(exposure - B.exposure_decay * delta, 0.0)


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"paperwork": belief_pool, "exposure": exposure, "ever_exposed": ever_exposed}


func from_save(saved: Dictionary) -> void:
	belief_pool = saved.paperwork
	exposure = saved.exposure
	ever_exposed = saved.get("ever_exposed", true)
