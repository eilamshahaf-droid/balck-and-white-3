class_name WishHelp
extends Node
## The way from a wish (Wishes) to its being true: what it still takes from here, and one button
## that takes the player to where it is done, with the room already in the hand. The petition,
## the cards over the offices (WishCards) and the slip ask it, so that all three say the same.

const S: UiSettings = preload("res://data/ui.tres")

@export var wishes: Wishes
@export var districts: Districts
@export var rooms: Rooms
@export var breaches: Breaches
@export var population: Population
@export var training: Training
@export var plots: Plots
@export var lawns: PlotLawns
@export var plot_papers: PlotPapers
@export var editor: RoomEditor
@export var tools: HandTools
@export var menus: BuildingMenus
@export var rig: GodCamera


func _ready() -> void:
	menus.hire_requested.connect(func() -> void: _open_with(rooms.settings.kind(&"secret")))


## What the wish of `block` takes now, for its card: "$450", "No. 2: 3 left".
func price(block: int) -> String:
	var kind := wishes.of(block).kind
	match kind.sort:
		WishKind.Sort.ROOMS:
			var money := roundi(rooms.money_of(rooms.settings.kind(kind.room)))
			var n := wishes.missing(kind)
			return "$%d" % money if n < 2 else "%d x $%d" % [n, money]
		WishKind.Sort.FULL_HOUSE:
			var index := wishes.nearly_full()
			return S.wish_none_left if index < 0 else S.wish_left % [_house(index), rooms.layout_of(index).free_cells()]
		WishKind.Sort.LAWN:
			return "$%d" % roundi(plots.settings.prices[0])
		WishKind.Sort.HOUSE:
			return S.wish_one_house
	if _needs_secret():
		return "$%d" % roundi(rooms.settings.kind(&"secret").money)
	return "{paper} %d" % roundi(breaches.settings.quiet_paperwork)


## What the button about the wish of `block` says (IconText, or without pictures in it when it is `plain`).
func button(block: int, plain := false) -> String:
	var kind := wishes.of(block).kind
	match kind.sort:
		WishKind.Sort.ROOMS:
			return "%s $%d" % [kind.button, roundi(rooms.money_of(rooms.settings.kind(kind.room)))]
		WishKind.Sort.FULL_HOUSE:
			var index := wishes.nearly_full()
			return S.wish_all_full if index < 0 else "%s %s" % [kind.button, _house(index)]
		WishKind.Sort.HOUSE:
			var index := wishes.of(block).nearest
			if index >= 0:
				var n := districts.number_of(index)
				return S.wish_closest % ("{#%d}" % n if n > 0 and not plain else _house(index))
		WishKind.Sort.WORD:
			if _needs_secret():
				return S.wish_secret % roundi(rooms.settings.kind(&"secret").money)
			if population.agent_count == 0:
				var left := ceili(training.seconds_for(Resident.Rank.AGENT))
				return S.wish_training % [floori(left / 60.0), left % 60]
			if breaches.has_fixer(_office(block)):
				return S.wish_orders
	return kind.button


## Why that button does nothing now; "" when it does.
func why_not(block: int) -> String:
	var kind := wishes.of(block).kind
	match kind.sort:
		WishKind.Sort.ROOMS: return "" if _house_for(rooms.settings.kind(kind.room)) >= 0 else S.wish_no_house
		WishKind.Sort.FULL_HOUSE: return "" if wishes.nearly_full() >= 0 else S.wish_none_left
		WishKind.Sort.LAWN: return "" if wishes.open_lawn() >= 0 else S.wish_no_lawn
		WishKind.Sort.HOUSE: return "" if wishes.of(block).nearest >= 0 else S.wish_no_certain
	if _needs_secret():
		if rooms.is_locked(rooms.settings.kind(&"secret")):
			return rooms.settings.kind(&"secret").locked_words
		return "" if _house_for(rooms.settings.kind(&"secret")) >= 0 else S.wish_no_house
	if population.agent_count == 0:
		return S.wish_in_training
	return "" if breaches.has_fixer(_office(block)) else breaches.why_not(_office(block))


## Do what the button says. False when nothing could be done.
func go(block: int) -> bool:
	if why_not(block) != "":
		return false
	var kind := wishes.of(block).kind
	match kind.sort:
		WishKind.Sort.ROOMS: _open_with(rooms.settings.kind(kind.room))
		WishKind.Sort.FULL_HOUSE: editor.open(districts.buildings[wishes.nearly_full()])
		WishKind.Sort.HOUSE: editor.open_for(districts.buildings[wishes.of(block).nearest], block)
		WishKind.Sort.LAWN: _go_to_lawn(lawns.lawns[wishes.open_lawn()])
		WishKind.Sort.WORD:
			if _needs_secret():
				_open_with(rooms.settings.kind(&"secret"))
			elif breaches.has_fixer(_office(block)):
				tools.show_tags(_office(block))
			else:
				return breaches.send(_office(block))
	return true


func _office(block: int) -> Node3D:
	return districts.buildings[districts.office_of(block)]


## "No. 2", or its address while it has no number.
func _house(index: int) -> String:
	return districts.name_of(index)


## There is no Fixer, and none is being trained.
func _needs_secret() -> bool:
	return population.agent_count == 0 and training.seconds_for(Resident.Rank.AGENT) <= 0.0


## A place for a room that trains Reps.
func open_rep_center() -> void:
	_open_with(rooms.settings.kind(&"rep_center"))


func _open_with(kind: RoomKind) -> void:
	var house := _house_for(kind)
	editor.open_with(districts.buildings[house if house >= 0 else districts.headquarters], kind)


## The house for a room of `kind`: the one planned last if there is a place in it, or else the
## newest with one; or one where only pencil is in the way; or where the rooms it would take the
## place of cost least; -1 for none.
func _house_for(kind: RoomKind) -> int:
	var houses: Array[int] = []
	for building in districts.planned_buildings():
		houses.append(districts.index_of(building))
	houses.sort_custom(func(a: int, b: int) -> bool: return districts.number_of(a) > districts.number_of(b))
	if kind.cellar:   # only the headquarters has one
		houses.push_front(districts.headquarters)
	elif houses.has(editor.last_planned):
		houses.erase(editor.last_planned)
		houses.push_front(editor.last_planned)
	houses = houses.filter(rooms.offers.bind(kind))
	for index in houses:
		if rooms.has_place(index, kind):
			return index
	var best := -1
	var least := INF
	for index in houses:
		var loses := 0.0 if rooms.layout_of(index).fits_but_for_pencil(kind) else _worth_of_swap(index, kind)
		if loses < least:
			least = loses
			best = index
	return best


## The price of the cheapest rooms in building `index` that `kind` could take the place of; INF for none.
func _worth_of_swap(index: int, kind: RoomKind) -> float:
	var least := INF
	for origin in rooms.swaps(index, kind):
		var worth := 0.0
		for piece in rooms.layout_of(index).touched(kind, origin):
			worth += piece.kind.money
		least = minf(least, worth)
	return least


func _go_to_lawn(lawn: PlotLawn) -> void:
	if plots.asks(lawn.k):
		plot_papers.press(lawn)
	else:
		rig.show_place(lawn.global_position, false)
