class_name BuildingMenus
extends Node
## What the wheel of a building of yours offers (HandTools draws it and reports the
## choice). The first wheel: rooms (opens the editor), more floors, the sellers of its
## shop, and at the main Office training, a loan and burying the file (these two open a card,
## OfficeCards). "Sellers" opens a
## second wheel. Every slice says what it costs, or why it can't be had.

## The player asked to plan the rooms of `building`.
signal rooms_requested(building: Node3D)
## The Office's card for &"loan" or &"bury" was asked for: nothing is spent yet.
signal card_requested(id: StringName)
## `building` got a trainee for `paperwork` and `money`.
signal paid(building: Node3D, paperwork: float, money: float)

const F: FollowersSettings = preload("res://data/followers.tres")
const U: UnitSettings = preload("res://data/units.tres")
const D: DecreeSettings = preload("res://data/decrees.tres")

@export var districts: Districts
@export var followers: Followers
@export var treasury: Treasury
@export var faith: Faith
@export var population: Population
@export var decrees: Decrees
@export var inspectors: Inspectors


## The slices for `building`: the first wheel, or the second one for `group` (&"shop").
func items(building: Node3D, group := &"") -> Array[Dictionary]:
	var i := districts.index_of(building)
	match group:
		&"shop": return _shop_items(i)
	var out: Array[Dictionary] = []
	if districts.is_base(building):
		out.append(_slice(&"train_rep", "Train " + U.title(Resident.Rank.MISSIONARY),
				U.color(Resident.Rank.MISSIONARY), why_not_train(Resident.Rank.MISSIONARY),
				_price(F.rep_paperwork, F.rep_money)))
		out.append(_slice(&"train_fixer", "Train " + U.title(Resident.Rank.AGENT),
				U.color(Resident.Rank.AGENT), why_not_train(Resident.Rank.AGENT),
				_price(F.fixer_paperwork, F.fixer_money), "opens key buildings"))
	out.append({"id": &"rooms", "label": "Rooms", "color": Color(0.6, 0.85, 1.0),
			"note": "room for %d followers" % followers.room_of(i)})
	out.append(_slice(&"floors", "+%d Floors" % D.floors_per_decree, Color(0.95, 0.7, 0.35),
			_why_not_decree(&"floors", building), decrees.price(&"floors", building)))
	if followers.has_shop(i):
		out.append({"id": &"shop", "label": "Sellers", "color": Color(0.5, 0.9, 0.55),
				"note": "%d of %d at work" % [followers.sellers_in(i), followers.shop_slots(i)]})
	if districts.is_base(building):
		out.append(_slice(&"loan", "Loan $%d" % roundi(F.loan_money), Color(0.8, 0.62, 0.45),
				why_not_loan(), "%d paperwork" % roundi(F.loan_paperwork),
				"pay back $%d" % roundi(F.loan_owed)))
		out.append(_slice(&"bury", "Bury the File", Color(0.7, 0.7, 0.78),
				inspectors.why_not_bury(), "%d paperwork" % roundi(inspectors.bury_cost()),
				"less exposure"))
	return out


## Carry out slice `id` on `building`. True when something was done.
func choose(id: StringName, building: Node3D) -> bool:
	var i := districts.index_of(building)
	match id:
		&"train_rep": return _train(Resident.Rank.MISSIONARY, building)
		&"train_fixer": return _train(Resident.Rank.AGENT, building)
		&"floors": return decrees.issue(&"floors", building)
		&"rooms":
			rooms_requested.emit(building)
			return true
		&"loan", &"bury":
			card_requested.emit(id)
			return true
		&"seller_more", &"seller_less":
			followers.change_sellers(i, 1 if id == &"seller_more" else -1)
			return true
	return false


## Why nobody can start training for `rank` now; "" when one can.
func why_not_train(rank: Resident.Rank) -> String:
	var rep := rank == Resident.Rank.MISSIONARY
	if rep and population.reps_out >= followers.rep_cap():
		return "%d of %d Reps out: one must take a building first" \
				% [population.reps_out, followers.rep_cap()]
	if not rep and population.agent_count + population.staffing.training_for(rank) >= F.fixer_cap:
		return "%d at most" % F.fixer_cap
	if followers.idle() <= 0:
		return "no follower to spare"
	var cost := F.rep_paperwork if rep else F.fixer_paperwork
	if faith.belief_pool < cost:
		return "needs %d paperwork" % roundi(cost)
	var money := F.rep_money if rep else F.fixer_money
	if not treasury.can_afford(money):
		return "needs $%d" % roundi(money)
	return ""


## Why the Office can't borrow now; "" when it can.
func why_not_loan() -> String:
	if treasury.owed > 0.0:
		return "$%d still owed" % ceili(treasury.owed)
	return "" if treasury.can_borrow() else "needs %d paperwork" % roundi(F.loan_paperwork)


## One follower leaves the pool and starts training at `building`.
func _train(rank: Resident.Rank, building: Node3D) -> bool:
	if why_not_train(rank) != "":
		return false
	var rep := rank == Resident.Rank.MISSIONARY
	var paperwork := F.rep_paperwork if rep else F.fixer_paperwork
	if not faith.spend(paperwork, &"rep" if rep else &"fixer") or not followers.take_one():
		return false
	var money := F.rep_money if rep else F.fixer_money
	treasury.spend_money(money)
	population.start_training(rank, building)
	paid.emit(building, paperwork, money)
	return true


## "30 paperwork" or "30 paperwork, $50".
static func _price(paperwork: float, money: float) -> String:
	var out := "%d paperwork" % roundi(paperwork)
	return out + (", $%d" % roundi(money) if money > 0.0 else "")


func _shop_items(i: int) -> Array[Dictionary]:
	var working := followers.sellers_in(i)
	var slots := followers.shop_slots(i)
	var more := "shop is full" if working >= slots \
			else ("no follower to spare" if followers.idle() <= 0 else "")
	return [
		_slice(&"seller_more", "One More Seller", Color(0.5, 0.9, 0.55), more,
				"next brings $%+.2f/s" % followers.next_seller_net(i)),
		_slice(&"seller_less", "One Seller Fewer", Color(0.9, 0.55, 0.45),
				"nobody works here" if working <= 0 else "", "%d of %d at work" % [working, slots]),
	]


func _why_not_decree(kind: StringName, building: Node3D) -> String:
	if decrees.is_done(kind, building):
		return "done"
	return "" if decrees.can_afford(kind, building) else "needs " + decrees.price(kind, building)


## A slice that is greyed out with `why` when it can't be chosen, and shows `price`
## when it can; `effect` says what it does.
func _slice(id: StringName, label: String, color: Color, why: String, price: String,
		effect := "") -> Dictionary:
	var out := {"id": id, "label": label, "color": color, "note": why if why != "" else price,
			"enabled": why == ""}
	if effect != "":
		out.effect = effect
	return out
