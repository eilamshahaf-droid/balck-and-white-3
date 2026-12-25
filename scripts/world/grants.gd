class_name Grants
extends Node
## City Hall takes applications: from the first time the drawer is full of papers a bundle of them can be
## sent there, and minutes later an envelope comes back with money in it. One application at a time, and
## only one before the first block is won: more would take the papers the neighbours sign with. Nor is one
## offered while there is no room for its money. The slip says so once, when the first can be made (`urged_left`).

## The first application can be made.
signal opened
signal applied
## The envelope is here, the `count`th.
signal approved(count: int)

const S: GrantSettings = preload("res://data/grants.tres")
const WAITS := 0.001   # seconds left of one that is here and waits for its turn

@export var districts: Districts
@export var economy: Economy
@export var treasury: Treasury
@export var faith: Faith
@export var party: BlockParty

var is_open := false
## Seconds until the envelope comes; 0 while nothing was sent.
var left := 0.0
## Seconds the slip still points to it.
var urged_left := 0.0

var _count := 0
var _coins := 0        # still to fall out of the envelope,
var _next_in := 0.0    # the next in so many seconds


func _physics_process(delta: float) -> void:
	if _coins > 0:
		_next_in -= delta
		if _next_in <= 0.0:
			_next_in = S.coin_every
			treasury.add_money(S.money / S.coins)
			_coins -= 1
	if left > 0.0:
		left = maxf(left - delta, WAITS)
		if left <= WAITS and not (party.is_on() and economy.in_city):   # one great thing after another
			_arrive()
		return
	var is_full := faith.belief_pool >= Economy.S.paperwork_cap - 0.5
	if not is_open and is_full:
		is_open = true
		urged_left = S.urged_seconds
		opened.emit()
	if urged_left > 0.0 and economy.in_city and can_apply():
		urged_left -= delta


## Can one be sent now.
func can_apply() -> bool:
	return is_open and left <= 0.0 and (_count == 0 or districts.settled_count() > 0) and faith.belief_pool >= S.paperwork \
			and treasury.money <= Economy.S.money_cap - S.money


## Is money falling out of the envelope.
func is_paying() -> bool:
	return _coins > 0


func apply() -> bool:
	if not can_apply() or not faith.spend(S.paperwork, &"grant"):
		return false
	left = S.seconds
	urged_left = 0.0
	applied.emit()
	return true


func _arrive() -> void:
	left = 0.0
	_coins = S.coins
	_next_in = S.pays_after
	approved.emit(_count)
	_count += 1


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"open": is_open, "left": left, "urged_left": urged_left, "count": _count, "coins": _coins}


## Back to a saved city.
func from_save(saved: Dictionary) -> void:
	is_open = saved.get("open", false)
	left = saved.get("left", 0.0)
	urged_left = saved.get("urged_left", 0.0)
	_count = saved.get("count", 0)
	_coins = saved.get("coins", 0)
