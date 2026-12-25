class_name MinutesLookup
extends RefCounted
## What the minutes (MissionCard) ask the city: how far the player is on either way to win a block, which
## house or office a step is about, and what is worth a hint. It keeps nothing but the house it chose last.

const S: DistrictSettings = preload("res://data/districts.tres")

var districts: Districts
var campaigns: Campaigns
var pull: Pull
var wishes: Wishes
var economy: Economy
var breaches: Breaches
var rooms: Rooms
var population: Population
## The ordinary house of yours that has most of its rooms, or -1.
var fitting := -1


func _init(card: MissionCard) -> void:
	districts = card.districts
	campaigns = card.campaigns
	pull = card.pull
	wishes = card.wishes
	economy = card.economy
	breaches = card.breaches
	rooms = card.rooms
	population = card.population


## The block where a house would sign now for the papers there are, or -1.
func can_sign() -> int:
	for block in pull.targets:
		if pull.why_not_form(block) == "":
			return block
	return -1


## Is one house of `block` all that is missing.
func has_one_left(block: int) -> bool:
	return districts.block_members(block).size() - districts.joined_in(block) == 1


## The house that is all that is missing in a block the homes pull at, or null.
func last_house() -> Node3D:
	for block in pull.targets:
		if has_one_left(block):
			return districts.buildings[pull.next_building(block)]
	return null


## The office of the block that will be the last one: one that only lacks its office, or where the homes go on.
func last_place() -> Node3D:
	var block := _lacking_office()
	return districts.buildings[districts.office_of(block)] if block >= 0 else place_for(0)


## What the best of your other buildings has of its mail room, home and shop, and then of one
## more home and one more shop.
func best_fitted() -> Array:
	var best := [false, false, false, false, false]
	var homes_all := 0
	var shops_all := 0
	for building in districts.planned_buildings():
		var index := districts.index_of(building)
		var have := {}
		for piece in rooms.layout_of(index).pieces:
			have[piece.kind.sort] = have.get(piece.kind.sort, 0) + 1
		if not districts.is_office(index) and not districts.is_guest(index):
			var homes: int = have.get(RoomKind.Sort.HOME, 0)
			var shops: int = have.get(RoomKind.Sort.SHOP, 0)
			homes_all += homes
			shops_all += shops
			var done := [have.has(RoomKind.Sort.UTILITY), homes > 0, shops > 0, homes > 1, shops > 1]
			if done.count(true) > best.count(true) or fitting < 0:
				fitting = index
				best = done
	best[3] = homes_all > 1   # the second one of each may stand in any house
	best[4] = shops_all > 1
	return best


## Would somebody in a block that could be chosen now sign at once.
func can_ask() -> bool:
	for index in districts.keys:
		var block := districts.block_of(index)
		if pull.why_not(block) == "" and pull.price(block) <= economy.points:
			return true
	return false


## Where `way` to win a block (TwoWays) goes on, or the nearest office where it can begin.
func place_for(way: int) -> Node3D:
	if way == 0 and pull.target >= 0:
		return districts.buildings[districts.office_of(pull.target)]
	if way == 1 and not breaches.targets().is_empty():
		return breaches.targets()[0]
	var from := districts.start_building().global_position
	var best: Node3D = null
	for index in districts.keys:
		var office := districts.buildings[index]
		if pull.why_not(districts.block_of(index)) == "" and (best == null
				or office.global_position.distance_squared_to(from) < best.global_position.distance_squared_to(from)):
			best = office
	return best


## The houses in the block being won: the one the homes pull at, or else the Fixer's.
func block_size() -> int:
	var block := pull.target
	if block < 0:
		var at := breaches.targets()
		block = districts.block_of(districts.index_of(at[0]) if not at.is_empty() else districts.keys[0])
	return districts.block_members(block).size()


## How far the Fixer's way is on the closed block it has come farthest on: opening the office
## is half of it, the Reps taking it the other. With `soon` what he is doing counts as done.
func forced(soon := false) -> float:
	var best := 0.0
	for index in districts.keys:
		if districts.state_of(districts.block_of(index)) != Districts.State.CLOSED:
			continue
		var building := districts.buildings[index]
		var bar := 1.0 if districts.is_key_open(index) else breaches.bar_of(building)
		if soon and breaches.doing_at(building):
			bar = minf(bar + breaches.settings.progress(breaches.doing_at(building)), 1.0)
		best = maxf(best, (bar + campaigns.progress_of(index)) / 2.0)
	return best


## The block with an empty plot that could be won now, while none was and none is being; or -1.
func near_plot() -> int:
	var near := -1
	for block in districts.block_count():
		if not districts.has_plot(block):
			continue
		if pull.targets.has(block) or districts.state_of(block) != Districts.State.CLOSED \
				or breaches.has_fixer(districts.buildings[districts.office_of(block)]):
			return -1
		if near < 0 and pull.why_not(block) == "":
			near = block
	return near


## Has building `index` its Secret Office.
func has_secret(index: int) -> bool:
	return economy.has_kinds(index, [&"secret"])[0]


## Said when the pull is too short for the next building and no small home fits anywhere any more.
func full_line() -> String:
	if pull.target < 0 or wishes.holds_back(pull.target) or economy.points_to_be >= pull.next_price() or rooms.has_home_place():
		return ""
	return S.mission_full if districts.settled_count() == 0 else S.mission_full_better


## A closed block that lacks nothing but its office, with nobody on the way there; "" for none.
func again() -> String:
	var block := _lacking_office()
	return S.mission_again % districts.block_name(block) if block >= 0 else ""


func _lacking_office() -> int:
	for block in districts.block_count():
		if districts.state_of(block) == Districts.State.CLOSED and districts.is_partly_yours(block) \
				and not breaches.has_fixer(districts.buildings[districts.office_of(block)]):
			return block
	return -1


## Who has won only one way so far, and does only that now, hears of the other.
func other_way() -> String:
	if again() != "" and pull.targets.is_empty():
		return again()
	var freed := districts.freed_count()
	if freed == districts.settled_count() and breaches.targets().is_empty():
		return S.mission_also_fixer if population.agent_count > 0 else S.mission_also_secret
	return S.mission_also_homes if freed == 0 and pull.targets.is_empty() else ""


## The houses of the block that was taken.
func taken_size() -> int:
	for block in districts.block_count():
		if districts.state_of(block) == Districts.State.TAKEN:
			return districts.block_members(block).size()
	return 0


## Is there a free block where a house asks the player in: not in one with a plot (Plots).
func is_asked() -> bool:
	return range(districts.block_count()).any(func(block: int) -> bool:
		return districts.state_of(block) == Districts.State.FREE and not districts.has_plot(block))
