class_name Treasury
extends Node
## The money. The takings of the shops, less the upkeep of the rooms, come in through
## `settle` (Economy); rooms, floors and the Fixer's actions are paid out of it.

signal money_changed(money: float)
## Money was paid for something.
signal spent(amount: float)

const S: TreasurySettings = preload("res://data/treasury.tres")

var money := S.start_money


func can_afford(amount: float) -> bool:
	return money >= amount


func spend_money(amount: float) -> bool:
	if not can_afford(amount):
		return false
	money -= amount
	money_changed.emit(money)
	if amount > 0.0:
		spent.emit(amount)
	return true


## Money from outside the takings: it may go over what can be kept.
func add_money(amount: float) -> void:
	money += amount
	money_changed.emit(money)


## The takings of a round, `change` (below 0: more upkeep than takings): never under
## nothing, and what comes in stops at `cap`.
func settle(change: float, cap: float) -> void:
	money = maxf(money + change, 0.0) if change < 0.0 else maxf(money, minf(money + change, cap))
	money_changed.emit(money)


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"money": money}


func from_save(saved: Dictionary) -> void:
	money = saved.money
	money_changed.emit(money)
