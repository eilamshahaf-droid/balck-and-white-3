extends Node
## Plays the trial with a simple bot at high speed and prints how it goes, so the Balance
## Tester can compare the build with the simulation and a change can be judged in minutes.
##
## Run headless:
##   godot --headless --path . res://tests/pace_sim.tscn -- --way=free --minutes=40
## --way=free wins blocks over with homes, --way=take with the Fixer and Reps (the Balance
## Tester's conqueror: a second office before the Fixer, two Fixers, the file buried early).
## --every=5 seconds between its looks at the city. --lift=0.8 the share of inspectors it
## carries off (each once), 0 for a player who ignores them. --seed for another run.
## --first=2 the key building (by number) whose block it wins first, else the smallest.
## --tape=10 the seconds red tape stays on before it pulls that off, 0 to leave it.
## --stage=workers for the second district. There --seals=papers opens the sealed floors with papers
## (what the next inspector wants stays in the drawer), tear by hand, both whichever can be had,
## 0 (the default) leaves them; --open=3 no more than so many.
## --pen=1 leaves the pen in the petitions as soon as it can (Pen), and signs no name by hand from then on.
## --knock=1 knocks on every door behind which somebody is joining (Knocks), once.
## --word=0 the builder never buys a Fixer for the block that wants a word with its office.
## --yawn=0 for one who never uses the Shrine's yawns; else it lets one go where it catches the most.
## --answer=0 for one who lets City Hall's clerks have what they came for; else it pays them.
## It prints a line every two minutes, then the minute of each event (EventLog), the
## longest time with nothing bought, joined or started, and the share of the paperwork the
## inspectors took, and the forms and files it spent some on. It never keeps its hand over a building.

const MAIN := preload("res://scenes/main.tscn")
const DISTRICTS: DistrictSettings = preload("res://data/districts.tres")
const SPEED := 8.0
const REPORT_EVERY := 120.0   # game seconds
const ENOUGH := 3.0           # money a second before it turns to winning blocks
const ENOUGH_MORE := 1.2      # and so much more for each one won
## Where the conqueror puts things in the headquarters, so everything fits (grid 5 x 5).
const HQ_TAKE: Array[Array] = [[&"mail", Vector2i(2, 0)], [&"small_apartment", Vector2i(0, 0)],
		[&"office", Vector2i(3, 3)]]
const HQ_REP := Vector2i(0, 3)
const HQ_SECRET := Vector2i(0, 1)
const FIXERS := 2             # Secret Offices the conqueror wants
const PAPER := 2.0            # paperwork a second before it sends them
const PAPER_MORE := 1.0       # and so much more for each block won
const BURY_AT := 0.55         # exposure at which it buries the file
const ORDERS := 60.0          # dollars it keeps for what the Fixer does
const TURNS_AFTER := 120.0    # seconds all its blocks hold back for a wish until it turns to one it hasn't tried
const LAWN_FIRST := 100        # goes before any size of block
const WISH_WEIGHT := 200.0     # dollars of a wish that put a block off as much as one house more
const HOUSE_WEIGHT := 3        # and of one that asks for a certain house
const FILLERS: Array[StringName] = [&"small_apartment", &"row_apartment", &"mail", &"corner",
		&"normal_apartment", &"laundry", &"office"]
const SHRINE_HOMES := 4

var _main: Node3D
var _districts: Districts
var _economy: Economy
var _rooms: Rooms
var _decrees: Decrees
var _campaigns: Campaigns
var _pull: Pull
var _breaches: Breaches
var _treasury: Treasury
var _faith: Faith
var _inspectors: Inspectors
var _appeals: Appeals
var _plots: Plots
var _tapes: Tapes
var _seals: Seals
var _wishes: Wishes
var _word := true
var _pen := false
var _knock := false   # raps at every house that joins
var _waited := 0.0   # seconds in which every block it goes for held back
var _turned_at := 0.0   # what that came to when it last turned to another block
var _tried: Array[int] = []   # the blocks it went for
var _seal_way := "0"
var _open_most := 100
var _torn := 0
var _answers: Array[int] = [0, 0, 0, 0]   # by Appeals.How
var _losses := 0
var _population: Population
var _events: EventLog
var _way := "free"
var _minutes := 40.0
var _every := 5.0
var _lift := 0.8
var _tape := 10.0
var _answer := true
var _yawn := true
var _yawn_early := false
var _shrine: Shrine
var _yawns: Yawns
var _slept := 0
var _clock := 0.0
var _next_act := 2.0
var _next_report := 0.0
var _last_move := 0.0
var _longest := 0.0
var _longest_at := 0.0
var _paper_made := 0.0
var _paper_taken := 0.0
var _forms := 0
var _aheads := 0   # of these paid before the pull was there
var _favours := 0
var _applied := 0    # for a grant
var _knocks := 0
var _first := -1   # the key building whose block it wins first; -1 for the smallest
var _saving := false   # what it wants next is dearer than what there is
var _judged := {}   # inspectors it has decided about


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=")
		match parts[0]:
			"way": _way = parts[1]
			"minutes": _minutes = float(parts[1])
			"every": _every = float(parts[1])
			"lift": _lift = float(parts[1])
			"tape": _tape = float(parts[1])   # and `--taxi=1`, which the game reads itself (Cabs)
			"seals": _seal_way = parts[1]
			"open": _open_most = int(parts[1])
			"first": _first = int(parts[1])
			"pen": _pen = parts[1] != "0"
			"knock": _knock = parts[1] != "0"
			"word": _word = parts[1] != "0"
			"yawn":
				_yawn = parts[1] != "0"
				_yawn_early = parts[1] == "early"
			"answer": _answer = parts[1] != "0"
			"seed": seed(int(parts[1]))
	_main = MAIN.instantiate()
	add_child(_main)
	_districts = _main.get_node("Districts")
	_economy = _main.get_node("Economy")
	_rooms = _main.get_node("Rooms")
	_decrees = _main.get_node("Decrees")
	_campaigns = _main.get_node("Campaigns")
	_pull = _main.get_node("Pull")
	_breaches = _main.get_node("Breaches")
	_treasury = _main.get_node("Treasury")
	_faith = _main.get_node("Faith")
	_inspectors = _main.get_node("Inspectors")
	_appeals = _main.get_node("Appeals")
	_plots = _main.get_node("Plots")
	_tapes = _main.get_node("Tapes")
	_seals = _main.get_node("Seals")
	_wishes = _main.get_node("Wishes")
	_shrine = _main.get_node("Shrine")
	_yawns = _main.get_node("Yawns")
	_yawns.woke.connect(_moved)
	_wishes.granted.connect(func(block: int) -> void:
		print("PACE %.1f min  granted: %s" % [_clock / 60.0, _wishes.of(block).kind.id])
		_moved())
	_seals.opened.connect(func(_i: int, _s: FloorSeal, torn: bool) -> void:
		_torn += int(torn)
		_moved())
	_plots.built.connect(func(_k: int, _p: int) -> void: _moved())
	_appeals.answered.connect(func(_b: Node3D, how: Appeals.How) -> void: _answers[how] += 1)
	_appeals.lost.connect(func(_b: Node3D, _office: bool) -> void: _losses += 1)
	_population = _main.get_node("Population")
	_events = _main.get_node("EventLog")
	_faith.spent.connect(func(amount: float, use: StringName) -> void:
		if use == &"demand":
			_paper_taken += amount)
	_rooms.placed.connect(func(_i: int, _p: BuildingLayout.Piece) -> void: _moved())
	_campaigns.taken.connect(func(_b: Node3D) -> void: _moved())
	_districts.building_joined.connect(func(_i: int) -> void: _moved())
	_breaches.action_started.connect(func(_b: Node3D, _a: FixerAction) -> void: _moved())
	Engine.time_scale = SPEED
	print("PACE SIM way=%s every=%d lift=%.1f" % [_way, _every, _lift])


func _physics_process(delta: float) -> void:
	_clock += delta
	for building in _districts.converted_buildings():
		_paper_made += _economy.sum_of(_districts.index_of(building)).paperwork * delta
	if not _pull.targets.is_empty() and _pull.targets.all(_wishes.holds_back):
		_waited += delta
	if _clock >= _next_act:
		_next_act += _every
		_act()
	_yawn_step()
	_carry_off()
	_pull_tape()
	if _clock < _next_report:
		return
	_next_report += REPORT_EVERY
	print("PACE %3d min  $%4d %+.1f/s  paperwork %3d %+.1f/s  pull %3d  buildings %2d  joined %d  blocks %d  Reps %d  Fixer %d  exposure %d%%" % [
			roundi(_clock / 60.0), roundi(_treasury.money), _economy.money_rate, roundi(_faith.belief_pool),
			_economy.paperwork_rate, roundi(_economy.points), _districts.converted_buildings().size(),
			_districts.joined_in(_pull.target) if _pull.target >= 0 else 0, _districts.settled_count(),
			_population.missionary_count, _population.agent_count, roundi(_faith.exposure * 100.0)])
	if _clock >= _minutes * 60.0 or _districts.is_won():
		_moved()
		print("PACE SIM END: %d of %d blocks in %.1f minutes; longest wait %d s (at %.1f min); inspectors took %d%% of the paperwork; %d forms, %d ahead, %d files buried; %d rooms taped; appeals paid %d, answered by homes %d, lost %d; %d pieces on plots; %d floors opened with papers, %d torn open; blocks waited %d s for a wish; %d grants, %d favours; %d yawns for %d men; %d knocks" % [
				_districts.settled_count(), StageProfile.now().blocks_to_win, _clock / 60.0, roundi(_longest),
				_longest_at / 60.0, roundi(100.0 * _paper_taken / maxf(_paper_made, 1.0)), _forms, _aheads, _inspectors.buried, _tapes.count,
				_answers[Appeals.How.PAID], _answers[Appeals.How.HOMES], _losses,
				_plots.all.reduce(func(n: int, plot: Plots.Plot) -> int: return n + plot.count(), 0),
				_seals.filed, _torn, roundi(_waited), _applied, _favours, _yawns.count, _slept, _knocks])
		get_tree().quit()


## Something was bought, joined or started.
func _moved() -> void:
	if _clock - _last_move > _longest:
		_longest = _clock - _last_move
		_longest_at = _clock
	_last_move = _clock


## One look at the city: whatever can be done now, one thing after another.
func _act() -> void:
	for index in _rooms.layouts():
		for piece in _rooms.layout_of(index).pieces:
			if not piece.open and _economy.money_rate > piece.kind.upkeep:
				_rooms.reopen(index, piece)
	_saving = false
	if _knock:
		_knock_step()
	_paper_step()
	_seal_step()
	_plot_step()
	_shrine_step()
	while not _saving and (_free_step() if _way == "free" else _take_step()):
		pass


## A knock at every door behind which somebody is joining.
func _knock_step() -> void:
	var knocks: Knocks = _main.get_node("Knocks")
	for block in _districts.block_count():
		_knocks += int(knocks.knock(_campaigns.next_in(block))) + int(knocks.knock(_pull.next_building(block)))


## Paperwork to spare, once the next inspector has his: a form for the next house to come
## over, and a file buried where the exposure stops the Fixer.
func _paper_step() -> void:
	if _answer:
		_appeals.pay()
	if _faith.belief_pool >= Economy.S.paperwork_cap - 1.0:
		_applied += int((_main.get_node("Grants") as Grants).apply())
	var favour: Favour = _main.get_node("Favour")
	if favour.take():   # the first one is on the house
		_favours += int(favour.do_at(favour.offices()[0]))
	for block in _pull.targets:
		_pull.let_sign(block)   # the last name where the Fixer worked waits for the player's word
	var pen: Pen = _main.get_node("Pen")
	if _pen and pen.is_offered():
		pen.is_left = true
	var spare := _faith.belief_pool - _inspectors.demand_cost()
	if _way == "take" and _faith.exposure >= BURY_AT:
		_inspectors.bury()   # one demand short is cheaper than a Fixer who does nothing
	elif pen.is_left:
		pass
	elif _way == "free" and spare >= Pull.S.form_paperwork and _pull.targets.any(
			func(b: int) -> bool: return _pull.fill_form(b)):
		_forms += 1
	elif _way == "free":
		_aheads += int(_pull.targets.any(func(b: int) -> bool: return _pull.sign_ahead(b)))


## A sealed floor opened, in the first house that has one: a room for no money.
func _seal_step() -> void:
	if _seal_way == "0" or _seals.filed + _torn >= _open_most:
		return
	for building in _districts.planned_buildings():
		var i := _districts.index_of(building)
		if _seals.of(i) == null:
			continue
		if _seal_way != "tear" and _faith.belief_pool >= _seals.price() + _inspectors.demand_cost() and _seals.open(i):
			return
		if _seal_way != "papers" and _seals.tear(i):
			return


## What comes in before it turns to winning the next block.
func _enough() -> float:
	return ENOUGH + ENOUGH_MORE * _districts.settled_count()


func _free_step() -> bool:
	if _pull.targets.size() < _pull.most() or _waited - _turned_at >= TURNS_AFTER:
		var smallest := -1
		for key in _districts.keys:
			var block := _districts.block_of(key)
			if _pull.why_not(block) == "" and not _pull.targets.has(block) \
					and (_pull.targets.size() < _pull.most() or not _tried.has(block)) and (smallest < 0 or _wish(block) < _wish(smallest)):
				smallest = block
		if smallest >= 0:
			_pull.aim(smallest)
			_tried.append(smallest)
			_turned_at = _waited
	var hq := _districts.headquarters
	for id: StringName in [&"mail", &"small_apartment", &"office"]:
		if _count_in(hq, id) == 0:
			return _place(hq, id)
	if _word_step():
		return true
	if _saving:
		return false
	if _economy.money_rate < _enough():
		return _earn_step()
	if _wish_step():
		return true
	if _saving:
		return false
	if _pull.target >= 0 and _economy.points_to_be < _whole_price():
		return _home_step()
	return _earn_step()


## How soon it goes for `block`: the smallest first, but one with a lawn when the slip says so.
func _wish(block: int) -> int:
	var lawn := _districts.has_plot(block) and _districts.settled_count() >= DISTRICTS.mission_plot_from
	var first := _districts.settled_count() == 0 and _first >= 0 and block == _districts.block_of(_districts.keys[_first])
	var wish := _wishes.of(block)
	var left := roundi(_wishes.price_of(wish.kind) / WISH_WEIGHT) if wish and not wish.is_true else 0
	if left == 0 and wish and not wish.is_true and wish.kind.sort == WishKind.Sort.HOUSE:
		left = HOUSE_WEIGHT
	return _districts.block_members(block).size() + left - (LAWN_FIRST if lawn or first else 0)


## Whatever a block it goes for wants, once half of its houses are as good as signed.
func _wish_step() -> bool:
	for block in _pull.targets:
		var wish := _wishes.of(block)
		if wish == null or wish.is_true or not _wishes.holds_back(block) \
				and _economy.points_to_be < _pull.price(block) * _wishes.anyway(block):
			continue
		match wish.kind.sort:
			WishKind.Sort.ROOMS:
				if _put(_rooms.settings.kind(wish.kind.room)):
					return true
			WishKind.Sort.FULL_HOUSE:
				if _fill_step():
					return true
			WishKind.Sort.HOUSE:
				if _house_step(wish.kind):
					return true
	return false   # the plot has a step of its own


## A flat on a top floor, or a second shop beside the first; what would take thought it leaves to the Fixer (_word_blocks).
func _house_step(wish: WishKind) -> bool:
	var index := _wishes.rule.nearest(wish)
	if index < 0 or _wishes.rule.gap(wish, index) <= HouseRule.PENDING:
		return false
	var layout := _rooms.layout_of(index)
	var wanted: Array[RoomKind] = []
	match wish.rule:
		WishKind.Rule.VIEW: wanted = [_rooms.settings.kind(wish.room)]
		WishKind.Rule.SHOPS: wanted = _rooms.settings.kinds.filter(func(k: RoomKind) -> bool:
				return k.sort == RoomKind.Sort.SHOP and not layout.pieces.any(func(p: BuildingLayout.Piece) -> bool: return p.kind == k))
	for kind in wanted:
		if _rooms.is_locked(kind):
			continue
		for x in layout.columns:
			var origin := Vector2i(x, 0 if wish.rule == WishKind.Rule.SHOPS else layout.rows - 1 - kind.cells.map(func(c: Vector2i) -> int: return c.y).max())
			var there := layout.touched(kind, origin)
			var is_free := there.is_empty()
			# a shop for another shop would never come to an end
			if there.any(func(p: BuildingLayout.Piece) -> bool: return p.kind.sort == RoomKind.Sort.SHOP):
				continue
			if (_rooms.why_not_stand(index, kind, origin) if is_free else _rooms.why_not_swap(index, kind, origin)) == "":
				if _rooms.is_too_dear(kind):
					_saving = true
					return false
				return _rooms.place(index, kind, origin) if is_free else _rooms.swap(index, kind, origin)
	return false


## A room of `kind` in the first house that has a place for it, or where others stand.
func _put(kind: RoomKind) -> bool:
	if _rooms.is_too_dear(kind):
		_saving = true
		return false
	for building in _districts.planned_buildings():
		if _rooms.place_anywhere(_districts.index_of(building), kind):
			return true
	for building in _districts.planned_buildings():
		var i := _districts.index_of(building)
		for origin in _rooms.swaps(i, kind):
			if _rooms.swap(i, kind, origin):
				return true
	return kind.ground != RoomKind.Ground.ON and _grow()


## One room more in the house with the fewest empty places that anything still fits into.
func _fill_step() -> bool:
	var best := -1
	var what: RoomKind = null
	for building in _districts.planned_buildings():
		var i := _districts.index_of(building)
		var free := _rooms.layout_of(i).free_cells()
		if free == 0 or best >= 0 and free >= _rooms.layout_of(best).free_cells():
			continue
		for id in FILLERS:
			var kind := _rooms.settings.kind(id)
			if not _rooms.is_locked(kind) and _rooms.offers(i, kind) and _rooms.has_place(i, kind) \
					and _rooms.why_not_have(i, kind) == "":
				best = i
				what = kind
				break
	if best < 0:
		return _grow()
	_saving = _rooms.is_too_dear(what)
	return not _saving and _rooms.place_anywhere(best, what)


func _word_blocks() -> Array:
	return _wishes.all.keys().filter(func(block: int) -> bool:
		var kind := _wishes.of(block).kind
		var is_word := kind.sort == WishKind.Sort.WORD or kind.sort == WishKind.Sort.HOUSE and _pull.targets.has(block) \
				and _wishes.holds_back(block) and _economy.points_to_be >= _pull.price(block) * _wishes.anyway(block)
		return is_word and not _wishes.of(block).is_true)


func _wants_fixer() -> bool:
	return _word and not _word_blocks().is_empty() and _count_in(_districts.headquarters, &"secret") == 0


## A Fixer for the block that wants a word, his orders there and then at the offices of the
## blocks it goes for: each quarter of a bar signs a house.
func _word_step() -> bool:
	if _wants_fixer():
		return _place(_districts.headquarters, &"secret")
	if _breaches.targets().size() < _population.agent_count:
		for block: int in _word_blocks() + _pull.targets:
			if _breaches.send(_districts.buildings[_districts.office_of(block)]):
				break
	for office in _breaches.targets():
		for action in _breaches.actions_at(office):
			if not action.loud and _breaches.why_not_act(office, action) == "":
				_breaches.act(office, action)
				break
	return false


func _take_step() -> bool:
	var hq := _districts.headquarters
	for wanted in HQ_TAKE if _count_in(hq, &"secret") == 0 else ([] as Array[Array]):   # later the desk may have made way
		if _count_in(hq, wanted[0]) == 0 and _rooms.layout_of(hq).is_free(wanted[1]):
			if _rooms.place(hq, _rooms.settings.kind(wanted[0]), wanted[1]):
				return true
			return false
	if _economy.money_rate < _enough():
		return _earn_step()
	if _count_in(hq, &"secret") == 0:
		return _fit(hq, &"secret", HQ_SECRET)
	if _count_in(hq, &"rep_center") == 0:
		return _fit(hq, &"rep_center", HQ_REP)
	if _districts.settled_count() > 0 and _economy.paperwork_rate < PAPER + PAPER_MORE * _districts.settled_count():
		var done := _desk_step()
		if done or _saving:
			return done
	_attack()
	var secrets := 0
	for index in _rooms.layouts():
		secrets += _count_in(index, &"secret")
	for building in _districts.converted_buildings():
		var i := _districts.index_of(building)
		if i == hq or not _districts.is_office(i):
			continue
		for id: StringName in [&"mail", &"small_apartment", &"office", &"secret"]:
			if _count_in(i, id) == 0 and (id != &"secret" or secrets < FIXERS) and _rooms.has_place(i, _rooms.settings.kind(id)):
				return _place(i, id)
	return _earn_step()


## The Fixer's and the Reps' rooms at `spot`, or wherever they go; the desk makes way when there is no place.
func _fit(hq: int, id: StringName, spot: Vector2i) -> bool:
	var kind := _rooms.settings.kind(id)
	if not _rooms.has_place(hq, kind):
		for piece in _rooms.layout_of(hq).pieces:
			if piece.kind.id == &"office" or piece.kind.id == &"small_apartment" and _count_in(hq, &"office") == 0:
				_rooms.remove(hq, piece.origin + piece.kind.cells[0])
				return true
		return false
	if _treasury.money < _rooms.money_of(kind):
		_saving = true
		return false
	return _rooms.place(hq, kind, spot if _rooms.why_not_stand(hq, kind, spot) == "" else _rooms.first_place(hq, kind))


## One more office at work, or the home (and mail room) for its people: the Fixer waits for papers.
func _desk_step() -> bool:
	var office := _rooms.settings.kind(&"office")
	for building in _districts.converted_buildings():
		var i := _districts.index_of(building)
		if not _districts.is_office(i) or not _rooms.has_place(i, office):
			continue
		if _count_in(i, &"mail") == 0:
			return _place(i, &"mail")
		if _economy.hands_for(i, office).all() == office.seats():
			return _place(i, &"office")
		if _count_in(i, &"small_apartment") > _count_in(i, &"office"):
			continue   # they are moving in
		if _place(i, &"small_apartment") or _saving:
			return not _saving
	return false


## The next shop where there are hands for it, or the home (and mail room) that brings
## them, in the ordinary building nearest to being done.
func _earn_step() -> bool:
	for building in _districts.planned_buildings():
		var i := _districts.index_of(building)
		if _districts.is_office(i):
			continue
		if _count_in(i, &"mail") == 0:
			return _place(i, &"mail")
		for id: StringName in [&"corner", &"barber"]:
			var shop := _rooms.settings.kind(id)
			if _economy.hands_for(i, shop).all() == shop.seats() and _rooms.has_place(i, shop):
				return _place(i, id)
		if _rooms.has_place(i, _rooms.settings.kind(&"corner")):
			if _place(i, &"row_apartment") or not _saving and _place(i, &"small_apartment"):
				return true
			if _saving:
				return false
	return false


## What the dearer of the blocks being won asks in all: the other gets the rest of the pull.
func _whole_price() -> float:
	return _pull.targets.reduce(func(most: float, block: int) -> float: return maxf(most, _pull.whole_price(block)), 0.0)


## More homes for the pull, wherever they fit: better ones, with their laundry, once a block
## has opened them.
func _home_step() -> bool:
	var better := not _rooms.is_locked(_rooms.settings.kind(&"cozy_apartment"))
	for building in _districts.planned_buildings():
		var i := _districts.index_of(building)
		if better and _rooms.has_place(i, _rooms.settings.kind(&"laundry")) \
				and _count_in(i, &"laundry") == 0:
			if _place(i, &"laundry"):
				return true
			if _saving:
				return false
		if better and _count_in(i, &"laundry") > 0:
			if _place(i, &"cozy_apartment") or not _saving and _place(i, &"normal_apartment"):
				return true
			if _saving:
				return false
		if _place(i, &"small_apartment") or not _saving and _place(i, &"row_apartment"):
			return true
		if _saving:
			return false
	return _grow()


## Every building is full: a floor more on the lowest one that has no seal.
func _grow() -> bool:
	var lowest: Node3D = null
	for building in _districts.converted_buildings():
		if not _decrees.is_done(&"floors", building) and not _decrees.is_sealed(building) and (lowest == null
				or _rows(building) < _rows(lowest)):
			lowest = building
	return lowest != null and _decrees.issue(&"floors", lowest)


func _rows(building: Node3D) -> int:
	return _rooms.layout_of(_districts.index_of(building)).rows


## The Fixer to the nearest office, his actions, and Reps to one he has opened.
func _attack() -> void:
	for key in _districts.keys:
		if _districts.is_key_open(key) and not _districts.is_yours(key):
			_campaigns.send_all(key)
	if _breaches.targets().size() < _population.agent_count:
		for key in _districts.keys:
			var office := _districts.buildings[key]
			if not _breaches.has_fixer(office) and _breaches.send(office):
				break
	for office in _breaches.targets():
		_fix(office)


## The biggest thing the Fixer at `office` can do and still have papers for the inspector.
func _fix(office: Node3D) -> void:
	var fs := _breaches.settings
	var best: FixerAction = null
	for action in _breaches.actions_at(office):
		if _breaches.why_not_act(office, action) != "":
			continue
		if action.loud and _faith.belief_pool < fs.paperwork(action) + _inspectors.demand_cost():
			continue
		if best == null or _breaches.progress(action) > _breaches.progress(best):
			best = action
	if best:
		_breaches.act(office, best)


## Homes and mail rooms go in at the top, so the ground is left for shops. What can't be
## paid for yet is saved for.
func _place(i: int, id: StringName) -> bool:
	var kind := _rooms.settings.kind(id)
	var layout := _rooms.layout_of(i)
	if _rooms.is_locked(kind):
		return false
	var orders := ORDERS if _way == "take" and _population.agent_count > 0 else 0.0
	if _rooms.has_place(i, kind) and (_rooms.is_too_dear(kind) or _treasury.money < _rooms.money_of(kind) + orders):
		_saving = true
		return false
	var rows := layout.storeys()   # the cellar first, for what goes there
	if not _districts.is_office(i) and kind.ground != RoomKind.Ground.ON:
		rows.reverse()
		rows.pop_back()
	for y: int in rows:
		for x in layout.columns:
			if _rooms.place(i, kind, Vector2i(x, y)):
				return true
	return false


func _count_in(i: int, id: StringName) -> int:
	return _rooms.layout_of(i).pieces.filter(
			func(p: BuildingLayout.Piece) -> bool: return p.kind.id == id).size()


## A piece more on a plot of its own that enough people would visit, as soon as there is money:
## a park and a school for the builder, a health centre and a school for the conqueror. For the
## first piece on a new plot it saves.
func _plot_step() -> void:
	if _way == "free" and _wants_fixer():
		return
	var first := &"park" if _way == "free" else &"health"
	for k in _plots.all.size():
		var kind := _plots.all[k].kind
		for id: StringName in [first, &"school"]:
			if kind == null and _plots.where_is(_plots.settings.kind(id)) < 0:
				kind = _plots.settings.kind(id)
		if kind and _plots.gain_to_be(k, kind) >= _plots.step_of(kind) * 0.5:
			_plots.build(k, _plots.free_place(k), kind)
			_saving = _saving or _plots.asks(k)


## Homes in the house with the Shrine, for the candles: one as soon as it is there, the others once
## enough comes in (with --yawn=early at once, which costs a builder six to eight minutes).
func _shrine_step() -> void:
	if not _yawn or not _shrine.is_here():
		return
	var gift := _districts.gift
	var most := SHRINE_HOMES if _yawn_early or _economy.money_rate >= _enough() else 1
	while _count_in(gift, &"small_apartment") < most:
		if not _place(gift, &"mail" if _count_in(gift, &"mail") == 0 else &"small_apartment"):
			return


## A yawn over whoever out there has the most round him: two of them, or one near the end of his way
## while there is another yawn after this one.
func _yawn_step() -> void:
	if not _yawn or _shrine.yawns() < 1 or _yawns.state != Yawns.State.NONE:
		return
	var men := _inspectors.out.filter(func(who: Inspector) -> bool: return who.is_walking())
	if _appeals.clerk and not _answer:
		men.append(_appeals.clerk)
	var best := Vector3.ZERO
	var most := 0
	for who: Inspector in men:
		var near := men.filter(func(other: Inspector) -> bool:
			return other.global_position.distance_to(who.global_position) <= Yawns.S.reach).size()
		if near > most:
			best = who.global_position
			most = near
	if (most >= 2 or most == 1 and _shrine.yawns() > 1) and _yawns.take():
		_yawns.at = best
		_yawns.cast()
		_slept += most


func _pull_tape() -> void:
	for index: int in _tapes.on.keys():
		if _tape > 0.0 and _tapes.on[index].piece.taped < Tapes.I.tape_seconds - _tape:
			_tapes.pull(index)


## The hand's stand-in: so many of the inspectors are carried off once, when half way.
func _carry_off() -> void:
	for inspector in _inspectors.out:
		if _judged.has(inspector) or inspector.age < 10.0 or not inspector.is_walking():
			continue
		_judged[inspector] = true
		if randf() < _lift:
			inspector.lie_down(_inspectors.I.patience_seconds)
