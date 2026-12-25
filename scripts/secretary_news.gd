class_name SecretaryNews
extends RefCounted
## What the Secretary says by themselves, each once: what the first Reps are for, how many blocks it takes,
## why the next one asks for more, that one sees more from further away, that paper alone buys nothing, when a second Fixer would be worth it,
## and that others would sign while both blocks the homes pull at wait for something.
## And, asked again, the next of their news.

const S: DistrictSettings = preload("res://data/districts.tres")

var economy: Economy
var districts: Districts
var population: Population
var treasury: Treasury
var rooms: Rooms
var inspectors: Inspectors
var appeals: Appeals
var shrine: Shrine
var pull: Pull
var frame: DeskFrame
var said: SaidLine
var _rig: GodCamera
## The player has a house with a shop: they know what brings money.
var has_shop := false

static var _next := 0      # the next of their news; a new city goes on where the last one stopped
var _told_paper := false   # one office is plenty before the first shop
var _told_reps := false    # what a Rep is
var _told_goal := false    # how many blocks it takes
var _told_dearer := false  # why the next one asks for more
var _told_desks := false   # there is work for two Fixers, but not the paper yet
var _told_fixers := false  # and now there is
var _told_back := false    # step back and see all of them
var _told_others := false  # both blocks wait, others don't
var _candles_in := 0.0     # the time from which they speak of candles again


func _init(card: MissionCard) -> void:
	economy = card.economy
	districts = card.districts
	population = card.population
	treasury = card.treasury
	rooms = card.rooms
	inspectors = card.inspectors
	appeals = card.appeals
	shrine = card.shrine
	pull = card.pull
	frame = card.frame
	said = card.said
	_rig = card.help.rig


## They say `line`.
func tell(line: String, when := Voice.When.IN_TURN) -> void:
	Voice.say(population.priest.body, line, when)


## The next of their news: the player asked.
func tell_next() -> void:
	tell(S.news(_next), Voice.When.NOW)
	_next += 1


## What the Secretary says once by themselves: what the first Reps are for, and with the first
## block won how many it takes.
func look(clock: float) -> void:
	if not economy.in_city or frame.is_open() or not said.is_free() or not is_instance_valid(population.priest.body):
		return
	if not _told_reps and population.missionary_count > 0:
		_told_reps = true
		tell(S.rep_news)
	elif not _told_goal and districts.settled_count() == 1:
		_told_goal = true
		tell(StageProfile.now().goal_news)
	elif not _told_dearer and districts.freed_count() == 1:
		_told_dearer = true
		tell(S.dearer_news)
	elif not _told_back and _is_all_round():
		_told_back = true
		Voice.say_shown(population.priest.body, S.back_news, S.back_wheel)
	elif not _told_others and _other_block() >= 0:
		_told_others = true
		_tell_of(_other_block())
	elif _candles_in <= clock and _is_crowd():
		_candles_in = clock + S.candles_again
		Voice.say_about(population.priest.body, S.candles_news, shrine.house())
	elif not _told_fixers and _is_work_for_two():
		_look_for_second()


## A room of `kind` was taken in the hand: paper alone buys nothing, said once.
func on_room_taken(kind: RoomKind) -> void:
	if _told_paper or has_shop or kind.makes_paperwork <= 0.0 or not districts.converted_buildings().any(func(b: Node3D) -> bool:
			return districts.number_of(districts.index_of(b)) == 2):
		return
	var makes := func(room: BuildingLayout.Piece) -> bool: return room.kind.makes_paperwork > 0.0
	if districts.converted_buildings().any(func(b: Node3D) -> bool:
			var layout := rooms.layout_of(districts.index_of(b))
			return layout.pieces.any(makes) or layout.drawings.any(makes)):
		_told_paper = true
		tell(S.paper_news, Voice.When.NOW)


## Somebody of City Hall's is out of sight on two sides, or several are out and one is, with the camera near.
func _is_all_round() -> bool:
	var sides := frame.signs.sides_away()
	return (sides >= 2 or sides == 1 and inspectors.out.size() >= S.back_men) and _rig.target_distance < S.back_nearer


## While both blocks the homes pull at wait for their wish: the nearest one that would sign without; else -1.
func _other_block() -> int:
	var out := -1
	if pull.targets.size() < 2 or not pull.targets.all(pull.wishes.holds_back):
		return out
	var home := districts.start_building().global_position
	var least := INF
	for index in districts.keys:
		var block := districts.block_of(index)
		var far := districts.buildings[index].global_position.distance_to(home)
		if far < least and not pull.targets.has(block) and pull.why_not(block) == "" and not pull.wishes.holds_back(block):
			least = far
			out = block
	return out


## That block nods, and a click on the line flies to its office.
func _tell_of(block: int) -> void:
	var office := districts.buildings[districts.office_of(block)]
	var top := Vector3.UP * BuildingBox.size_of(office).y / 2.0
	var sight := Sight.new(office.global_position, [office.global_position + top], districts.start_building().global_position - office.global_position,
			S.others_away, [S.others_pitch])
	population.add_child(sight)
	Voice.say_about(population.priest.body, S.others_news, sight)
	frame.wish_cards.nod(block)


## Several offices are yours, one Fixer does all of it, and there is something left for another.
func _is_work_for_two() -> bool:
	return population.agent_count == 1 and districts.taken_count() >= S.fixers_from \
			and districts.settled_count() < StageProfile.now().blocks_to_win


## Desks first, while he would eat more paper than comes in; once he wouldn't, and can be paid, where he would sit:
## each office of yours has room for one.
func _look_for_second() -> void:
	var secret := rooms.settings.kind(&"secret")
	var where := -1
	for index in districts.keys:
		if where < 0 and districts.is_yours(index) and rooms.has_place(index, secret) and rooms.why_not_another(index, secret) == "":
			where = index
	if not _told_desks and economy.paperwork_rate <= secret.upkeep_paperwork:
		_told_desks = true
		Voice.say_about(population.priest.body, S.desks_news, districts.start_building())
	elif where >= 0 and economy.paperwork_after(where, secret) > 0.0 and treasury.can_afford(rooms.money_of(secret)):
		_told_fixers = true
		Voice.say_about(population.priest.body, S.fixers_news, districts.buildings[where])


## More are out for City Hall than a hand can hold, a yawn is not far, and in the Shrine's house is room for
## more people.
func _is_crowd() -> bool:
	return shrine.is_here() and (inspectors.out.size() >= S.candles_crowd or appeals.clerk != null) \
			and shrine.candles >= Shrine.S.yawn_cost / 2.0 and shrine.candles < Shrine.S.yawn_cost \
			and rooms.layout_of(districts.gift).free_cells() > 0


## What a saved city keeps of this, in the minutes' own (MissionCard).
func to_save() -> Dictionary:
	return {"news": _next, "told_paper": _told_paper, "told_reps": _told_reps, "told_goal": _told_goal, "told_dearer": _told_dearer,
			"told_desks": _told_desks, "told_fixers": _told_fixers, "told_back": _told_back,
			"told_others": _told_others}


func from_save(saved: Dictionary) -> void:
	_next = saved.get("news", 0)
	_told_paper = saved.get("told_paper", true)
	_told_reps = saved.get("told_reps", population.missionary_count > 0)
	_told_goal = saved.get("told_goal", districts.settled_count() > 0)
	_told_dearer = saved.get("told_dearer", districts.settled_count() > 0)
	_told_desks = saved.get("told_desks", false)
	_told_fixers = saved.get("told_fixers", false)
	_told_back = saved.get("told_back", false)
	_told_others = saved.get("told_others", false)
