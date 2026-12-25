class_name SecretaryNews
extends RefCounted
## What the Secretary says by themselves, each once: what the first Reps are for, how many blocks it takes,
## why the next one asks for more, that paper alone buys nothing. And, asked again, the next of their news.

const S: DistrictSettings = preload("res://data/districts.tres")

var economy: Economy
var districts: Districts
var population: Population
var rooms: Rooms
var inspectors: Inspectors
var appeals: Appeals
var shrine: Shrine
var frame: DeskFrame
var said: SaidLine
## The player has a house with a shop: they know what brings money.
var has_shop := false

static var _next := 0      # the next of their news; a new city goes on where the last one stopped
var _told_paper := false   # one office is plenty before the first shop
var _told_reps := false    # what a Rep is
var _told_goal := false    # how many blocks it takes
var _told_dearer := false  # why the next one asks for more
var _candles_in := 0.0     # the time from which they speak of candles again


func _init(card: MissionCard) -> void:
	economy = card.economy
	districts = card.districts
	population = card.population
	rooms = card.rooms
	inspectors = card.inspectors
	appeals = card.appeals
	shrine = card.shrine
	frame = card.frame
	said = card.said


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
	elif _candles_in <= clock and _is_crowd():
		_candles_in = clock + S.candles_again
		Voice.say_about(population.priest.body, S.candles_news, shrine.house())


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


## More are out for City Hall than a hand can hold, a yawn is not far, and in the Shrine's house is room for
## more people.
func _is_crowd() -> bool:
	return shrine.is_here() and (inspectors.out.size() >= S.candles_crowd or appeals.clerk != null) \
			and shrine.candles >= Shrine.S.yawn_cost / 2.0 and shrine.candles < Shrine.S.yawn_cost \
			and rooms.layout_of(districts.gift).free_cells() > 0


## What a saved city keeps of this, in the minutes' own (MissionCard).
func to_save() -> Dictionary:
	return {"news": _next, "told_paper": _told_paper, "told_reps": _told_reps, "told_goal": _told_goal, "told_dearer": _told_dearer}


func from_save(saved: Dictionary) -> void:
	_next = saved.get("news", 0)
	_told_paper = saved.get("told_paper", true)
	_told_reps = saved.get("told_reps", population.missionary_count > 0)
	_told_goal = saved.get("told_goal", districts.settled_count() > 0)
	_told_dearer = saved.get("told_dearer", districts.settled_count() > 0)
