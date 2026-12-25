extends Node
## Checks the trial's rules (docs/GDD.md and the Designer's trial brief, whose rule numbers
## are used here) in the real main scene: the small map, rooms and where they go, who lives
## and works in them, the pull that frees a block, buildings signing over, the Fixer and
## Reps taking an office, inspectors, upkeep that closes rooms, the holiday pay, and that
## the screens say what is missing. The systems are driven by hand, so it takes seconds.
##
## Run headless:
##   godot --headless --fixed-fps 60 --path . res://tests/cult_test.tscn
## Prints one line per check and exits with code 1 if any failed.

const MAIN := preload("res://scenes/main.tscn")
const STEP := 0.25
const PLENTY := 100000.0
const UI_SETTINGS: UiSettings = preload("res://data/ui.tres")

var _main: Node3D
var _districts: Districts
var _rooms: Rooms
var _economy: Economy
var _treasury: Treasury
var _faith: Faith
var _campaigns: Campaigns
var _pull: Pull
var _breaches: Breaches
var _training: Training
var _inspectors: Inspectors
var _population: Population
var _menus: BuildingMenus
var _appeals: Appeals
var _decrees: Decrees
var _hq := -1
var _failures := 0


func _ready() -> void:
	await _open()
	_test_map()
	_test_start()
	_test_rooms_fit()
	_test_residents()
	_test_workers()
	_test_refund()
	_test_cellar()
	_test_floors()
	await _open()
	_test_swap()
	_test_pencil()
	_test_tenants()
	_test_signs()
	await _open()
	_test_signing()
	await _open()
	_test_pull()
	await _open()
	_test_two_blocks()
	await _open()
	_test_plans()
	await _open()
	_test_knock()
	await _open()
	_test_form()
	await _open()
	_test_ahead()
	await _open()
	await _test_taking()
	await _open()
	await _test_inspectors()
	await _open()
	await _test_surprise()
	await _open()
	await _test_house_tag()
	await _open()
	await _test_tape()
	await _open()
	_test_near_cards()
	await _open()
	await _test_taxi()
	await _open()
	_test_jobs_sign()
	await _open()
	_test_full_house()
	await _open()
	_test_upkeep()
	await _open()
	_test_holiday_pay()
	await _open()
	_test_grant()
	await _open()
	await _test_favour()
	await _open()
	_test_level_two()
	_test_tags()
	await _test_screens()
	await _open()
	await _test_appeal_taken()
	await _open()
	_test_appeal_free()
	await _open()
	_test_kept_price()
	await _open()
	await _test_wishes()
	await _open()
	await _test_word()
	await _open()
	await _test_last_name()
	await _open()
	await _test_street()
	await _open()
	await _test_edicts()
	_test_link()
	await _open()
	_test_plots()
	await _open()
	await _test_end()
	print("CULT TEST: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


## A new city, its systems standing still until a check moves them.
func _open() -> void:
	if _main:
		_main.free()
	_main = MAIN.instantiate()
	add_child(_main)
	_districts = _main.get_node("Districts")
	_rooms = _main.get_node("Rooms")
	_economy = _main.get_node("Economy")
	_treasury = _main.get_node("Treasury")
	_faith = _main.get_node("Faith")
	_campaigns = _main.get_node("Campaigns")
	_pull = _main.get_node("Pull")
	_breaches = _main.get_node("Breaches")
	_training = _main.get_node("Training")
	_inspectors = _main.get_node("Inspectors")
	_population = _main.get_node("Population")
	_menus = _main.get_node("BuildingMenus")
	_decrees = _main.get_node("Decrees")
	_appeals = _main.get_node("Appeals")
	for system: Node in [_rooms, _economy, _campaigns, _pull, _breaches, _training, _inspectors, _appeals,
			_main.get_node("Plots")]:
		system.set_physics_process(false)
	await _frames(10)
	_hq = _districts.headquarters


# --- The place ---

func _test_map() -> void:
	print("The map")
	_check(_districts.block_count() == 8 and _districts.keys.size() == 7,
			"your block and seven closed ones")
	var fits := true
	for block in _districts.block_count():
		fits = fits and _districts.block_members(block).size() in range(5, 9)
	_check(fits, "five to eight buildings in each block")
	var hq := _rooms.layout_of(_hq)
	_check(hq.columns == 5 and hq.rows == 5 and hq.stairs == PackedInt32Array([4, 4, 4, 4, 4]),
			"the headquarters is 5 by 5 with its stairs where the brief says")
	var reachable := 0
	for key in _districts.keys:
		reachable += int(_districts.borders_open(_districts.block_of(key)))
	_check(reachable == 3, "three closed blocks can be chosen from the start")
	var held := {}
	for key in _districts.keys:
		held[_districts.held_at(key)] = true
	_check(held.size() == 6 and held.has(&"") and held.has(Districts.ENVELOPE), "four offices hold a kind of room each, one the envelope")


func _test_start() -> void:
	print("The start (18)")
	_check(_treasury.money >= 700.0 and _treasury.money < 702.0 and is_equal_approx(_faith.belief_pool, 100.0),
			"$700 and 100 paperwork")
	_run(_economy, 1.0)
	_check(is_equal_approx(_economy.money_rate, 1.5) and _economy.is_paying(), "the headquarters pays $1.5 a second")
	_treasury.money = 999.9
	_faith.belief_pool = 100.0
	_run(_economy, 10.0)
	_check(is_equal_approx(_treasury.money, 1000.0), "no more than $1000 is kept")
	var twice := 0
	var names := {}
	for building in _districts.buildings:
		var who := _population.head_of(building)
		twice += int(who != null and names.has(who.first_name))
		names[who.first_name if who else ""] = true
	_check(twice == 0, "no two who sign in the district have the same first name (%d)" % twice)


func _test_rooms_fit() -> void:
	print("Rooms and where they go")
	_rich()
	var plain := _plain_building()
	_check(_why(_hq, &"corner", Vector2i(0, 0)) != "", "no shop in the headquarters")
	_check(_why(plain, &"office", Vector2i(0, 1)) == "not your building", "no room in a building that isn't yours")
	_districts.take(plain)
	_check(_why(plain, &"office", Vector2i(0, 1)) != "", "no office in an ordinary building")
	_check(_why(plain, &"corner", Vector2i(0, 1)) == "must be on the ground floor", "shops on the ground floor only")
	_check(_why(plain, &"corner", Vector2i(0, 0)) == "", "a shop fits on the ground floor")
	_check(_why(_hq, &"office", Vector2i(0, 0)) == "not on the ground floor", "offices off the ground floor")
	_check(_why(_hq, &"small_apartment", Vector2i(3, 0)) == "does not fit there", "nothing fits over the stairs")
	_check(is_zero_approx(_rooms.paperwork_of(_kind(&"office"))), "the first office costs no paperwork")
	_check(_rooms.place(_hq, _kind(&"office"), Vector2i(3, 1)), "the office is fitted in")
	_check(is_equal_approx(_rooms.paperwork_of(_kind(&"office")), 50.0), "the next one costs 50")
	_check(not _rooms.place(_hq, _kind(&"mail"), Vector2i(3, 2)), "two rooms never share a place")


func _test_residents() -> void:
	print("Residents (1, 2, 4)")
	var sum := _economy.sum_of(_hq)
	_rooms.place(_hq, _kind(&"row_apartment"), Vector2i(0, 1))
	_run(_economy, 30.0)
	sum = _economy.sum_of(_hq)
	_check(sum.plain == 2 * (25 - 5 - 2 - 3), "two people in every place with no room")
	_check(sum.residents == 1 and is_equal_approx(_economy.points, 5.0), "a home half moved in gives half its pull")
	_run(_economy, 31.0)
	sum = _economy.sum_of(_hq)
	_check(sum.residents == 2 and is_equal_approx(_economy.points, 10.0), "full after a minute, half without a mail room")
	_check(_economy.lacks.lack_of(_hq) == Economy.Lack.NEEDS, "its sign says a mail room is missing")
	_rooms.place(_hq, _kind(&"mail"), Vector2i(0, 0))
	_run(_economy, 1.0)
	_check(_economy.sum_of(_hq).residents == 4 and is_equal_approx(_economy.points, 20.0), "all of it with one")
	_rooms.place(_hq, _kind(&"small_apartment"), Vector2i(1, 0))
	_rooms.remove(_hq, Vector2i(0, 0))
	_run(_economy, 61.0)
	_check(_economy.sum_of(_hq).residents == 2 + 1, "a small home keeps one of its two")
	_rooms.place(_hq, _kind(&"mail"), Vector2i(0, 0))
	_run(_economy, 1.0)


func _test_workers() -> void:
	print("Workers (5)")
	_check(is_equal_approx(_economy.sum_of(_hq).paperwork, 2.0), "an office with two workers makes 2 a second")
	var plain := _districts.converted_buildings().filter(
			func(b: Node3D) -> bool: return not _districts.is_base(b))[0] as Node3D
	var i := _districts.index_of(plain)
	_rooms.place(i, _kind(&"mail"), _upstairs(i, _kind(&"mail")))
	_rooms.place_anywhere(i, _kind(&"barber"))
	_run(_economy, 1.0)
	_check(is_zero_approx(_economy.sum_of(i).money), "a shop nobody works in brings nothing")
	_check(_economy.lacks.lack_of(i) == Economy.Lack.WORKERS, "its sign says workers are missing")
	_rooms.place(i, _kind(&"small_apartment"), _upstairs(i, _kind(&"small_apartment")))
	_run(_economy, 61.0)
	_check(is_equal_approx(_economy.sum_of(i).money, 0.9), "with two of its four workers it brings half")
	_rooms.place_anywhere(i, _kind(&"corner"))
	_run(_economy, 1.0)
	var works := func(id: StringName) -> int: return _rooms.layout_of(i).pieces.filter(func(p: BuildingLayout.Piece) -> bool:
		return p.kind.id == id)[0].working
	_check(works.call(&"corner") == 1 and works.call(&"barber") == 1, "the cheaper shop earns more a worker, but leaves the barber his last one")
	_check(is_equal_approx(_economy.plan(i).money, _economy.sum_of(i).money), "and the planner counts the same way")
	_check(_economy.words.gain_line(i, _kind(&"mail")) == "", "one mail room is enough for a house")
	var post: BuildingLayout.Piece = _rooms.layout_of(i).pieces.filter(func(p: BuildingLayout.Piece) -> bool:
		return p.kind.id == &"mail")[0]
	post.open = false
	_run(_economy, 1.0)
	_check(_economy.words.gain_line(i, _kind(&"mail")).begins_with("+1{person}"), "where a home waits for post the card says who would come")
	post.open = true
	_run(_economy, 1.0)
	_economy.money_rate = 1.1
	_check(_economy.leaves_little(i, _kind(&"mail")), "a room that would leave under a dollar a second is marked")
	_check(not _economy.leaves_little(i, _kind(&"small_apartment")), "a home costs nothing to run and isn't")
	_check(is_equal_approx(_economy.paperwork_after(_hq, _kind(&"secret")), 1.0), "and what paperwork would be left")
	_check(_economy.plan(i, _kind(&"row_apartment")).working == 6, "the plan says what one home more would do")
	_test_names(i)


## Who the pegs in building `i` are: one small home, a shop with two of them in it.
func _test_names(i: int) -> void:
	var names := PeopleNames.new(Control.new())
	names.rooms = _rooms
	names.population = _population
	names.begin(i)
	var home: BuildingLayout.Piece = null
	var shop: BuildingLayout.Piece = null
	for piece in _rooms.layout_of(i).pieces:
		home = piece if piece.kind.id == &"small_apartment" else home
		shop = piece if piece.working > 0 else shop
	var head := names.who_is(home, 0)
	_check(head.name == _population.head_of(_districts.buildings[i]).full_name(), "whoever signed for a house lives in its first home")
	_check(head.at_house and head.line == shop.kind.job and names.who_is(shop, 0).name == head.name, "and works in the shop there")
	_check(names.who_is(null, 3).line == PeopleNames.S.no_room and names.who_is(null, 3).name == names.who_is(null, 3).name,
			"on a crate somebody waits for a room")
	names._on.free()


func _test_refund() -> void:
	print("Taking a room out (3)")
	_rich()
	_treasury.money = 500.0
	var spot := _rooms.first_place(_hq, _kind(&"small_apartment"))
	_rooms.place(_hq, _kind(&"small_apartment"), spot)
	_rooms.remove(_hq, spot)
	_check(is_equal_approx(_treasury.money, 500.0), "at once: all of it back")
	_rooms.place(_hq, _kind(&"small_apartment"), spot)
	_rooms._physics_process(31.0)
	_rooms.remove(_hq, spot)
	_check(is_equal_approx(_treasury.money, 450.0), "later: half of it")


func _test_cellar() -> void:
	print("The cellar (after 0.18.0)")
	_rich()
	var layout := _rooms.layout_of(_hq)
	var had := layout.free_cells()
	var secret := _kind(&"secret")
	_check(_why(_hq, &"small_apartment", Vector2i(0, -2)).contains(_rooms.settings.cellar_refusal), "nobody lives in the cellar")
	_check(not layout.fits(secret, Vector2i(0, -1)), "no room goes through the street")
	var plain := _rooms.layout_of(_plain_building())
	_check(plain.cellar == 0 and not plain.fits(secret, Vector2i(0, -2)), "only the headquarters has one")
	_rooms._built[&"secret"] = true
	for id: StringName in _rooms.settings.cellar_chalk:
		_check(_rooms.place(_hq, _kind(id), _rooms.settings.cellar_chalk[id]), "%s goes where its chalk is" % id)
	_check(layout.free_cells() == had, "and the house over it is as empty as before")
	_check(_rooms.first_place(_hq, _kind(&"rep_center")).y >= 0, "a second Rep Center goes upstairs")


func _test_swap() -> void:
	var i := _plain_building()
	_districts.take(i)
	_rich()
	_free(0)
	var flat := _kind(&"small_apartment")
	var better := _kind(&"normal_apartment")
	var spot := _upstairs(i, better)
	_rooms.place(i, flat, spot)
	var old := _rooms.layout_of(i).piece_at(spot)
	_check(old != null, "an old flat stands")
	old.age = 100.0
	old.moved_in = 1.0
	_check(not _rooms.place(i, better, spot), "a room is never placed over another")
	_check(_rooms.why_not_swap(i, flat, spot) != "", "nor swapped for the same")
	_treasury.money = better.money - flat.money / 2.0
	_check(_rooms.swap(i, better, spot), "a swap asks for the price less half of the old one")
	_check(is_zero_approx(_treasury.money) and not _rooms.layout_of(i).pieces.has(old), "and that is paid")
	_check(_rooms.undo_left(i) > 0.0 and _rooms.undo(i), "it can be undone")
	_check(is_equal_approx(_treasury.money, better.money - flat.money / 2.0)
			and _rooms.layout_of(i).piece_at(spot) == old and old.moved_in == 1.0, "and all is as it was")
	_check(not _rooms.undo(i), "once")
	_rooms.swap(i, better, spot)
	_rooms._physics_process(31.0)
	_check(_rooms.undo_left(i) == 0.0, "for half a minute")
	_rich()
	_rooms._built[&"secret"] = true   # it opens the Rep Center
	_rooms.place(_hq, _kind(&"rep_center"), Vector2i(0, 2))
	var center := _rooms.layout_of(_hq).piece_at(Vector2i(0, 2))
	_run(_training, 60.0)
	_check(not center.units.is_empty() and _rooms.why_not_swap(_hq, _kind(&"office"), Vector2i(0, 2)) != "",
			"a room whose Reps are out stays")
	_rooms.remove(_hq, Vector2i(0, 2))
	_check(_population.missionary_count == 0, "taken out, its Reps go")
	_rooms.undo(_hq)
	_check(_population.missionary_count == center.kind.reps, "undone, they are back")


## A room there is no money for is pencilled in and built by itself when there is.
func _test_pencil() -> void:
	var pencil: Pencil = _main.get_node("Pencil")
	pencil.set_physics_process(false)
	var i := _plain_building()
	_districts.take(i)
	_rich()
	_treasury.money = 60.0
	var flat := _kind(&"small_apartment")
	var mail := _kind(&"mail")
	var spot := _rooms.first_place(i, flat)
	_check(not _rooms.place(i, flat, spot), "sixty dollars don't pay a flat")
	_check(not pencil.has_drawn, "the cards still say how")
	var empty := _plain_building()
	_districts.take(empty)
	var was_fitted := _economy.fitted
	_economy.fitted = true
	_check(_economy.next_to_plan() < 0, "without money no house calls PLAN US")
	var first := pencil.draw(i, flat, spot)
	_check(pencil.has_drawn, "and know that it was done once")
	_check(first != null and _treasury.money == 60.0, "it is pencilled in for nothing")
	_check(not _rooms.layout_of(i).is_free(spot) and _rooms.first_place(i, flat) != spot, "and takes its places")
	_check(_economy.next_to_plan() == empty, "but once something is drawn the next one does: drawing is free")
	_economy.fitted = was_fitted
	_check(pencil.draw(i, flat, spot) == null, "nothing goes over a drawing")
	var second := pencil.draw(i, mail, _rooms.first_place(i, mail))
	pencil._physics_process(5.0)
	_check(pencil.line.size() == 2 and _rooms.layout_of(i).piece_at(spot) == null, "nothing is built before it is paid")
	_check(pencil.next().drawing == first and not pencil.put_next(first), "the first one drawn stays the next")
	_treasury.money = 95.0
	pencil._physics_process(5.0)
	_check(pencil.line.size() == 2, "and nothing goes past it")
	_check(pencil.put_next(second) and pencil.next().drawing == second, "a click on another ticket makes that the next")
	pencil.in_hand = mail
	pencil._physics_process(5.0)
	_check(pencil.line.size() == 2, "nor anything for a moment after a room was taken in the hand")
	_check(pencil.waits_for_hand(pencil.line[1]) == 5 and pencil.waits_for_hand(pencil.line[0]) == 0, "and the one it waits with says so")
	_check(pencil.put_next(second), "a click on that one doesn't wait any longer")
	pencil._physics_process(1.0)
	pencil.in_hand = null
	_check(_rooms.layout_of(i).has_open(&"mail") and is_equal_approx(_treasury.money, 95.0 - mail.money)
			and pencil.place_of(second) < 0 and pencil.next().drawing == first, "then it is built, and the first is next again")
	pencil._physics_process(5.0)
	_check(pencil.line.size() == 1, "the next waits for its own")
	_treasury.money = flat.money + mail.money
	_check(_rooms.place_anywhere(i, _kind(&"mail")), "buying by hand goes on")
	pencil.rub_out(first)
	_check(pencil.line.is_empty() and _rooms.layout_of(i).is_free(spot), "a drawing is taken away for nothing")
	_check(pencil.why_not(i, _kind(&"secret"), Vector2i.ZERO) != "", "a locked room can't be drawn")
	_treasury.money = 0.0
	var asked: int = range(_districts.buildings.size()).filter(_districts.asks)[0]
	_check(pencil.draw(asked, flat, _rooms.first_place(asked, flat)) != null, "a house that asks can be planned in pencil")
	_districts.lose(asked)
	_check(pencil.line.is_empty() and _rooms.layout_of(asked).drawings.is_empty(), "taken back it loses its drawings")


func _test_tenants() -> void:
	_rich()
	for i: int in StageProfile.now().tenants:
		var who := StageProfile.now().tenants[i]
		var kind := _kind(who.kind)
		var layout := _rooms.layout_of(i)
		_check(layout.stands_right(kind, who.at) and kind.cells.all(func(c: Vector2i) -> bool:
			return layout.is_place(who.at + c)), "there is place for them")
		_districts.take(i)
		var cell := who.at + kind.cells[0]
		var there := layout.piece_at(cell)
		_check(there != null and there.tenant and there.kind == kind and there.is_full(),
				"%s in building %d was there before you" % [kind.title, i])
		_check(not _rooms.remove(i, cell) and _rooms.why_not_leave(i, there) == who.words, "and stays")
		_check(_economy.lacks.lack_of(i) == Economy.Lack.ROOMS, "their house is still to be planned")
		_check(_economy.sum_of(i).upkeep == 0.0 and _economy.plan(i).upkeep == 0.0, "and costs nothing before that")
		_check(_economy.plan(i, _kind(&"small_apartment")).upkeep == kind.upkeep, "but it does with your first room")


## A browser has only the fonts the game brings: every sign on the screen must be in them.
func _test_signs() -> void:
	print("Signs")
	var theme: Theme = load("res://data/ui_theme.tres")
	var fonts: Array[Font] = [theme.default_font]
	for type in theme.get_font_type_list():
		for named in theme.get_font_list(type):
			fonts.append(theme.get_font(named, type))
	var quoted := RegEx.create_from_string("\"[^\"]*[^ -~][^\"]*\"")
	var lacking := {}
	for path in _files("res://data", "tres") + _files("res://scripts", "gd"):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			for found in quoted.search_all(line if not line.strip_edges().begins_with("#") else ""):
				for letter in found.get_string():
					var code := letter.unicode_at(0)
					if code > 126 and fonts.any(func(f: Font) -> bool: return not f.has_char(code)):
						lacking[letter] = path
	_check(lacking.is_empty(), "every sign is in every font of ours; not so: %s" % [lacking])


## Every file under `folder` that ends in `ending`.
func _files(folder: String, ending: String) -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() == ending:
			out.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		out.append_array(_files(folder.path_join(inner), ending))
	return out


func _test_floors() -> void:
	print("Floors (11)")
	_treasury.money = 1000.0
	_faith.belief_pool = 200.0
	var building := _districts.start_building()
	var rows := _rooms.layout_of(_hq).rows
	_check(_decrees.issue(&"floors", building) and _rooms.layout_of(_hq).rows == rows + 1,
			"one floor more, one row more")
	_check(is_equal_approx(_treasury.money, 850.0) and is_equal_approx(_faith.belief_pool, 180.0), "for $150 and 20 paperwork")
	_check(is_equal_approx(_decrees.money_cost(&"floors", building), 225.0), "the next costs half as much again")


# --- The two ways ---

func _test_signing() -> void:
	print("Signing over (1, 9, 13)")
	var block := _districts.block_of(_hq)
	_run(_campaigns, STEP)
	var first := _campaigns.next_in(block)
	var nearest := true
	for i in _districts.block_members(block):
		nearest = nearest and (_districts.is_yours(i) or _far(i, _hq) >= _far(first, _hq))
	_check(first >= 0 and nearest, "the nearest building signs first")
	var whole := 3.0 * _districts.places_of(first)
	_check(is_equal_approx(_campaigns.seconds_for(first), whole), "three seconds for every place")
	_run(_campaigns, whole - 1.0)
	_check(not _districts.is_yours(first), "not before its time")
	_run(_campaigns, 2.0)
	_check(_districts.is_yours(first), "and then it is yours")
	var second := _campaigns.next_in(block)
	var other := -1
	for i in _districts.block_members(block):
		if not _districts.is_yours(i) and i != second:
			other = i
	_check(_campaigns.put_first(other) and _campaigns.next_in(block) == other, "the player can put another first")
	_check(_campaigns.why_not_sign(_districts.keys[0]) != "", "a closed block's building doesn't sign")


## A click on the house that joins is a knock: a fifth of what is left is gone, once.
func _test_knock() -> void:
	print("The knock")
	var knocks: Knocks = _main.get_node("Knocks")
	var hand: GodHand = _main.get_node("GodHand")
	var tools: HandTools = _main.get_node("HandTools")
	var spared: Array[float] = []
	knocks.answered.connect(func(_building: Node3D, seconds: float) -> void: spared.append(seconds))
	var own := _districts.block_of(_hq)
	_run(_campaigns, STEP)
	var next := _campaigns.next_in(own)
	var door := _districts.buildings[next]
	var left := _campaigns.seconds_left(next)
	hand.pointed_part = door
	_check(is_equal_approx(_campaigns.seconds_left(next), left), "a hand that only rests there helps no neighbour")
	hand.pointed_part = null
	_check(is_equal_approx(knocks.seconds_after(next), left * 0.8), "the button promises what is left then")
	tools._on_building_clicked({"collider": door}, Vector2.ZERO)
	_check(is_equal_approx(_campaigns.seconds_left(next), left * 0.8) and not tools.is_open() and spared.size() == 1,
			"a click knocks: a fifth of the time is gone")
	_check(not knocks.can(next) and not knocks.knock(next), "once for each house")
	_check(knocks.to_save() == [next], "it is saved")
	for i in _districts.block_members(own):
		if i != next and not _districts.is_yours(i):
			_check(not knocks.can(i), "nobody answers where nobody is joining")
			break
	var block := _districts.block_of(_districts.keys[0])
	_pull.aim(block)
	var first := _pull.next_building()
	_economy.points = 10.0
	_check(not knocks.can(first), "nor in a petition the pull isn't enough for")
	_economy.points = 40.0
	_run(_pull, 10.0)
	_check(knocks.can(first) and knocks.knock(first) and is_equal_approx(spared[-1], 8.0)
			and absf(knocks.seconds_left(first) - 32.0) < 0.2, "where it is, they hurry too")
	_run(_pull, 32.5)
	_check(_districts.is_joined(first) and not knocks.to_save().has(first), "and he has joined")


func _test_pull() -> void:
	print("Freeing a block (6, 12, 16)")
	var block := _districts.block_of(_districts.keys[0])
	_check(_pull.why_not(block) == "" and _pull.aim(block), "a block next to yours can be chosen")
	_economy.points = 39.0
	_run(_pull, 60.0)
	_check(_districts.joined_in(block) == 0, "39 points move nobody")
	_economy.points = 40.0
	_check(is_equal_approx(_pull.join_seconds(), 50.0), "at 40 a building takes 50 seconds")
	_run(_pull, 49.0)
	_check(_districts.joined_in(block) == 0, "nobody joins before that")
	_run(_pull, 2.0)
	_check(_districts.joined_in(block) == 1, "and then the first does")
	_run(_pull, 100.0)
	_check(_districts.joined_in(block) == 1, "the second asks for 80")
	_check(_breaches.why_not(_districts.buildings[_districts.keys[0]]) == Breaches.NO_FIXER,
			"the Fixer may go there too, once there is one")
	_economy.points = 560.0
	_check(is_equal_approx(_pull.join_seconds(), 25.0), "with twice the pull it takes 25 seconds")
	var others := _districts.block_members(block).size() - 1
	_run(_pull, 25.0 * (others - 1) + 2.0)
	_check(_districts.joined_in(block) == others and not _districts.is_joined(_districts.keys[0]), "the office comes last")
	_check(_ids(_districts.buildings[_districts.keys[0]]) == [&"form", &"win", &"hire"],
			"the office asks whether you know a man")
	_run(_pull, 26.0)
	_check(_districts.state_of(block) == Districts.State.FREE and _pull.target < 0, "all of them: the block is free")
	var asking: Array = _asking(block)
	_check(asking.size() == 1 and not _districts.is_yours(asking[0]) and not _districts.is_key(asking[0]),
			"one house of it asks the player to do its rooms")
	_check(_ids(_districts.buildings[asking[0]]) == [&"rooms", &"floors"], "and can be planned like his own")
	_rich()
	var pull := _economy.points_to_be
	_check(_rooms.place_anywhere(asking[0], _kind(&"small_apartment"))
			and _rooms.place_anywhere(asking[0], _kind(&"mail")), "rooms fit in it")
	_run(_economy, 1.0)
	_check(_economy.points_to_be > pull, "and its homes pull for you")
	_check(is_equal_approx(_pull.price(), 55.0), "the next block asks 15 more a building")
	_check(_menus.items(_districts.buildings[_districts.keys[0]]).is_empty(), "a free block has nothing to run")


## From the second settled block on the homes pull at two at once.
func _test_two_blocks() -> void:
	print("Two blocks at once")
	var a := _districts.block_of(_districts.keys[2])
	var b := _districts.block_of(_districts.keys[3])   # this one has a plot: its houses ask less
	var third := _districts.block_of(_districts.keys[6])
	_free(0)
	_pull.aim(a)
	var second := _districts.block_of(_districts.keys[1])
	_check(_pull.most() == 1 and _pull.aim(second) and _pull.targets == [second], "with one block settled the first one waits")
	_free(1)
	_check(_pull.aim(a) and _pull.aim(b) and _pull.targets.size() == 2, "with two settled both can be won")
	var each := _pull.price()
	_economy.points = each * 2.0
	_check(_pull.share_of(a) == each and _pull.share_of(b) == each, "half each while that is enough for both")
	_run(_pull, 51.0)
	_check(_districts.joined_in(a) == 1 and _districts.joined_in(b) == 1, "and one house of each joins")
	_check(_pull.share_of(a) + _pull.share_of(b) == each * 2.0 and not (_pull.is_pulling(a) and _pull.is_pulling(b)),
			"then all of it goes to one of them")
	for n in 2:
		_districts.join(_pull.next_building(b))
	_check(_pull.target == a and _pull.is_waiting(b), "the one whose next house it can reach")
	_economy.points = each * 3.0
	_check(_pull.target == b and _pull.is_pulling(b) and _pull.is_waiting(a), "and if it can reach both, the one nearer its end")
	_faith.belief_pool = 200.0
	_check(not _pull.fill_form(a) and _pull.fill_form(b) and _pull.is_signing(b) and not _pull.is_signing(a), "the form is for that one")
	_run(_pull, 1.0)
	_check(_districts.joined_in(b) == 4, "and its next house joins")
	var saved := _pull.to_save()
	_pull.from_save(saved)
	_check(_pull.targets.size() == 2, "a city filed with both has both")
	_check(_pull.leaves_for(third) == a and _pull.aim(third) and _pull.targets == [b, third], "a third takes the place of the farther one")
	var inspector := _inspectors.send_to(_districts.start_building())
	inspector.arrived = true
	_economy.points = 2000.0
	_run(_pull, 60.0)
	_check(_districts.joined_in(b) == 4 and _districts.joined_in(third) == 0, "an inspector who looks around stops both")
	_pull.from_save({"target": b, "done": {}, "form": false})
	_check(_pull.targets == [b], "and one from before there could be two comes back")


## An empty house can have the plan of another, and the builders put it up.
func _test_plans() -> void:
	print("Like one of these?")
	var pencil: Pencil = _main.get_node("Pencil")
	pencil.set_physics_process(false)
	var alike: Array[int] = []
	for k in [0, 1, 2, 3]:
		_free(k)
	for i in _districts.buildings.size():
		var layout := _rooms.layout_of(i)
		if layout.columns == 4 and layout.rows == 4 and not _districts.is_office(i) and not StageProfile.now().tenants.has(i):
			_districts.take(i)
			alike.append(i)
	var from := alike[0]
	var to: int = alike.filter(func(i: int) -> bool: return _rooms.layout_of(i).stairs != _rooms.layout_of(from).stairs)[0]
	_check(HousePlan.all_for(to, _rooms, _economy).is_empty(), "no house is planned yet")
	_rich()
	_rooms.place(from, _kind(&"mail"), Vector2i(0, 3))
	_check(HousePlan.all_for(to, _rooms, _economy).is_empty(), "one with hardly a room in it is no plan")
	for id: StringName in [&"corner", &"mail"]:
		for x in 4:
			_rooms.place(from, _kind(id), Vector2i(x, 0 if id == &"corner" else 3))
	for y: int in [1, 2]:
		_rooms.place(from, _kind(&"row_apartment"), Vector2i(0, y))
	var plans := HousePlan.all_for(to, _rooms, _economy)
	_check(plans.size() == 1 and plans[0].source == from, "a house that is the best at everything is there once")
	var plan := plans[0]
	_check(plan.to_build().size() + plan.blocked.size() == _rooms.layout_of(from).pieces.size() and plan.blocked.size() == 1
			and plan.crossed() == [Vector2i(2, 1)] and _rooms.layout_of(to).is_stairs(Vector2i(2, 1)),
			"the stairs are in the way of one room, the others found a place beside them")
	_check(plan.to_build()[0].kind.id == &"mail", "what homes need goes up first")
	_rooms.place(to, _kind(&"mail"), Vector2i(0, 3))
	var rest := HousePlan.all_for(to, _rooms, _economy)[0]
	_check(rest.to_build().size() < plan.to_build().size() and rest.money < plan.money
			and rest.to_build().all(func(p: BuildingLayout.Piece) -> bool: return p.kind.id != &"mail"), "a room that stands there already is of the plan")
	_rooms.remove(to, Vector2i(0, 3))
	_rooms.remove(from, plan.to_build()[0].origin)
	var price := plan.money
	_treasury.money = price - 1.0
	_check(pencil.draw_house(to, plan) and pencil.has_builders(to) and _treasury.money == price - 1.0, "the builders come for nothing")
	_check(not pencil.draw_house(to, plan), "once")
	_check(pencil.why_not_wait() == "", "their rooms don't fill the player's own line")
	for n in 20:
		_faith.belief_pool = PLENTY
		pencil._physics_process(5.0)
	var all := plan.to_build().size()
	_check(pencil.built_in(to) == Vector2i(all - 1, all) , "they build as far as the money goes, and keep nothing back")
	_check(pencil.is_short_for(to), "and say what the next one waits for")
	pencil.stop_builders(to)
	_check(not pencil.has_builders(to) and pencil.line.is_empty() and _rooms.layout_of(to).pieces.size() == all - 1,
			"stopped, what is built stays")


## Signing for the next house instead of waiting for it.
func _test_form() -> void:
	print("Filling in the form")
	var block := _districts.block_of(_districts.keys[0])
	_pull.aim(block)
	var first := _districts.buildings[_pull.next_building()]
	_economy.points = 39.0
	_faith.belief_pool = 300.0
	_check(_ids(first) == [&"form", &"win"] and not _pull.fill_form(), "no form while the pull is short of him")
	_economy.points = 280.0
	_faith.belief_pool = 99.0
	_check(not _pull.fill_form(), "nor with less than 100 paperwork")
	_economy.paperwork_rate = 2.0
	_check(is_equal_approx(_menus.soon(&"form", first), 0.5), "the last paper is half a second away")
	_economy.paperwork_rate = 0.0
	_check(_menus.soon(&"form", first) == INF and _menus.soon(&"win", first) == INF, "or never comes")
	_check(_ids(_districts.buildings[_pull.order_of(block)[2]]) == [&"form", &"win"],
			"any house of the block offers the next one's form, and none asks for a Fixer")
	_faith.belief_pool = 150.0
	_check(_menus.choose(&"form", first) and is_equal_approx(_faith.belief_pool, 50.0), "it costs 100")
	_check(not _pull.fill_form(), "one at a time")
	_run(_pull, 1.0)
	_check(_districts.joined_in(block) == 1, "and he joins at once")
	_faith.belief_pool = 200.0
	var inspector := _inspectors.send_to(_districts.start_building())
	inspector.arrived = true
	_check(_pull.why_not_form() == "an inspector is watching", "nobody signs under an inspector's eyes")


## With the papers full the next one is paid for before the pull is there.
func _test_ahead() -> void:
	var block := _districts.block_of(_districts.keys[0])
	_pull.aim(block)
	var next := _pull.next_building()
	_economy.points = 20.0
	_faith.belief_pool = 150.0
	_check(not _pull.can_sign_ahead(), "nobody pays ahead while papers are short")
	_faith.belief_pool = 200.0
	_check(_menus.choose(&"form", _districts.buildings[next]) and is_equal_approx(_faith.belief_pool, 100.0), "full, the same button does")
	_faith.belief_pool = 200.0
	_check(not _pull.sign_ahead() and _pull.is_ahead(), "one at a time")
	_run(_pull, 60.0)
	_check(_districts.joined_in(block) == 0, "it waits for the pull")
	_economy.points = _pull.needed_for(block)
	_run(_pull, 1.5)
	_check(_districts.is_joined(next) and not _pull.is_ahead(), "and with it that house signs at once")
	_economy.points = 0.0
	_faith.belief_pool = 200.0
	_pull.sign_ahead()
	var saved := _pull.to_save()
	_pull.aim(block)
	_check(is_equal_approx(_faith.belief_pool, 200.0) and not _pull.is_ahead(), "the homes turn away: the papers come back")
	_pull.from_save(saved)
	_check(_pull.is_ahead(block), "it is saved")
	_faith.belief_pool = 0.0
	_districts.join(_pull.next_building())
	_check(is_equal_approx(_faith.belief_pool, 100.0), "and when somebody else has that house sign, too")


## The hand on "joins you in", or a little beside that house, helps it and nobody else.
func _test_beside() -> void:
	var campaigns: Campaigns = _main.get_node("Campaigns")
	var hand: GodHand = _main.get_node("GodHand")
	campaigns.beside = _districts.buildings[_districts.keys[0]]
	hand.pointed_part = _districts.buildings[_districts.keys[1]]
	_check(campaigns.is_watched(_districts.keys[0]) and not campaigns.is_watched(_districts.keys[1]),
			"a hand beside a house helps that one, not the neighbour it is on")
	campaigns.beside = null
	hand.pointed_part = null


func _test_taking() -> void:
	print("Taking a block (8, 10, 14, 15)")
	_test_beside()
	_test_shouts()
	await _test_quiet_desk()
	_rich()
	var key := _districts.keys[0]
	var office := _districts.buildings[key]
	_check(_breaches.why_not(office) == Breaches.NO_FIXER, "no Fixer yet")
	_check(not _rooms.place(_hq, _kind(&"rep_center"), Vector2i(0, 3)), "a Rep Center waits for the first Fixer")
	_rooms.place(_hq, _kind(&"secret"), Vector2i(0, 1))
	var reps := _kind(&"rep_center")
	var had := _treasury.money
	_check(_rooms.is_given(reps) and _rooms.place(_hq, reps, Vector2i(0, 3)) and _treasury.money == had,
			"the first Rep Center comes with him, for nothing")
	_check(_rooms.money_of(reps) == reps.money, "the next one costs what it costs")
	_rooms.remove(_hq, Vector2i(0, 3))
	_check(_treasury.money == had and _rooms.is_given(reps), "put in the wrong place it is given again")
	_rooms.undo(_hq)
	_check(not _rooms.is_given(reps) and _rooms.layout_of(_hq).has_open(&"rep_center"), "but not on top of itself")
	_check(_population.agent_count == 0, "they are trained first")
	_run(_training, 29.0)
	_check(_population.agent_count == 0, "for thirty seconds")
	_run(_training, 1.5)
	await _frames(2)
	_check(_population.agent_count == 1 and _population.missionary_count == 2, "one Fixer and two Reps")
	_check(_rooms.why_not_have(_hq, _kind(&"secret")) != "", "one Secret Office in a building")
	_check(_campaigns.why_not(key).begins_with("locked"), "Reps can't take a closed office")
	var closed := _districts.block_of(key)
	_check(_ids(office) == [&"win", &"fixer"], "an office offers both ways")
	_pull.aim(closed)
	_check(_ids(office) == [&"form", &"win", &"fixer"], "with the pull there too he just goes")
	_check(_breaches.send(office) and _pull.target == closed, "the Fixer goes there all the same, and they go on")
	var walks := _breaches.fixer_at(office).body
	walks.on_released(Vector3(8.0, 0.0, 0.0))
	_check(walks.velocity == Vector3.ZERO and walks._spin == Vector3.ZERO, "let go by a hand that still moves he is set down")
	walks.on_released(Vector3(18.0, 0.0, 0.0))
	_check(walks.velocity != Vector3.ZERO and walks._spin != Vector3.ZERO, "and thrown he flies")
	walks._stand_up()
	var far := walks.errand_seconds()
	await _frames(60)
	_check(far > 0.0 and is_equal_approx(snappedf(far - walks.errand_seconds(), 0.5), 1.0), "his sign counts the seconds he walks (%.1f)" % far)
	await _carry(walks, BuildingBox.door_of(office) + (BuildingBox.door_of(office) - office.global_position).normalized())
	_check(walks.on_errand and walks.errand_seconds() < 1.5, "set down before the door he walks straight in (%.1f s)" % walks.errand_seconds())
	await _walk_to(walks, BuildingBox.door_of(office))
	var exposure := _faith.exposure
	var loud: FixerAction = null
	for action in _breaches.actions_at(office):
		if action.loud:
			loud = action
	_check(_breaches.actions_at(office).size() == 3, "the Stamp Office holds the envelope")
	var tools: HandTools = _main.get_node("HandTools")
	tools._on_building_clicked({"collider": office}, Vector2.ZERO)
	_check(tools._mode == HandTools.Mode.FIXER and tools.cards.tags.map(func(one: Dictionary) -> StringName: return one.id) == [&"form", &"win"] \
			and tools.cards._signs[1].end.y < tools.cards._rects[0].position.y, "over his orders are the buttons that sign and that stop them")
	tools.put_away()
	_districts._was_won[_districts.block_of(_districts.holder_of(Districts.ENVELOPE))] = 1
	var envelope := _breaches.settings.envelope
	var papers := _faith.belief_pool
	var money := _treasury.money
	_check(_breaches.actions_at(office).back() == envelope and _breaches.act(office, envelope), "won, the Fixer can leave it anywhere")
	_check(_faith.exposure == exposure and _faith.belief_pool == papers and is_equal_approx(_treasury.money, money - 600.0),
			"it costs money and nothing else")
	var away := _hq
	for i in _districts.buildings.size():
		if _far(i, key) > _far(away, key) and _districts.office_of(_districts.block_of(i)) != i:
			away = i
	var ahead: WayAhead = _main.get_node("WayAhead")
	walks.state = Citizen.State.FALLING
	ahead._falls = walks
	ahead._look()
	_check(ahead.ringed == office and ahead.to == null, "let go, his office keeps its ring until he stands")
	walks.state = Citizen.State.WALKING
	ahead._look()
	_check(ahead.ringed == null, "and no longer")
	await _carry(walks, BuildingBox.door_of(_districts.buildings[away]))
	_run(_breaches, 1.0)
	_check(_breaches.fixer_at(office) != null and walks.on_errand and _breaches.doing_at(office) == envelope,
			"set down far from any office he goes back to his own, and on with what was paid for")
	var left := _breaches.seconds_left(office)
	_run(_breaches, 5.0)
	_check(_breaches.seconds_left(office) == left, "nothing of it gets done on the way")
	await _walk_to(walks, BuildingBox.door_of(office))
	_run(_breaches, 32.0)
	_check(is_equal_approx(_breaches.bar_of(office), 0.3 + _breaches.let_in(office)) and _breaches.let_in(office) > 0.0
			and _breaches.doing_at(office) == null, "and fills a good part of the bar, and who signs for it a little more")
	_check(_districts.joined_in(closed) == 1, "a quarter is full: one house signs, whatever the pull is")
	_check(_breaches.act(office, loud) and _faith.exposure > exposure, "what he does is noticed")
	_check(not _inspectors.out.is_empty(), "a loud thing brings an inspector to his door")
	for n in 20:
		_rich()
		_faith.exposure = 0.0
		_run(_breaches, 5.0)
		if _breaches.has_fixer(office) and _breaches.doing_at(office) == null:
			_breaches.act(office, loud)
	_check(_districts.is_key_open(key) and _districts.joined_in(closed) == 4, "a full bar opens it, and one signed at every quarter")
	exposure = _faith.exposure
	_check(_is_taken_near(key), "a Rep set down in the street before it means the office")
	var tag: Dictionary = _menus.items(office).back()
	_check(tag.id == &"send" and tag.main and tag.label == "Send 2 Reps", "one yellow tag sends both Reps")
	var slip: MissionCard = _main.get_node("HUD/Desk/Mission")
	_check(slip._open_office() == key, "and the slip says that it is open")
	var camera: Camera3D = _main.get_node("CameraRig/Camera3D")
	var at := camera.global_transform
	camera.look_at_from_position(office.global_position + Vector3(60.0, 60.0, 0.0), office.global_position + Vector3(300.0, 0.0, 0.0))
	slip._threw = true   # an inspector is out, whom it would speak of first
	slip._timer = 0.0
	slip._process(0.0)
	_check(slip._link.visible and slip._about == office and not slip._hint.visible, "out of sight it offers to show it")
	camera.look_at_from_position(office.global_position + Vector3(60.0, 60.0, 0.0), office.global_position)
	slip._timer = 0.0
	slip._process(0.0)
	_check(not slip._link.visible, "and in sight it doesn't")
	camera.global_transform = at
	_check(_menus.choose(&"send", office) and _campaigns.crew_sent(key) == 2, "both go")
	_check(slip._open_office() == -1 and not _menus.choose(&"send", office), "two are enough")
	_check(_campaigns.progress_of(key) == 0.0, "nothing moves until they are there")
	for r: Citizen in _campaigns._crews[key]:
		await _walk_to(r, r.global_position)
	_check(is_equal_approx(_campaigns.seconds_left(key), 75.0), "two of them take 75 seconds")
	_run(_campaigns, 30.0)
	var done := _campaigns.progress_of(key)
	var training_room := _rooms.layout_of(_hq).piece_at(Vector2i(0, 3))
	_rooms.close(_hq, training_room, Economy.MONEY)
	await _frames(2)
	_run(_campaigns, 10.0)
	_check(_population.missionary_count == 0 and is_equal_approx(_campaigns.progress_of(key), done),
			"a closed Rep Center takes its Reps, and the bar stays")
	_rooms.reopen(_hq, training_room)
	_run(_training, 30.5)
	await _frames(2)
	_campaigns.send(key)
	_campaigns.send(key)
	for r: Citizen in _campaigns._crews[key]:
		await _walk_to(r, r.global_position)
	_run(_campaigns, 60.0)
	var block := _districts.block_of(key)
	_check(_districts.is_yours(key) and _districts.state_of(block) == Districts.State.TAKEN, "the office is yours")
	_check(_districts.joined_in(block) == 0 and _pull.target < 0, "who had come over signs over like the rest")
	_check(_faith.exposure > exposure, "that is noticed too")
	_check(_rooms.offers(key, _kind(&"office")), "it is an office building for you")
	_run(_campaigns, STEP)
	_check(_campaigns.next_in(block) >= 0, "its neighbours begin to sign over")
	var helped := _campaigns.next_in(block)
	_run(_campaigns, Campaigns.S.help_every + STEP)
	_check(_campaigns.crew_sent(helped) == 1 and _campaigns.free_count() == 2, "a Rep with nothing to do goes to help there, and is free all the same")
	var other: int = Array(_districts.block_members(block)).filter(func(i: int) -> bool: return i != helped and not _districts.is_yours(i))[0]
	_campaigns.put_first(other)
	_run(_campaigns, Campaigns.S.help_every + STEP)
	_check(_campaigns.crew_sent(helped) == 0 and _campaigns.crew_sent(other) == 1, "where another is to sign first he goes to that one")
	_check(is_equal_approx(_pull.price(), 40.0), "taking a block doesn't raise the price of freeing one")
	_rich()
	_check(_rooms.place_anywhere(key, _kind(&"secret")), "a taken office may have a Secret Office of its own")
	_run(_training, 30.5)
	await _frames(2)
	_check(_population.agent_count == 2, "and so there is a second Fixer")
	var sent := 0
	for k in _districts.keys:
		if _districts.is_yours(k) or sent == 2 or not _districts.borders_open(_districts.block_of(k)):
			continue
		sent += 1
		_check(_breaches.send(_districts.buildings[k]), "a Fixer to each closed office")
	_check(_breaches.targets().size() == 2, "both at once")


# --- What pushes back ---

## Two inspectors for the same house are one row among City Hall's papers.
func _test_one_row() -> void:
	var forms: AuditForms = _main.get_node("HUD/Desk/AuditForms")
	var pair: Array[Inspector] = []
	for k in 2:
		pair.append(_inspectors.send_to(_districts.start_building()))
	forms._refresh()
	_check(forms._sheet and forms._sheet._rows.size() == 1 and forms._sheet._rows[0].count == 2, "two for the same house are one line of paper")
	pair[1].arrived = true
	forms._refresh()
	_check(forms._sheet._rows.size() == 2 and forms._forms.filter(func(slip: PinkSlip) -> bool: return slip.visible) == [forms._sheet],
			"two lines once one of them is at the door, and no slip of their own")
	_inspectors.lose(pair[1])
	pair[1].free()
	forms._refresh()
	_check(forms._sheet == null and forms._forms.size() == 1 and forms._forms[0].visible, "the last one has his own slip")
	_inspectors.lose(pair[0])
	pair[0].free()
	forms._refresh()


func _test_inspectors() -> void:
	print("Inspectors (6b, 17)")
	_check(_inspectors._targets() == [_districts.start_building()], "the headquarters is a target while it is all you have")
	_test_one_row()
	_check(is_equal_approx(_inspectors.next_in, 120.0), "the first after two minutes")
	_check(is_equal_approx(_inspectors.demand_cost(), 48.0), "he asks 45, and 3 for every building")
	var plain := _plain_building()
	_districts.take(plain)
	var block := _districts.block_of(_districts.keys[0])
	_pull.aim(block)
	_economy.points = 300.0
	_faith.belief_pool = 100.0
	var inspector := _inspectors.send_to(_districts.buildings[plain])
	_run(_pull, 5.0)
	var before := _pull.progress_of(_pull.next_building())
	_check(before > 0.0, "people sign while he walks")
	var second := _inspectors.send_to(_districts.buildings[plain])
	var third := _inspectors.send_to(_districts.buildings[plain])
	_check([inspector, second, third].map(func(i: Inspector) -> int: return i.place) == [0, 1, 2]
			and second.aside.distance_to(third.aside) > 3.0, "at one door they stand side by side")
	_inspectors.lose(second)
	second.queue_free()
	second = _inspectors.send_to(_districts.buildings[plain])
	_check(second.place == 1, "and the next takes the place that is free")
	_inspectors.lose(second)
	_inspectors.lose(third)
	second.queue_free()
	third.queue_free()
	inspector.arrived = true
	inspector.set_physics_process(false)
	_run(_inspectors, 1.0)
	_check(is_equal_approx(_faith.belief_pool, 100.0 - 51.0), "he takes his paperwork at the door")
	_run(_pull, 10.0)
	_check(_inspectors.is_watching() and is_equal_approx(_pull.progress_of(_pull.next_building()), before),
			"nobody signs while he looks around")
	var signing: Campaigns = _main.get_node("Campaigns")
	_run(signing, 1.0)
	_check(is_zero_approx(signing.speed_of(signing.next_in(_districts.block_of(_districts.headquarters)))),
			"nor in a block of yours")
	inspector.on_grabbed()
	_run(_pull, 5.0)
	_check(_pull.progress_of(_pull.next_building()) > before, "lifted off the door, they go on")
	inspector.arrived = true
	_run(_inspectors, 43.0)
	_check(_inspectors.out.has(inspector), "he looks around for 45 seconds")
	_run(_inspectors, 2.0)
	await _frames(1)
	_check(_inspectors.out.is_empty() and is_equal_approx(_faith.belief_pool, 49.0), "and leaves, having asked once")
	inspector = _inspectors.send_to(_districts.buildings[plain])
	inspector.age = 1000.0
	inspector.on_grabbed()
	_run(_inspectors, 1.0)
	_check(_inspectors.out.has(inspector), "in the hand nobody gives up")
	inspector.put_back()
	_run(_inspectors, 1.0)
	_check(not _inspectors.out.has(inspector), "on the street he does")
	_faith.belief_pool = 10.0
	inspector = _inspectors.send_to(_districts.buildings[plain])
	inspector.arrived = true
	_run(_inspectors, 1.0)
	_check(is_zero_approx(_faith.belief_pool) and _inspectors.is_watching(), "short of it he takes what there is, and stays")
	inspector = _inspectors.send_to(_districts.buildings[plain])
	var roof := _districts.buildings[plain]
	inspector.on_grabbed()
	inspector.global_position = roof.global_position + Vector3.UP * (BuildingBox.size_of(roof).y / 2.0 + 0.1)
	inspector.on_released(Vector3.ZERO)
	_live(inspector, 1.0)
	_check(inspector._house == roof and inspector._legs.rotation.x > 1.0, "on a roof he sits down")
	inspector.on_grabbed()
	inspector.global_position = BuildingBox.door_of(roof)
	_check(inspector._house == null and inspector._legs.rotation.x == 0.0, "the hand can take him from there")
	inspector.put_back()
	inspector = _inspectors.send_to(_districts.buildings[plain])
	var thuds: Array[float] = []
	inspector.landed.connect(func(speed: float) -> void: thuds.append(speed))
	inspector.on_grabbed()
	inspector.on_released(Vector3.ZERO)
	_check(not inspector.flung, "set down is not thrown")
	for speed: float in [6.0, 12.0, 0.0, 0.0]:
		inspector.linear_velocity = Vector3.DOWN * speed
		inspector._physics_process(0.01)
	_check(thuds == [12.0], "he is heard once as he comes down (%s)" % [thuds])
	inspector = _inspectors.send_to(_districts.buildings[plain])
	for n in 3:
		inspector.on_grabbed()
		inspector.on_released(Vector3.UP)
		_check(not inspector._hat.visible, "his hat flies off")
		if n < 2:
			_live(inspector, 5.0)
			_check(inspector.is_walking() and inspector._hat.visible, "he gets up and has it back")
	_live(inspector, 2.6)
	_check(not _inspectors.out.has(inspector) and not inspector.is_walking(), "thrown three times he sits down")
	_live(inspector, 1.0)
	var left := _main.get_node("Leavings").get_children()
	_check(inspector.is_walking() and not inspector._hat.visible and left.size() == 1
			and left[0].is_in_group("god_grabbable"), "goes home without it, and leaves a note")
	var helmet := _inspectors.send_to(_districts.buildings[plain], Inspector.Look.HELMET)
	helmet.on_grabbed()
	helmet.on_released(Vector3.UP)
	_check(helmet._hat.visible and helmet._down < 1.0, "a helmet takes the first throw")
	_live(helmet, 2.0)
	helmet.on_grabbed()
	helmet.put_back()
	_check(helmet.throws() == 1 and helmet.is_walking() and helmet.wears() == Inspector.Wear.DENTED,
			"a quick click on his sign puts him back and is no throw")
	helmet.on_grabbed()
	helmet.on_released(Vector3.UP)
	_check(not helmet._hat.visible and helmet._down > 2.0, "and flies off at the second")
	var neighbour := _inspectors.send_to(_districts.buildings[plain], Inspector.Look.NEIGHBOUR)
	_check(neighbour.is_hiding(), "one passes for a neighbour")
	var forms: AuditForms = _main.get_node("HUD/Desk/AuditForms")
	forms._refresh()
	var his: AuditForm = forms._forms.filter(func(f: PinkSlip) -> bool: return f is AuditForm and f.inspector == neighbour)[0]
	_check(forms._neighbours != null and not his.visible, "all like him share one slip")
	neighbour.on_grabbed()
	neighbour.put_back()
	_live(neighbour, 0.1)
	_check(neighbour.is_hiding(), "a click only makes his moustache slip")
	neighbour.arrived = true
	forms._refresh()
	_check(forms._neighbours == null and (his.visible or forms._sheet._rows.has(his)), "and he has a line of his own when he stands at a door")
	_check(not neighbour.is_hiding(), "until he is at the door")
	neighbour.on_grabbed()
	_live(neighbour, 0.6)
	_check(neighbour.is_unmasked and not neighbour._hat.visible, "lifted, he loses it")
	neighbour.on_released(Vector3.ZERO)
	_live(neighbour, 6.0)
	_check(neighbour.is_walking() and not neighbour.is_hiding() and neighbour.wears() == Inspector.Wear.BARE,
			"and goes on as who he is")
	for key in _districts.keys:
		for i in _districts.block_members(_districts.block_of(key)):
			_districts.join(i)
	_check(_inspectors._learned == Inspector.Look.NEIGHBOUR, "City Hall learned it with the blocks you won")
	var clock := _inspectors.next_in
	_run(_inspectors, 10.0)
	_check(is_equal_approx(_inspectors.next_in, clock), "with every office won his clock stands still")
	_check(_inspectors.send_to(_districts.buildings[plain]) == null, "with no closed block nobody comes")


func _test_tape() -> void:
	print("Red tape on a room (after-0.12.0, part 2)")
	var tapes: Tapes = _main.get_node("Tapes")
	tapes.set_physics_process(false)
	var plain := _plain_building()
	_districts.take(plain)
	for id: StringName in [&"corner", &"mail", &"small_apartment", &"small_apartment"]:
		_rich()
		_rooms._built[id] = true
		_rooms.place(plain, _kind(id), _rooms.first_place(plain, _kind(id)))
	for piece in _rooms.layout_of(plain).pieces:
		piece.moved_in = 1.0
	_economy.recount()
	var rate := _economy.money_rate
	await _look_around(plain)
	var tape := tapes.on_building(_districts.buildings[plain])
	_check(tape != null and tape.piece.kind.id == &"corner" and not tape.piece.runs(), "he shuts the shop as he leaves, not a home")
	_check(is_equal_approx(rate - _economy.money_rate, tape.piece.shut_off) and tape.piece.shut_off > 0.5,
			"and what it brought is gone from the strip")
	await _look_around(plain)
	_check(tapes.on.size() == 1 and tapes.count == 1, "one tape in a house at a time")
	_check(tapes.pull(plain) and tapes.on.is_empty() and is_equal_approx(_economy.money_rate, rate),
			"the hand takes it off for nothing, and the shop is open")
	tapes.put(plain, tapes.choose(plain))
	_run(tapes, 118.0)
	_check(tapes.on.size() == 1, "left alone it holds for two minutes")
	_run(tapes, 3.0)
	_check(tapes.on.is_empty() and is_equal_approx(_economy.money_rate, rate), "and falls off by itself")
	tapes.put(plain, tapes.choose(plain))
	_rooms.remove(plain, tapes.on[plain].piece.cells()[0])
	_check(tapes.on.is_empty(), "a room taken out takes its tape along")
	_check(tapes.choose(plain).kind.residents > 0, "where nothing earns he would shut a home")
	var tenants: int = StageProfile.now().tenants.keys()[0]
	_districts.take(tenants)
	for piece in _rooms.layout_of(tenants).pieces:
		piece.moved_in = 1.0
	var complaints: Array[Node3D] = []
	tapes.complained.connect(func(b: Node3D) -> void: complaints.append(b))
	await _look_around(tenants)
	_check(tapes.on.is_empty() and complaints.size() == 1, "nobody shuts a room of those who were there before")


## An inspector comes to building `index`, looks around undisturbed and goes.
func _look_around(index: int) -> void:
	_faith.belief_pool = 100.0
	_inspectors.next_in = 120.0   # nobody else comes meanwhile
	var inspector := _inspectors.send_to(_districts.buildings[index])
	inspector.arrived = true
	inspector.set_physics_process(false)
	_run(_inspectors, 47.0)
	await _frames(1)
	_check(_inspectors.out.is_empty(), "he has seen enough")


## Men whose signs would lie on each other share a card.
func _test_near_cards() -> void:
	print("City Hall's men close together")
	var men: Array[Inspector] = []
	for k in 4:
		men.append(_inspectors.send_to(_districts.buildings[_districts.block_members(_districts.block_of(_hq))[k % 2]]))
	var near: NearCards = (_main.get_node("HUD/Desk/Signs") as InspectorSigns)._near
	var room := UiSettings.new().alert_grab
	var alone: Dictionary[Inspector, Rect2] = {}
	for k in 4:
		alone[men[k]] = Rect2(Vector2([100.0, 160.0, 220.0, 700.0][k], 300.0), room)
	near.clear()
	_check(near.gather(men, alone) == ([men[3]] as Array[Inspector]) and near.cards.size() == 1 and near.cards[0].men.size() == 3,
			"three in a row have one card, whoever is apart his own sign")
	var card := near.cards[0]
	_check(men.slice(0, 3).all(func(man: Inspector) -> bool: return near.man_at(near.cell_of(man).get_center()) == man)
			and not near.cell_of(men[3]).has_area(), "every head on it is a handle")
	_check(near.man_at(card.rect.end - Vector2.ONE) == card.men[0], "and the glove takes the first")
	_check(card.runs == PackedInt32Array([0, 0, 1]) or card.runs == PackedInt32Array([0, 1, 1]), "those after one house stand together")
	alone[men[1]].position.y += room.y + 10.0
	near.clear()
	_check(near.gather(men, alone).size() == 1, "a little apart they stay together")
	alone[men[1]].position.y += 100.0
	near.clear()
	_check(near.gather(men, alone).size() == 4 and near.cards.is_empty(), "further they don't")


## Thrown too far to make it on foot he takes a taxi, once.
func _test_taxi() -> void:
	print("By taxi")
	var cabs: Cabs = _main.get_node("Cabs")
	cabs.is_on = true
	cabs._was_said = false
	await _frames(90)   # the taxis land on their wheels
	var man := _throw_far(Inspector.Look.HAT)
	_check(cabs.rider() == null and man.is_walking(), "none before so many blocks are won")
	_free(0)
	_free(1)
	_check(_throw_far(Inspector.Look.NEIGHBOUR).is_walking(), "nor for one who passes for a neighbour")
	man = _throw_far(Inspector.Look.HAT)
	_check(cabs.rider() == man and man.is_waiting() and cabs.cab().is_driving(), "thrown far he waves down a taxi")
	_check(cabs._was_said, "and the Secretary says so")
	var other := _throw_far(Inspector.Look.HAT)
	_check(other.is_walking() and cabs.rider() == man, "one at a time")
	var cab := cabs.cab()
	man.on_grabbed()
	cabs._physics_process(STEP)
	_check(cabs.rider() == null and cab.is_driving(), "the hand takes him back: it parks")
	_drive(cab, cabs, null)
	_check(not cab.freeze and cab.is_in_group("god_grabbable"), "and is a thing like others again")
	man.lie_down(0.0)
	man._get_up()
	_check(cabs.rider() == man and not man.has_ridden, "he didn't ride, so he waves again")
	cab = cabs.cab()
	var form := AuditForm.new(man, 1, "", false)
	_check(form.says_in_line(0) == cabs.I.taxi_line and not form.is_delayed(), "his line says how he comes")
	form.free()
	_drive(cab, cabs, man, false)
	_check(man.is_riding() and not man.is_in_group("god_grabbable") and man.collision_layer == 0, "in it nobody lifts him")
	_check(man.to_save().ridden and man.to_save().at.distance_to(Vector2(man.gets_out.x, man.gets_out.z)) < 0.1,
			"a city filed now has him on the corner")
	_drive(cab, cabs, man)
	_check(man.is_walking() and man.has_ridden and cabs.rider() == null, "at the corner he gets out")
	_check(absf(man.seconds_away() - cabs.I.taxi_walks) < 3.0, "some seconds from the door (%.1f)" % man.seconds_away())
	_check(man.age + man.seconds_away() < cabs.I.patience_seconds, "which he makes")
	man.global_position = _far_from(man.building)
	man.age = cabs.I.patience_seconds - 5.0
	man._get_up()
	_check(man.is_walking() and cabs.rider() == null, "thrown far again he walks, and gives up")
	_check(_throw_far(Inspector.Look.HAT).is_walking(), "nor is there another ride")
	_districts.block_changed.emit(_districts.block_of(_districts.keys[1]), Districts.State.FREE)
	man = _throw_far(Inspector.Look.HAT)
	_check(cabs.rider() == man, "until City Hall loses one more block")
	cabs._send_away()
	cabs.is_on = false


## Somebody sent to the player's headquarters stands up as far from it as there is a street, short of patience.
func _throw_far(look: Inspector.Look) -> Inspector:
	var man := _inspectors.send_to(_districts.buildings[_hq], look)
	man.set_physics_process(false)
	man.global_position = _far_from(man.building)
	man.age = InspectorSettings.new().patience_seconds - 20.0
	man._throws = 1
	man._get_up()
	return man


func _far_from(house: Node3D) -> Vector3:
	return (_main as City).node_position((_main as City).farthest_node(house.global_position))


## Until it stands, or `who` sits in it, or as `gets_out` is out of it.
func _drive(cab: Taxi, cabs: Cabs, who: Inspector, gets_out := true) -> void:
	for n in 1200:
		if who and (who.is_riding() if not gets_out else who.is_walking()) or who == null and not cab.is_driving():
			return
		cab._physics_process(STEP)
		if cabs.rider():
			cabs._physics_process(STEP)


## However many houses have empty jobs, one says so for all: where filling them brings most.
func _test_jobs_sign() -> void:
	print("One sign for all jobs")
	_rich()
	var houses: Array[int] = []
	for i in _districts.block_members(_districts.block_of(_hq)):
		if i != _hq and _rooms.tenant_of(i) == null:
			_districts.take(i)
			houses.append(i)
	for i: int in houses.slice(0, 2):
		_rooms.place(i, _kind(&"mail"), _upstairs(i, _kind(&"mail")))
		_rooms.place_anywhere(i, _kind(&"corner"))
	_run(_economy, 1.0)
	_check(houses.slice(0, 2).all(func(i: int) -> bool: return _economy.lacks.lack_of(i) == Economy.Lack.WORKERS), "two houses have empty jobs")
	var flags: NeedFlags = _main.find_children("*", "NeedFlags", true, false)[0]
	flags._look()
	_check(flags._lacks.values().count(Economy.Lack.WORKERS) == 1 and flags._short_rooms > 1, "and one of them a sign, for all")


func _test_full_house() -> void:
	print("No room left")
	_rich()
	_check(_rooms.has_home_place(), "a home fits in an empty house")
	while _rooms.place_anywhere(_hq, _kind(&"small_apartment")):
		_rich()
	_check(not _rooms.has_home_place(), "in a full one none does")
	_rooms.remove(_hq, _rooms.layout_of(_hq).pieces[0].cells()[0])
	_check(_rooms.has_home_place(), "and one fits again where one was taken out")


func _test_upkeep() -> void:
	print("Upkeep (7)")
	_rich()
	_rooms.place(_hq, _kind(&"mail"), Vector2i(2, 0))
	_rooms.place(_hq, _kind(&"secret"), Vector2i(0, 1))
	_rooms.remove(_hq, Vector2i(0, 1))
	_rooms.place(_hq, _kind(&"rep_center"), Vector2i(0, 3))
	_rooms.place(_hq, _kind(&"office"), Vector2i(3, 1))
	_run(_economy, 1.0)
	_check(is_equal_approx(_economy.money_rate, 1.5), "while the pay runs the headquarters' rooms cost no money")
	_faith.belief_pool = 0.0
	_run(_economy, 2.0)
	var center := _rooms.layout_of(_hq).piece_at(Vector2i(0, 3))
	_check(not center.open and center.closed_for == Economy.PAPERWORK, "with no paperwork the Rep Center closes")
	_check(_rooms.layout_of(_hq).has_open(&"mail"), "what costs no paperwork stays open")
	_check(_economy.lacks.lack_of(_hq) == Economy.Lack.PAPERWORK, "its sign says so")
	_run(_economy, 30.0)
	_faith.belief_pool = 100.0
	_run(_economy, 5.0)
	_check(not center.open, "it waits for the player")
	_check(_rooms.reopen(_hq, center), "who opens it again")
	_economy.pay_left = 0.0
	_economy.recount()
	_treasury.money = 0.0
	_faith.belief_pool = 100.0
	_run(_economy, 0.5)
	_check(not center.open and _rooms.layout_of(_hq).has_open(&"office"), "with no money training closes first")
	_run(_economy, 0.5)
	_check(not _rooms.layout_of(_hq).has_open(&"office") and _rooms.layout_of(_hq).has_open(&"mail"), "then offices")
	_run(_economy, 0.5)
	_check(not _rooms.layout_of(_hq).has_open(&"mail"), "utilities last")


func _test_holiday_pay() -> void:
	print("The holiday pay (18)")
	_rich()
	_rooms.place(_hq, _kind(&"mail"), Vector2i(2, 0))
	_run(_economy, 600.0)
	for i in _districts.block_members(_districts.block_of(_districts.keys[0])):
		_districts.join(i)
	_run(_economy, 60.0)
	_check(_economy.pay_left == INF, "it runs on after the first block")
	for i in _districts.block_members(_districts.block_of(_districts.keys[1])):
		_districts.join(i)
	_run(_economy, 29.0)
	_check(_economy.pay_left == INF, "the party first")
	_economy.in_city = false
	_run(_economy, 60.0)
	_check(_economy.pay_left == INF, "and nobody notices while the player is in the planner")
	_economy.in_city = true
	_run(_economy, 1.0)
	_check(is_equal_approx(_economy.pay_left, Economy.S.notice_seconds), "then City Hall gives a few minutes")
	_run(_economy, Economy.S.notice_seconds - 1.0)
	_check(_economy.is_paying() and is_equal_approx(_economy.money_rate, 1.5), "for which nothing changes")
	_run(_economy, 2.0)
	_check(not _economy.is_paying() and is_equal_approx(_economy.money_rate, -0.2), "and the headquarters pays its own bills")


## 150 papers become 200 dollars, two minutes later and one at a time.
## An inspector set down at a closed office inspects his own people.
func _test_surprise() -> void:
	print("Surprise inspection")
	var surprise: Surprise = _main.get_node("Surprise")
	var hand: GodHand = _main.get_node("GodHand")
	surprise.set_physics_process(false)
	var home := _districts.start_building()
	var inspector := _inspectors.send_to(home)
	hand.lifted.emit(inspector)
	_check(surprise.offices().is_empty(), "no door opens before the first block is won")
	hand.global_position = BuildingBox.door_of(_districts.buildings[_districts.keys[0]])
	hand._surface = hand.global_position
	var early: Array[Node3D] = []
	var hear := func(at: Node3D) -> void: early.append(at)
	surprise.turned_away.connect(hear)
	_check(surprise.near_shut() == _districts.buildings[_districts.keys[0]] and surprise.why_not(surprise.near_shut()) == Surprise.S.too_early,
			"but while he hangs there it says why")
	hand.released.emit(inspector, 4.0)
	_check(early.size() == 1 and _inspectors.out.has(inspector), "and when he is let go there, a little in motion too")
	surprise.turned_away.disconnect(hear)
	_free(0)
	var led: Inspector = null
	for house in _districts.planned_buildings() + _districts.buildings:
		if led:
			_inspectors.lose(led)
			led.queue_free()
		led = _inspectors.send_to(house)
		if surprise._has_led:
			break
	var on_the_way := Array(_districts.keys).filter(func(key: int) -> bool:
		return led.route_left().has(BuildingBox.door_of(_districts.buildings[key])))
	_check(surprise._has_led and not on_the_way.is_empty(), "the first one walks past the door of an office that would take him")
	_inspectors.lose(led)
	led.queue_free()
	_check(surprise.can_be_told(), "after it the slip has a word on that")
	hand.lifted.emit(inspector)
	hand.emptied.emit()
	await _frames(1)
	_check(surprise.offices().is_empty(), "off the hand, however he got off it, the doors close")
	hand.lifted.emit(inspector)
	var office := surprise.offices()[0]
	var block := _districts.block_of(_districts.index_of(office))
	_check(surprise.offices().all(func(o: Node3D) -> bool:
		return _districts.state_of(_districts.block_of(_districts.index_of(o))) == Districts.State.CLOSED), "and closed offices' doors do")
	var meant: Array[Node3D] = []
	surprise.pointed_out.connect(meant.append)
	hand.pointed_part = _districts.buildings[_district_house(_districts.index_of(office))]
	hand.released.emit(inspector, 0.0)
	_check(meant == [office] and _inspectors.out.has(inspector), "set down at a house beside it he says so, and it is pointed out")
	hand.lifted.emit(inspector)
	hand.pointed_part = office
	_faith.exposure = 0.0
	hand.released.emit(inspector, 9.0)
	_check(_inspectors.out.has(inspector) and surprise.used.is_empty(), "thrown he only flies")
	_check(is_equal_approx(_faith.exposure, Witnesses.I.seen_exposure), "and somebody saw that")
	_faith.exposure = 0.7
	hand.released.emit(inspector, 9.0)
	_check(_faith.exposure == 0.7, "an eye that is wide open has seen it all")
	_faith.exposure = 0.0
	var dial: ExposureDial = _main.find_children("*", "ExposureDial", true, false)[0]
	var near: Array[int] = []
	for share: float in [0.1, 0.25, 0.4, 0.6, 0.9]:
		dial._share = share
		near.append(dial._near_mark())
	_check(near == ([0, 1, 0, 2, 0] as Array[int]), "a mark on the dial shows only when the red is near it")
	dial._share = 0.0
	hand.lifted.emit(inspector)
	hand.pointed_part = office
	hand.released.emit(inspector, 0.0)
	_check(not _inspectors.out.has(inspector) and surprise.used == [_districts.index_of(office)], "set down he goes in")
	_run(surprise, 10.0)
	_check(_districts.joined_in(block) == 1, "and one house of that block signs")
	inspector = _inspectors.send_to(home)
	hand.lifted.emit(inspector)
	_check(not surprise.offices().has(office), "once for each office")
	var away := {}
	surprise.turned_away.connect(func(at: Node3D) -> void: away[at] = surprise.why_not(at))
	hand.pointed_part = office
	_check(surprise.near() == null and surprise.near_shut() == office, "its door says why while he is held there")
	hand.released.emit(inspector, 0.0)
	_check(away == {office: Surprise.S.had_theirs} and _inspectors.out.has(inspector), "and when he is set down")
	var far_ones := Array(_districts.keys).filter(func(key: int) -> bool:
		return _districts.state_of(_districts.block_of(key)) == Districts.State.CLOSED and not _districts.borders_open(_districts.block_of(key)))
	_check(not far_ones.is_empty() and far_ones.all(func(key: int) -> bool:
		return surprise.why_not(_districts.buildings[key]) == Surprise.S.not_yet), "a block that can't be won yet has its own answer")
	_check(_pull.would_sign(office) == mini(4, _districts.block_members(block).size() - 2), "the Fixer has the others still to win, but for the last")


## A click on the tag beside a house is one on the house; and what the slip says of a Fixer without orders.
func _test_house_tag() -> void:
	print("The tag beside a house, the slip")
	_economy.fitted = true
	_economy.in_city = true
	var tip: BuildingTooltip = _main.get_node("HUD/Desk/Tooltip")
	var tools: HandTools = _main.get_node("HandTools")
	var hand: GodHand = _main.get_node("GodHand")
	var mission: MissionCard = _main.get_node("HUD/Desk/Mission")
	mission._shops = true
	var office := _districts.buildings[_districts.keys[0]]
	_check(tip._first_offer(office) == UI_SETTINGS.cuff_opens % "Win them over", "its foot says what a click opens")
	tools._on_house_paper(office)
	_check(tools.is_open(), "and that is what it opens")
	tools.put_away()
	_districts.take(_districts.keys[1])
	var own := _districts.block_of(_districts.keys[1])
	_run(_main.get_node("Campaigns"), 0.5)
	var campaigns: Campaigns = _main.get_node("Campaigns")
	var later: int = Array(_districts.block_members(own)).filter(func(i: int) -> bool: return campaigns.why_not_sign(i) == "" and i != campaigns.next_in(own))[0]
	_check(tip._first_offer(_districts.buildings[later]) == "This One Next", "one thing that costs nothing has no dots")
	tools._on_house_paper(_districts.buildings[later])
	_check(campaigns.next_in(own) == later and not tools.is_open(), "the click does it, and asks nothing more")
	_check(tip._next == _districts.buildings[later], "and the same tag says so")
	var asked: Array[Node3D] = []
	hand.own_building_clicked.connect(func(b: Node3D) -> void: asked.append(b))
	tools._on_house_paper(_districts.start_building())
	_check(asked == [_districts.start_building()], "on a house of yours its rooms")
	(_main.get_node("RoomEditor") as RoomEditor).close()
	await _frames(2)
	_economy.in_city = true
	mission._item = MissionCard.WISHES
	mission._task = ""
	mission._heard = 5.0
	mission._heard_in = _districts.block_of(_districts.keys[1])
	_check(mission._house_to_show() == _districts.buildings[_districts.keys[1]], "\"They heard\" shows who heard")
	mission._heard = 0.0
	mission._idle = 0.0
	for n in 120:
		if mission._is_idle():
			break
	_check(not mission._is_idle(), "nobody is idle while there is no Fixer")
	_population.convert_to(_population.recruit(_districts.start_building()), Resident.Rank.AGENT)
	var told := 0
	for n in 1000:
		told += int(mission._is_idle())
	var S: DistrictSettings = MissionCard.S
	_check(absf(told * MissionCard.UI.refresh - S.mission_idle_seconds) < 1.0 and mission._idle < 0.0,
			"after ten seconds the slip says once where he would help")
	_check_second_fixer(mission.news)


## They have heard of a Fixer in every office you hold, and with two of them there is work for a second one.
func _check_second_fixer(news: SecretaryNews) -> void:
	var before := _districts._state.duplicate()
	var yours := _districts._yours.duplicate()
	var alone := _districts.taken_count()
	var quiet: FixerAction = _breaches.settings.sets[0].actions[0]
	var envelope := _breaches.settings.envelope
	for index in _districts.keys.slice(0, 2):
		_districts._state[_districts.block_of(index)] = Districts.State.TAKEN
		_districts._yours[index] = 1
	var held := _districts.taken_count()
	_check(held > alone and is_equal_approx(_breaches.progress(quiet), _breaches.settings.progress(quiet) * (1.0 + 0.25 * held))
			and _breaches.progress(envelope) == _breaches.settings.progress(envelope), "every office held adds a quarter to what his orders fill, not to the envelope")
	_rich()
	_treasury.money = Economy.S.money_cap
	var rate := _economy.paperwork_rate
	_economy.paperwork_rate = 0.5
	news._look_for_second()
	news._look_for_second()
	_check(news._is_work_for_two() and news._told_desks and not news._told_fixers, "two offices are work for two Fixers, but desks come first")
	_economy.paperwork_rate = 3.0
	news._look_for_second()
	_check(news._told_fixers, "and with paper to spare the Secretary says so")
	_economy.paperwork_rate = rate
	_districts._state = before
	_districts._yours = yours


func _test_grant() -> void:
	print("City Hall takes applications")
	var grants: Grants = _main.get_node("Grants")
	_treasury.money = 0.0
	_faith.belief_pool = Economy.S.paperwork_cap - 10.0
	_run(grants, 1.0)
	_check(not grants.can_apply(), "nor before the papers are full")
	_faith.belief_pool = Economy.S.paperwork_cap
	_run(grants, 1.0)
	_check(grants.can_apply() and grants.urged_left > 0.0, "then the first can be made, and the slip says so")
	_treasury.money = Economy.S.money_cap - 199.0
	_check(not grants.can_apply(), "but not while there is no room for its money")
	_treasury.money = 0.0
	_check(grants.apply() and is_equal_approx(_faith.belief_pool, 50.0) and not grants.can_apply(), "it takes 150 papers")
	_faith.belief_pool = 180.0
	_check(not grants.apply(), "one at a time")
	_run(grants, 119.0)
	_check(_treasury.money == 0.0, "City Hall takes its time")
	_run(grants, 4.0)
	_check(is_equal_approx(_treasury.money, 200.0), "and $200 fall out of the envelope")
	_faith.belief_pool = 180.0
	_check(not grants.can_apply(), "only one before the first block")
	_free(0)
	_check(grants.can_apply(), "after it the next can be sent")
	_faith.belief_pool = 149.0
	_check(not grants.can_apply(), "with papers enough")


## Who has no Fixer gets one job of his for nothing.
func _test_favour() -> void:
	print("The first one is on the house")
	var favour: Favour = _main.get_node("Favour")
	var papers: FavourPapers = _main.get_node("HUD/Desk/Favour")
	var editor: RoomEditor = _main.get_node("RoomEditor")
	var hand: GodHand = _main.get_node("GodHand")
	var wishes: Wishes = _main.get_node("Wishes")
	favour.set_physics_process(false)
	_treasury.money = 0.0
	_faith.belief_pool = 0.0
	_free(0)
	_run(favour, 20.0)
	_check(favour.state == Favour.State.NONE, "nobody waits after the first block")
	_free(1)
	_run(favour, Favour.S.after_seconds + 1.0)
	_check(favour.is_waiting() and favour.urged_left > 0.0, "with the second a man looks out of the hatch")
	editor.open_cellar()
	await _frames(30)
	var guest: CellarGuest = editor._view._cellar.guest
	editor._view.point_to(guest._tag(_hq).get_center())
	_check(editor._view.guest_under() and guest.written(_hq) == 0.0, "in the cellar he waits alone, with nothing on the wall")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = editor._view.position + guest._tag(_hq).get_center()
	editor._clicks.on_input(click)
	_check(not editor.visible and hand.carried != null and papers.is_open(), "a click on his tag, and he hangs from the hand")
	favour.put_back()
	_check(hand.carried == null and favour.is_waiting(), "a right click, and he waits again")
	favour.take()
	papers.way.to = null
	hand.carried_to.emit(_districts.buildings[_hq])
	_check(favour.is_waiting(), "let go over the headquarters he waits downstairs")
	favour.take()
	var office := favour.offices()[0]
	var block := _districts.block_of(_districts.index_of(office))
	wishes._give(block, wishes._word())
	var joined := _districts.joined_in(block)
	papers.way.to = office
	hand.carried_to.emit(null)
	_check(favour.state == Favour.State.WORKING and favour.office == office, "let go anywhere else he goes where the way led")
	_run(favour, Favour.S.deed_seconds + Favour.S.walks_most + 0.5)
	_check(_districts.joined_in(block) == joined + 1 and is_equal_approx(_breaches.bar_of(office), 0.25),
			"one house signs, and a quarter of the bar is full")
	_check(_faith.belief_pool == 0.0 and _faith.exposure == 0.0, "for nothing, and nobody saw it")
	_check(not wishes.of(block).is_true and favour.was_in(block), "but that was no word with them")
	_run(_breaches, 120.0)
	_check(is_equal_approx(_breaches.bar_of(office), 0.25), "the quarter stays for a Fixer")
	editor.open_cellar()
	await _frames(300)
	_check(favour.state == Favour.State.GONE and guest.written(_hq) == 1.0, "he writes the price and climbs out")
	editor.close()


func _test_level_two() -> void:
	print("Lv.2 rooms")
	_rich()
	var i := -1   # the biggest ordinary building, 5 by 5
	for index in _districts.block_members(_districts.block_of(_hq)):
		if not _districts.is_office(index) and _districts.places_of(index) == 25:
			i = index
	_check(_why(_hq, &"row_apartment", Vector2i(0, 1)) == "Opens with your first house", "one waits for the first house")
	_districts.take(i)
	_check(_rooms.unseen.has(_kind(&"row_apartment")), "which opens it")
	var places := {&"mail": Vector2i(0, 1), &"small_apartment": Vector2i(3, 4), &"cozy_apartment": Vector2i(3, 1)}
	_check(_why(i, &"cozy_apartment", places[&"cozy_apartment"]) == "Opens with your first block", "they wait for the first block")
	for index in _districts.block_members(_districts.block_of(_districts.keys[0])):
		_districts.join(index)
	_check(_rooms.unseen.has(_kind(&"laundry")) and _rooms.unseen.has(_kind(&"normal_apartment")),
			"which opens two")
	_check(_rooms.unseen.has(_kind(&"cozy_apartment")), "and the one its office held")
	_check(_rooms.holder_of(_kind(&"clothing")) == _districts.keys[5] and _why(i, &"clothing", Vector2i(0, 0)) != "",
			"what another office holds stays closed")
	_free(5)
	_check(_rooms.holder_of(_kind(&"clothing")) < 0, "until that one is won")
	for id: StringName in places:
		_check(_rooms.place(i, _kind(id), places[id]), "%s fits" % id)
	_run(_economy, 61.0)
	var sum := _economy.sum_of(i)
	_check(sum.residents == 3 and is_equal_approx(sum.points, 55.0), "with no laundry the better home gives half")
	_check(sum.skilled == 0, "and its people do only the plain jobs")
	_rooms.place(i, _kind(&"laundry"), Vector2i(0, 2))
	_rooms.place(i, _kind(&"clothing"), Vector2i(0, 0))
	_run(_economy, 1.0)
	sum = _economy.sum_of(i)
	_check(sum.residents == 5 and sum.skilled == 3 and is_equal_approx(sum.points, 90.0), "with it, all of it")
	var shop: BuildingLayout.Piece = _rooms.layout_of(i).pieces[-1]
	_check(shop.kind.id == &"clothing" and shop.skilled == 3 and shop.working == 4,
			"the laundry takes a plain worker, the shop's better jobs the better people (%d, %d)" % [shop.skilled, shop.working])
	_check(is_equal_approx(sum.money, 4.2 * 4.0 / 7.0), "and it earns for the share of them")
	var free := Economy.Hands.new()
	free.skilled = 3
	var staff := free.staff(_kind(&"corner"))
	_check(staff.plain == 2 and free.skilled == 1, "a better worker can do a plain job")
	_check(free.staff(_kind(&"stationery")).skilled == 1, "and never the other way round")


func _test_tags() -> void:
	print("The tags")
	var key := _districts.keys[1]
	_check(_ids(_districts.start_building()) == [&"rooms", &"floors"], "the headquarters: rooms, a floor")
	_check(_ids(_districts.buildings[key]) == [&"win", &"hire"], "a closed office: both ways")
	_check(_ids(_districts.buildings[_plain_building()]) == [&"sign"], "a neighbour: sign it over")
	_check(_menus.choose(&"win", _districts.buildings[key]) and _pull.target == _districts.block_of(key), "the tag aims the pull")


func _test_screens() -> void:
	print("What the player sees")
	var flags: NeedFlags = _main.get_node("HUD/Desk/Flags")
	_run(_economy, 1.0)
	_rooms.remove(_hq, Vector2i(2, 0))
	_rooms.place(_hq, _kind(&"small_apartment"), Vector2i(0, 0))
	_check(flags.is_flagged(_districts.start_building()), "a home without its mail room puts up a sign")
	_rooms.place(_hq, _kind(&"mail"), Vector2i(2, 0))
	_check(_economy.fitted or flags.is_flagged(_districts.start_building()), "it stays until the office stands too")
	_rooms.place_anywhere(_hq, _kind(&"office"))
	_check(not flags.is_flagged(_districts.start_building()), "and then goes")
	var editor: RoomEditor = _main.get_node("RoomEditor")
	editor.open(_districts.start_building())
	await _frames(3)
	_check(editor.visible, "the editor opens")
	editor.close()
	_check(not get_viewport().disable_3d, "and gives the city back")


## The Secretary speaks of a house while the player is in another one.
func _test_link() -> void:
	var said: SaidLine = _main.get_node("Said")
	var editor: RoomEditor = _main.get_node("RoomEditor")
	var there := _districts.planned_buildings()
	editor.open(there[1])
	Voice.say_as(_main, &"secretary", "I know a house.", Voice.When.NOW, there[0])
	said._process(0.1)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = said.taken().get_center()
	said._input(press)
	_check(editor._index == _districts.index_of(there[0]), "a line about a house opens it from inside another one")
	editor.close()


## Three blocks taken: a clerk wants an office back, and gets it.
func _test_appeal_taken() -> void:
	print("City Hall appeals for a taken block")
	_rich()
	for k in 3:
		_districts.take(_districts.keys[k])
	_run(_appeals, 10.0)
	_check(_appeals.clerk == null, "not at once")
	_run(_appeals, 10.5)
	var office := _districts.appealed
	var building := _appeals.building()
	_check(_appeals.clerk != null and _districts.is_office(office) and _districts.is_yours(office)
			and office != _hq, "20 seconds later a clerk is after an office of yours")
	_check(is_equal_approx(_appeals.seconds_left(), 150.0) or _appeals.seconds_left() > 150.0,
			"he will be in 150 seconds on")
	_check(not _appeals.is_free() and _appeals.why_not_pay() != "", "he isn't paid before he is at the door")
	_appeals.clerk.age = 119.0
	_appeals.clerk.head_for(_appeals.city, BuildingBox.door_of(building))
	var walks := _appeals.clerk.seconds_to_door()
	_appeals.clerk.lie_down(1.0)
	_check(absf(_appeals.clerk.seconds_to_door() - walks) < 12.0, "off his feet his way is as long as before")
	_appeals.clerk.age = 0.0
	_appeals.clerk.head_for(_appeals.city, BuildingBox.door_of(building))
	var frame: DeskFrame = _main.get_node("HUD/Desk/Frame")
	_check(frame.is_quiet(building) and not frame.is_quiet(_districts.start_building()), "his block has no other label")
	var answers: AppealAnswers = _main.get_node("HUD/Desk/AppealAnswers")
	var tools: HandTools = _main.get_node("HandTools")
	tools._on_building_clicked({"collider": building}, Vector2.ZERO)
	_check(answers.visible and tools._mode == HandTools.Mode.NONE, "a click there gives the answers")
	answers.put_away()
	frame._process(0.1)
	var said: SaidLine = _main.get_node("Said")
	said._now = null
	said._next = null
	Voice.say_as(_main, &"secretary", "By the way.")
	_check(frame.is_rush() and said.is_free(), "with the clerk out the Secretary's news wait")
	Voice.say_as(_main, &"clerk", "I have an appointment.")
	_check(not said.is_free() and said._now.voice == &"clerk", "but his own words don't")
	said._later.clear()
	tools._on_building_clicked({"collider": _districts.buildings[_districts.keys[3]]}, Vector2.ZERO)
	_check(not answers.visible, "one elsewhere doesn't")
	_check(_rooms.settings.kinds.any(func(k: RoomKind) -> bool: return _rooms.holder_of(k) >= 0), "offices hold rooms")
	# A Rep answers him.
	for id: StringName in [&"mail", &"secret", &"rep_center"]:
		_rooms.place_anywhere(_hq, _kind(id))
	_run(_training, 90.0)
	await _frames(2)
	_check(_campaigns.why_not(office) == "" and _campaigns.send(office), "a Rep can be sent to the door")
	_check(_campaigns.crew_sent(office) == 1, "and is on his way")
	for rep: Citizen in _campaigns._crews[office]:
		await _walk_to(rep, rep.global_position)
	_appeals.clerk.arrived = true
	_run(_appeals, 9.0)
	_check(_appeals.clerk != null, "they talk for ten seconds")
	_run(_appeals, 1.5)
	_check(_appeals.clerk == null and _districts.appealed < 0 and _campaigns.crew_sent(office) == 0,
			"then he goes, and the Rep is free")
	# Again, and nobody answers.
	_rooms.place_anywhere(office, _kind(&"mail"))
	_rooms.place_anywhere(office, _kind(&"secret"))
	var plain := _district_house(office)
	_districts.take(plain)
	_districts.take(_districts.keys[3])
	_check(_rooms.holder_of(_kind(&"clothing")) >= 0, "after the fourth block the others still hold theirs")
	_check(_districts.holder_of(Districts.ENVELOPE) >= 0, "but for the envelope")
	_run(_training, 90.0)
	await _frames(2)
	_check(_population.agent_count == 2, "a second Fixer from that office")
	_appeals._waiting = 0
	_appeals._let_out(_districts.keys[6], office)
	_appeals.clerk.arrived = true
	_run(_appeals, 31.0)
	var block := _districts.block_of(office)
	_check(_districts.state_of(block) == Districts.State.CLOSED and not _districts.is_yours(office)
			and _districts.settled_count() == 3, "nobody answers: the office closes and doesn't count")
	_check(_districts.is_yours(plain), "who signed over stays yours")
	_check(_population.agent_count == 1, "its Fixer is gone")
	_check(_districts.held_at(office) == &"" and _rooms.reached == 4, "what was opened stays open")
	_check(is_equal_approx(_breaches.bar_of(building), 0.5), "the Fixer starts from half a bar")
	_run(_breaches, 120.0)
	_check(is_equal_approx(_breaches.bar_of(building), 0.5), "which waits for him")
	_check(_pull.why_not(block) != "", "the pull can't win it back")
	_economy.recount()
	_check(_economy.sum_of(office).money == 0.0 and _rooms.layout_of(office).pieces.size() >= 2,
			"its rooms stand still and wait")
	_districts.take(office)
	_check(_districts.settled_count() == 4 and _training.courses.size() == 1,
			"taken again it counts, and trains a new Fixer")
	_run(_appeals, 30.0)
	_check(_appeals.clerk == null, "winning a block again starts no appeal")


## Three blocks free: the homes answer, or one house is lost.
func _test_appeal_free() -> void:
	print("City Hall appeals for a free block")
	_rich()
	for k in 3:
		_free(k)
	_run(_appeals, 20.5)
	var house := _districts.appealed
	var block := _districts.block_of(house)
	_check(_appeals.is_free() and _districts.is_joined(house), "a clerk is after a house of a free block")
	_check(is_equal_approx(_appeals.points_needed(), maxf(_pull.whole_price(block), _appeals._pulled + 100.0))
			and _appeals.points_needed() >= _economy.points + 100.0, "the homes answer with 100 more than when he set out")
	_economy.points = _appeals.points_needed()
	_check(_appeals.homes_answer(), "and then they do")
	_run(_appeals, 0.5)
	_check(_appeals.clerk == null and _districts.settled_count() == 3 and _appeals.said_no == house, "they say no, and he turns round")
	_check(not _appeals.is_said(), "for a breath nobody hears it yet")
	var line: AnswerLine = _main.get_node("AnswerLine")
	line._timer = 0.0
	line._process(STEP)
	_check(line.multimesh.instance_count == _districts.block_members(block).size() - 1, "and his neighbours stand there")
	_run(_appeals, Appeals.S.breath_seconds)
	_check(_appeals.is_said(), "then it stands over the house")
	_run(_appeals, Appeals.S.said_seconds + 0.5)
	_check(_appeals.said_no < 0, "and that is that")
	_check(_appeals._resting == block and not _appeals._settled().has(block) and _appeals._settled().size() == 2,
			"for a while City Hall leaves that block alone")
	_run(_appeals, Appeals.S.rest_seconds)
	if _appeals.clerk:
		_appeals.clerk.free()
	_check(_appeals._resting < 0, "and then it doesn't")
	_economy.points = 0.0
	_faith.belief_pool = 150.0
	_appeals._let_out(_districts.keys[6], house)
	_appeals.clerk.arrived = true
	_check(_appeals.pay() and is_equal_approx(_faith.belief_pool, 50.0) and _appeals.clerk == null, "or a hundred papers do")
	_appeals._let_out(_districts.keys[6], house)
	_appeals.clerk.age = 241.0
	_run(_appeals, 0.5)
	_check(_appeals.clerk == null and _districts.is_joined(house), "after four minutes his office closes")
	_appeals._let_out(_districts.keys[6], house)
	_appeals.clerk.arrived = true
	_run(_appeals, 31.0)
	_check(not _districts.is_joined(house) and _districts.settled_count() == 2 and _districts.freed_count() == 2,
			"nobody answers: that house is lost and the block doesn't count")
	_check(not _appeals._settled().has(block) or _appeals._resting != block, "and it is no block to rest")
	_check(_pull.aim(block) and _pull.next_building() == house
			and is_equal_approx(_pull.needed_for(block), _pull.price() * _districts.block_members(block).size()),
			"the pull can win it back at the last building's price")
	_check(_asking(block).size() == (0 if _districts._asks[house] == 1 else 1), "the house that asks you still does")
	_districts.join(house)
	_check(_districts.settled_count() == 3 and _asking(block).size() == 1, "and it is free again")
	var asks: int = _asking(block)[0]
	var numbers: HouseNumbers = _main.get_node("HouseNumbers")
	_check(_districts.number_of(asks) == 0, "a house that asks has no number")
	_rich()
	_rooms.place_anywhere(asks, _kind(&"mail"))
	_check(_districts.number_of(asks) == 2 and numbers._labels.has(asks), "with your first room there it gets one")
	_districts.lose(asks)
	_check(not numbers._labels.has(asks), "City Hall takes it off")
	_districts.join(asks)
	_check(_districts.number_of(asks) == 2 and numbers._labels.has(asks), "and it comes back with the house")


## An ordinary house in the block of office `index`.
func _district_house(index: int) -> int:
	for i in _districts.block_members(_districts.block_of(index)):
		if i != index:
			return i
	return -1


## A block somebody has signed for keeps its price; the others say what they will ask.
func _test_kept_price() -> void:
	print("Prices that are agreed")
	var signed := _districts.block_of(_districts.keys[0])
	var plain := _districts.block_of(_districts.keys[2])
	_pull.aim(signed)
	_districts.join(_pull.next_building(signed))
	var size := _districts.block_members(plain).size()
	_check(_pull.price_words(plain) == Pull.UI.price_ahead % [40 * size, 55 * size], "while one is won the others say what they ask after it")
	_check(_pull.price_words(signed) == "", "and that one doesn't")
	_free(5)
	_check(is_equal_approx(_pull.price(signed), 40.0) and is_equal_approx(_pull.price(plain), 55.0),
			"another block won: who has signed keeps the price, the others ask more")
	_appeals._let_out(_districts.keys[6], _district_house(_districts.keys[5]))
	_appeals.clerk.age = 239.0
	_check(_appeals.is_too_late() and is_equal_approx(_appeals.seconds_left(), 1.0), "a clerk whose office closes first is too late")


## With the third block won the others say what they want, and half of each waits for it.
func _test_wishes() -> void:
	print("The wishes")
	var wishes: Wishes = _main.get_node("Wishes")
	var help: WishHelp = _main.get_node("HUD/Desk/WishHelp")
	wishes.set_physics_process(false)
	_rich()
	_rooms.place_anywhere(_hq, _kind(&"mail"))
	_free(0)
	_run(wishes, 1.0)
	_check(wishes.all.is_empty(), "nobody asks for anything after the first block")
	_free(1)
	_run(wishes, 1.0)
	_check(wishes.all.size() == 1 and wishes.all.values()[0].kind.sort in [WishKind.Sort.ROOMS, WishKind.Sort.FULL_HOUSE]
			and _districts.borders_open(wishes.all.keys()[0]), "after the second one block asks for something easy")
	var early: int = wishes.all.keys()[0]
	_free(5)   # the one that holds the Clothing Shop
	_run(wishes, 1.0)
	var words := 0
	var kinds := {}
	for block in wishes.all:
		words += int(wishes.of(block).kind.sort == WishKind.Sort.WORD)
		kinds[wishes.of(block).kind.id] = true
	_check(wishes.all.size() == 4 and kinds.size() == 4 and words == 1 and wishes.all.has(early),
			"four blocks, four wishes, one of them a word")
	var block := -1
	var other := -1
	for b in wishes.all:
		if wishes.of(b).kind.sort == WishKind.Sort.ROOMS and block < 0:
			block = b
		elif wishes.of(b).kind.sort != WishKind.Sort.LAWN:
			other = b
	var wish := wishes.of(block)
	for b: int in [block, other]:   # as if both could be chosen
		_pull.targets.append(b)
	_pull._set_targets(_pull.targets)
	_economy.points = 5000.0
	var half := wishes.anyway(block)
	_check(is_equal_approx(_pull.share_of(block), 2500.0), "both have their half of the pull")
	while _districts.joined_in(block) < half:
		_districts.join(_pull.next_building(block))
	_check(wishes.holds_back(block) and _pull.share_of(block) == 0.0 and _pull.share_of(other) == 5000.0,
			"half have signed: the rest waits, and the pull goes to the other block")
	_run(_pull, 200.0)
	_check(_districts.joined_in(block) == half and _pull.why_not_form(block) != "", "nobody else signs, not for papers either")
	var petition: Petition = _main.get_node("HUD/Desk/Petition")
	petition.open_for(block)
	petition._process(0.0)
	_check(petition.visible and petition._button() == Rect2() and petition._button_at(petition._wish_button().get_center()) == Petition.Part.WISH,
			"its petition has one button: what they want")
	var editor: RoomEditor = _main.get_node("RoomEditor")
	_check(help.why_not(block) == "" and help.go(block) and editor.visible and editor._view.ghost == _kind(wish.kind.room),
			"which opens a house with that room in the hand")
	editor.close()
	petition.open_for(block)
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	petition._unhandled_input(esc)
	_check(not petition.visible, "Esc puts the petition away")
	for n in wishes.missing(wish.kind):
		_rich()
		if not _rooms.place_anywhere(_hq, _kind(wish.kind.room)):
			var house: int = Array(_districts.block_members(_districts.block_of(_hq))).filter(func(i: int) -> bool: return _campaigns.why_not_sign(i) == "" and not StageProfile.now().tenants.has(i) and _rooms.first_place(i, _kind(wish.kind.room)).x >= 0)[0]
			_districts.take(house)
			_check(_rooms.place_anywhere(house, _kind(wish.kind.room)), "the room they want fits")
	_run(wishes, 1.0)
	_economy.points = 5000.0
	_check(wish.is_true and wishes.is_glad(block) and is_equal_approx(_pull.join_seconds(block), 10.0),
			"it stands: they sign ten seconds apart")
	_run(_pull, 10.5)
	_check(_districts.joined_in(block) == half + 1, "and the first of them does")
	await _frames(2)
	var full := wishes.settings.kind(&"full_house")
	wishes._give(other, full)
	wishes.of(other).before -= 1   # as if one house had been filled since
	_run(wishes, 1.0)
	_check(not wishes.of(other).is_true and wishes.says(other) == full.last, "two full houses are wanted: one is there, one more to go")
	wishes.of(other).before -= 1
	_run(wishes, 1.0)
	_check(wishes.of(other).is_true, "and with the second they have it")
	for id in wishes.all.keys():
		_free(_districts.keys.find(_districts.office_of(id)))
	_check(wishes.all.is_empty(), "a block that is won wants nothing any more")


## Where the player paid the Fixer too, the last name waits for their word.
func _test_last_name() -> void:
	print("The last name")
	_rich()
	var sheet: LastName = _main.get_node("HUD/Desk/LastName")
	var block := _districts.block_of(_districts.keys[1])
	var office := _districts.buildings[_districts.keys[1]]
	var last := _to_the_last(block)
	_breaches.do_favour(office, 0.1)
	_check(not _pull.asks_last(block), "a favour is nothing to be lost")
	_breaches._worked[office] = true
	_check(_pull.asks_last(block) and _pull.would_sign(office) == 0, "an order the player paid for is")
	var houses := _districts.block_members(block).size()
	_check(_breaches.let_in(office) == 0.0, "names fill nothing of his bar before that")
	_breaches._count_names(office)
	_breaches._count_names(office)
	_check(is_equal_approx(_breaches.bar_of(office), 0.1 + 0.333 * (houses - 1) / houses) and _breaches.let_in(office) > 0.2,
			"then every name fills its share of a third, once")
	_run(_pull, 200.0)
	_check(_districts.joined_in(block) == _districts.block_members(block).size() - 1 and _pull.asking() == block,
			"the last name waits, however long")
	_pull.sign_another(office)
	_check(not _districts.is_joined(last), "nor does it sign because of the Fixer")
	_check(_ids(office) == [&"last"] and _pull.is_pulling(block) and not _pull.is_waiting(block), "its tag asks what becomes of it")
	_check(_pull.share_once_true(_districts.block_of(_districts.keys[2])) == _economy.points, "it keeps no pull from another block")
	await _frames(20)
	_check(sheet.visible, "the sheet opens by itself")
	sheet._since = 1.0
	_press(sheet, sheet._card(LastName.Way.TAKE).get_center())
	_check(not sheet.visible and _pull.targets.is_empty() and _breaches.bar_of(office) > 0.0
			and _districts.joined_in(block) == _districts.block_members(block).size() - 1, "taken: the petition stops, nobody and nothing is lost")
	_pull.aim(block)
	_run(_pull, 1.0)
	_check(_pull.waits_last(block), "asked again, they wait again")
	sheet.open_for(block)
	sheet._since = 1.0
	_press(sheet, sheet._card(LastName.Way.SIGN).get_center())
	_check(_districts.state_of(block) == Districts.State.FREE and not _pull.asks_last(block), "signed: the block is free")


func _press(on: Control, at: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = at
	on._gui_input(click)


## All of `block` but one have signed, and the homes pull at it with all it takes; the one that is left.
func _to_the_last(block: int) -> int:
	_pull.targets.append(block)
	_pull._set_targets(_pull.targets)
	while _districts.block_members(block).size() - _districts.joined_in(block) > 1:
		_districts.join(_pull.next_building(block))
	_economy.points = 5000.0
	return _pull.next_building(block)


## A word with the office: every part of the Fixer's bar has one house sign, also of those who wait.
func _test_word() -> void:
	print("A word")
	var wishes: Wishes = _main.get_node("Wishes")
	wishes.set_physics_process(false)
	_rich()
	for id: StringName in [&"mail", &"secret"]:
		_rooms.place_anywhere(_hq, _kind(id))
	_run(_training, 31.0)
	await _frames(2)
	for k in [0, 1, 5]:
		_free(k)
	_run(wishes, 1.0)
	var block := -1
	for b in wishes.all:
		if wishes.of(b).kind.sort == WishKind.Sort.WORD:
			block = b
	_pull.targets.append(block)
	_pull._set_targets(_pull.targets)
	while not wishes.holds_back(block):
		_districts.join(_pull.next_building(block))
	var half := _districts.joined_in(block)
	var office := _districts.buildings[_districts.office_of(block)]
	var help: WishHelp = _main.get_node("HUD/Desk/WishHelp")
	_check(_breaches.has_fixer(office) or help.go(block), "the button sends the Fixer")
	await _walk_to(_breaches.fixer_at(office).body, BuildingBox.door_of(office))
	_economy.points = 0.0
	var quiet: FixerAction = _breaches.actions_at(office).filter(func(a: FixerAction) -> bool: return not a.loud)[0]
	_check(_breaches.act(office, quiet), "he has a quiet word")
	_run(_breaches, _breaches.settings.seconds(quiet) + 1.0)
	_check(wishes.of(block).is_true and _districts.joined_in(block) == half + 1, "that was what they wanted, and one signs for the quarter")
	_rich()
	var money := _treasury.money
	var papers := _faith.belief_pool
	_check(_breaches.act(office, quiet) and _treasury.money + _faith.belief_pool < money + papers, "he is at another order")
	var left := {}
	_breaches.left_alone.connect(func(_b: Node3D, who: Resident) -> void: left[who] = true)
	while _districts.state_of(block) == Districts.State.CLOSED:
		_districts.join(_pull.next_building(block))
	_check(left.size() == 1 and not _breaches.has_fixer(office), "the last house signs first: he goes home")
	_check(is_equal_approx(_treasury.money, money) and is_equal_approx(_faith.belief_pool, papers), "and what he was at isn't charged")


## What free blocks do to their street by themselves, and a tag whose block is won meanwhile.
func _test_street() -> void:
	print("Their street")
	var life: StreetLife = _main.get_node("StreetLife")
	var tools: HandTools = _main.get_node("HandTools")
	var office := _districts.buildings[_districts.keys[0]]
	_districts.open_key(_districts.keys[0])
	tools._open({"collider": office}, Vector2(600, 300))
	_check(tools.is_open(), "an open office has a tag")
	_economy.in_city = true
	for k in 6:
		_free(k)
	_check(not tools.is_open(), "which closes once its block is won")
	(_main.get_node("BlockParty") as BlockParty).clear()
	for n in 400:
		life._process(StreetLife.TICK)
		(_main.get_node("BlockParty") as BlockParty).clear()
		(_main.get_node("Said") as SaidLine)._process(10.0)
	var blocks: Array = range(6).map(func(k: int) -> int: return _districts.block_of(_districts.keys[k]))
	_check(blocks.map(life.thing_of) == range(6), "every free block does one thing, one after another")
	_check(life.sights().size() == 6, "and each can be flown to")
	_check(_population.priest.strays == life.settings.strays * 6.0, "and the Secretary comes out farther each time")
	var saved := life.to_save()
	await _open()
	life = _main.get_node("StreetLife")
	for k in 6:
		_free(k)
	life._waiting.clear()
	life.from_save(saved)
	await _frames(4)
	_check(life.thing_of(blocks[1]) == StreetLife.Thing.CAFE and _main.get_node("StreetCafe").get_child_count() == 1
			and (_main.get_node("StreetChalk") as StreetChalk).multimesh.instance_count > 1
			and (_main.get_node("RoofBand") as RoofBand)._players.size() == 3 and _main.get_node("PaintedDoor").get_child_count() == 1,
			"a saved city has it all")
	for k in _districts.keys:
		var block := _districts.block_of(k)
		var spans := (_main.get_node("StreetLines") as StreetLines).spans_of(block)
		var roof := (_main.get_node("RoofBand") as RoofBand).roof_in(block)
		var door := (_main.get_node("PaintedDoor") as PaintedDoor).place_in(block).origin
		_check(spans.size() >= 2 and spans.all(func(s: StreetLines.Span) -> bool: return s.length() < life.settings.line_longest)
				and not _districts.is_office(_districts.index_of(roof)) and _districts.block_of(_districts.index_of(roof)) == block
				and door.distance_to(_districts.buildings[k].global_position) < 90.0,
				"%s has room for washing, a band and a painted door" % _districts.key_name(k))
	var photo := StreetPhoto.new(life.sights())
	_main.add_child(photo)
	_check(photo.visible, "and the certificate a photograph")
	photo.free()


## A block you took gets one of the god's three decrees; the same again is bigger in all that have it.
func _test_edicts() -> void:
	print("The decrees")
	var edicts: Edicts = _main.get_node("Edicts")
	var show: EdictShow = _main.get_node("EdictShow")
	var cards: EdictCards = _main.get_node("HUD/Desk/EdictCards")
	var fans: EdictFans = _main.get_node("HUD/Desk/EdictFans")
	_economy.in_city = true
	for k in _districts.keys:
		var ground := BlockGround.new(_districts, _districts.block_of(k), edicts.settings.out)
		var tall := ground.tall_place(4.0)
		_check(ground.length > 40.0 and not ground.corners(2.8, 13.0).is_empty()
				and ground.place(ground.door).origin.distance_to(BuildingBox.door_of(ground.house)) < BlockGround.NEAR
				and tall.distance_to(BuildingBox.door_of(ground.house)) < 60.0, "there is a way round the block of the %s" % _districts.key_name(k))
	var blocks: Array = range(4).map(func(k: int) -> int: return _districts.block_of(_districts.keys[k]))
	_free(3)
	_check(edicts.waiting.is_empty(), "a free block isn't asked")
	for index in _districts.block_members(blocks[0]):
		_districts.take(index)
	_check(edicts.waiting == [blocks[0]] and fans.visible and not cards.visible, "one you took is, once the party is over")
	(_main.get_node("BlockParty") as BlockParty).clear()
	(_main.get_node("Said") as SaidLine)._now = null
	(_main.get_node("Said") as SaidLine)._next = null
	cards._timer = 0.0
	cards._process(1.0)
	_check(cards.visible and not fans.visible and (_main.get_node("HUD/Desk/Frame") as DeskFrame).is_taken(), "then the cards are up")
	cards._point(Edicts.Edict.STATUE)
	_check(show._ghosts.size() == 1, "the hand on one shows its ghost")
	cards._since = 1.0
	_press(cards, cards._later().get_center())
	_check(not cards.visible and fans.visible and show._ghosts.is_empty(), "later: they wait at the edge")
	cards.go_to(blocks[0])
	cards._since = 1.0
	_press(cards, cards._card(Edicts.Edict.STATUE).get_center())
	_check(edicts.edict_of(blocks[0]) == Edicts.Edict.STATUE and not fans.visible and show._stands[blocks[0]].keys() == [1], "a click, and it stands")
	_check(cards._quiet.is_hushed(), "and the desk makes room for it")
	cards._process(60.0)
	_check(not cards._quiet.is_hushed(), "until it stands")
	for k: int in [1, 2]:
		for index in _districts.block_members(blocks[k]):
			_districts.take(index)
		_check(edicts.choose(blocks[k], Edicts.Edict.STATUE), "the same again")
	_check(edicts.level(Edicts.Edict.STATUE) == 3 and show._stands[blocks[0]].keys() == [2, 3] and show._pointing.size() == 3, "is bigger everywhere")
	_check(not edicts.choose(blocks[0], Edicts.Edict.QUEUE), "a block has one")
	var saved := edicts.to_save()
	await _open()
	edicts = _main.get_node("Edicts")
	for k: int in [0, 1, 2]:
		for index in _districts.block_members(blocks[k]):
			_districts.take(index)
	edicts.from_save(saved)
	var tallest := (_main.get_node("EdictShow") as EdictShow).best_sight()
	_check(tallest != null and tallest.caption != "", "the largest is what the certificate's photograph shows")
	_check(edicts.waiting.is_empty() and (_main.get_node("EdictShow") as EdictShow)._stands[blocks[2]].keys() == [2, 3], "a saved city has them all")
	for part: int in [1, 2, 3]:
		for edict: Edicts.Edict in [Edicts.Edict.STAMP, Edicts.Edict.QUEUE]:
			_check(not (_main.get_node("EdictShow") as EdictShow)._build(blocks[1], edict, part, false).is_empty(), "every part of the others can be built")
	(_main.get_node("EdictShow") as EdictShow)._stamp_everybody()
	var inspector := _inspectors.send_to(_districts.buildings[_districts.keys[0]])
	_check(not inspector.find_children("*", "EdictThing", true, false).is_empty(), "and an inspector wears the stamp")


## Nobody shouts what was shouted before, while there is something else to shout.
func _test_shouts() -> void:
	var shouts: Shouts = _main.find_children("*", "Shouts", true, false)[0]
	var lines: Array = Shouts.S.shouts_of(&"hat")
	var heard := {}
	Voice._heard.clear()
	for k in lines.size():
		var who := Node3D.new()
		_main.add_child(who)
		shouts._pick(who, lines)
		heard[who.get_meta(&"said")[0]] = true
		who.free()
	_check(heard.size() == lines.size(), "every line is heard once before any comes again")


## A paper hidden by somebody else while the desk is laid down is there again afterwards.
func _test_quiet_desk() -> void:
	var desk := Control.new()
	var paper := Control.new()
	desk.add_child(paper)
	add_child(desk)
	var quiet := QuietDesk.new(desk)
	QuietDesk.set_solid(paper, 0.0)
	quiet.hush([], 0.01)
	QuietDesk.set_solid(paper, 1.0)
	quiet.settle()
	_check(is_zero_approx(paper.modulate.a), "it stays down with the desk")
	quiet.speak(0.01)
	quiet.settle()
	_check(is_equal_approx(paper.modulate.a, 1.0) and not quiet.is_hushed(), "and comes back with it")
	desk.free()


## The empty plots of the two big blocks: whose they are, what stands there, and who visits.
func _test_plots() -> void:
	var plots: Plots = _main.get_node("Plots")
	var s := plots.settings
	var park := s.kind(&"park")
	var mall := s.kind(&"mall")
	var school := s.kind(&"school")
	var health := s.kind(&"health")
	_rich()
	_check(plots.all.size() == 2 and s.kinds.size() == 4, "two blocks have an empty plot, for one of four kinds")
	_check(not plots.asks(0) and not plots.build(0, 0, park), "City Hall's plot is reserved")
	var papers: PlotPapers = _main.get_node("HUD/Desk/Plots")
	papers.press((_main.get_node("PlotLawns") as PlotLawns).lawns[0])
	_check(papers._refuses > 0.0 and papers._choosing < 0, "a click on that lawn is answered: not yours yet")
	var held: HeldCards = _main.get_node("HUD/Desk/Held")
	_check(held.title_at(_districts.office_of(plots.all[0].block)) == HeldCards.S.held_lawn,
			"its office shows the empty lawn")
	var price := _pull.full_price()
	_check(is_equal_approx(_pull.price(plots.all[0].block), price * Pull.S.plot_share)
			and is_equal_approx(_pull.price(_districts.block_of(_districts.keys[0])), price),
			"a house there asks less, for the lawn")
	_free(plots.all[0].block - 1)
	_check(plots.asks(0) and _asking(plots.all[0].block).is_empty(), "won, the lawn asks what goes there, and no house does")
	var idle := 0
	for i in _districts.block_members(plots.all[0].block):
		idle += _economy.living_in(i)
	var pull := _economy.points
	var money := _treasury.money
	_check(plots.gain_to_be(0, park) == 60.0 and plots.build(0, 0, park), "the first piece of a park")
	_check(is_equal_approx(_economy.points, pull + 60.0) and is_equal_approx(_treasury.money, money - 200.0),
			"costs $200 and pulls 60")
	_check(plots.why_not(0, 1, mall) != "" and plots.why_not(0, 0, park) != "", "one kind on a plot, a piece in a place")
	_treasury.money = 1200.0
	for place in [2, 1, 3]:
		plots.build(0, place, park)
	_check(is_zero_approx(_treasury.money), "the next cost 300, 400 and 500")
	_rich()
	var visitors := plots.all[0].pieces.map(func(p: Plots.Piece) -> int: return p.visitors)
	_check(visitors[0] == 80 and visitors[2] == 80 and visitors[1] == mini(idle - 160, 80)
			and visitors.reduce(func(a: int, b: int) -> int: return a + b, 0) == mini(idle, 320), "the older pieces fill first")
	_check(is_equal_approx(plots.gain_of(0), 60.0 * mini(idle, 320) / 80.0), "and each gives as much as it is full")
	_free(0)
	_economy.recount()
	_check(is_equal_approx(plots.gain_of(0), 240.0), "people of another free block come too")
	# The second block is taken: only its own people.
	var office := _districts.office_of(plots.all[1].block)
	_districts.open_key(office)
	_districts.take(office)
	_check(plots.asks(1) and plots.why_not(1, 0, park) == s.have_one, "every kind stands once")
	_check(plots.build(1, 0, school) and is_equal_approx(plots.haste(), 1.05), "a school makes everything faster")
	_check(is_equal_approx(plots.taking(), 1.0), "but the Reps at an office no more than that")
	money = _treasury.money
	_check(plots.take_out(1, 0) and is_equal_approx(_treasury.money, money + 200.0) and plots.asks(1),
			"taken out at once it pays all of it back, and the plot is empty again")
	_check(plots.undo_left(1) > 0.0 and plots.undo() and plots.all[1].kind == school, "undone")
	plots._physics_process(31.0)
	money = _treasury.money
	_check(plots.take_out(1, 0) and is_equal_approx(_treasury.money, money + 100.0), "later it pays half")
	_check(plots.price_of(1, 0, school) == 100.0 and plots.price_of(1, 1, school) == 200.0, "and can go back for that")
	_check(plots.build(1, 1, health) and is_equal_approx(plots.taking(), 1.2), "rested Reps")
	var bars: TakeoverBars = _main.get_node("HUD/Desk/Bars")
	_check(bars._helped(75.0, true) == "  {health}-15 s" and bars._helped(75.0) == "", "over an office it says what they save, over a house nothing")
	_check(plots.undo_left(1) == 0.0, "nothing to undo once another kind stands there")
	_districts.lose(office)
	_economy.recount()
	_check(is_equal_approx(plots.taking(), 1.0) and plots.all[1].count() == 1 and not plots.take_out(1, 1),
			"while City Hall has the block it stands still")
	_test_mall(plots, mall)


## In a third city's worth of shops: every open one pulls.
func _test_mall(plots: Plots, mall: PlotKind) -> void:
	for place in Plots.PLACES:
		plots.take_out(0, place)
	_check(plots.build(0, 0, mall) and plots.gain_of(0) == 4.0 * _economy.open_shops(), "a mall pulls with every shop")
	var house := _plain_building()
	_districts.take(house)
	var before := _economy.open_shops()
	for id: StringName in [&"mail", &"small_apartment", &"corner"]:
		_check(_rooms.place_anywhere(house, _kind(id)), "%s in house %d" % [id, house])
	_check(_economy.open_shops() == before + 1 and plots.gain_of(0) == 4.0 * (before + 1), "one more shop, 4 more")


func _test_end() -> void:
	print("The end of the district")
	_rich()
	_rooms.place_anywhere(_hq, _kind(&"mail"))
	_rooms.place_anywhere(_hq, _kind(&"small_apartment"))
	_run(_economy, 70.0)
	for k in 5:
		if k == 2:
			_districts.take(_districts.keys[k])
		else:
			_free(k)
	_check(not _districts.is_won() and _districts.has_closed(), "five blocks are not enough")
	var pencil: Pencil = _main.get_node("Pencil")
	var secret := _kind(&"secret")
	_treasury.money = 0.0
	pencil.draw(_hq, secret, _rooms.settings.cellar_chalk[&"secret"])
	_rich()
	pencil._physics_process(20.0)
	_check(pencil.line.size() == 1 and pencil.is_asking(pencil.line[0]), "with one block to go a Secret Office isn't built without a word")
	_check(pencil.put_next(pencil.line[0].drawing), "a click says yes")
	pencil._physics_process(20.0)
	_check(pencil.line.is_empty(), "and it is built")
	var last := _districts.keys[6]
	var inspector := _inspectors.send_to(_districts.start_building())
	var houses := Array(_districts.block_members(_districts.block_of(_districts.keys[5])))
	for i: int in houses.slice(1):
		_districts.join(i)
	_economy.in_city = false
	_pull._go_on(houses[0], 1.0)
	_check(not _districts.is_joined(houses[0]) and not _districts.is_won(), "the last house waits while the player is in one")
	var photo: LastPhoto = (_main.get_node("RoomEditor") as RoomEditor)._last
	_pull._set_targets([_districts.block_of(houses[0])] as Array[int])
	_check(photo._due() == houses[0], "and sends a photograph")
	_appeals.said_no = houses[1]
	_appeals._said_left = 1.0
	photo._look()
	_check(photo.shows() == houses[1] and photo._is_done, "a house that sent City Hall away has one too")
	photo.put_away()
	photo._is_done = false
	_appeals.said_no = -1
	_economy.in_city = true
	_pull._go_on(houses[0], 0.1)
	_check(_districts.is_won() and _districts.left_office() == last and not _districts.has_closed(),
			"with the sixth the last office gives up")
	_check(_districts.settled_count() == 6, "which counts for nobody")
	_check(inspector._goes_home and _inspectors.send_to(_districts.start_building()) == null, "no inspector is left")
	_check(_menus.items(_districts.buildings[last]).is_empty(), "and nothing to do there")
	var farewell: Farewell = _main.get_node("Farewell")
	farewell.begin()
	await _frames(3)
	farewell.skip()
	await _frames(3)
	var sheet: Certificate = farewell._papers.get_child(1)
	_check(farewell.is_on() and sheet.is_freedom(), "five free of six: the certificate says Freedom")
	_test_stamps()
	farewell.keep_playing()
	_check(not farewell.is_on() and (_main.get_node("HUD") as CanvasLayer).visible and farewell.to_save(),
			"the city goes on, and it is not shown again")
	_check(FarewellSettings.new().line_for(2) == FarewellSettings.new().line_for(1), "the Secretary has a line for each end")


## What this city earned, and that it stays for the next one.
func _test_stamps() -> void:
	var path := "user://test_stamps.cfg"
	var stamps: Stamps = _main.get_node("Stamps")
	_check(stamps.won_at > 0.0 and stamps.housed() > 0, "the certificate knows when, and how many live here")
	_check(not stamps.is_earned(Stamps.Stamp.ALL_FREE) and not stamps.is_earned(Stamps.Stamp.ALL_OURS),
			"five and one is neither all free nor all ours")
	_check(stamps.is_earned(Stamps.Stamp.TWO_AT_ONCE), "two blocks came over in one minute")
	stamps.won_at = Stamps.F.lunch_at + 1.0
	_check(not stamps.is_earned(Stamps.Stamp.BEFORE_LUNCH), "after 25 minutes it is past lunch")
	stamps.won_at = Stamps.F.lunch_at
	var before := stamps.thrown
	stamps._on_released(_population.priest.body if _population.priest else null, 9.0)
	_check(stamps.thrown == before, "only inspectors count as thrown")
	stamps._pigeon = false
	stamps.file(path)
	_check(stamps.fresh.has(Stamps.Stamp.BEFORE_LUNCH) and Stamps.all_earned(path) == stamps.fresh, "what it earned is filed")
	stamps._pigeon = true
	stamps.file(path)
	_check(not stamps.fresh.has(Stamps.Stamp.NO_PIGEON_HARMED) and Stamps.all_earned(path).has(Stamps.Stamp.NO_PIGEON_HARMED)
			and Stamps.earned_in(Stamps.Stamp.NO_PIGEON_HARMED, path) == (_main as City).district_name(), "one earned before stays, with its city")
	_check(Stamps.F.played_line(9, 0, 12) == "9 people housed. 12 minutes.", "nobody thrown: the line says nothing of it")
	DirAccess.remove_absolute(path)


# --- Helpers ---

func _kind(id: StringName) -> RoomKind:
	return _rooms.settings.kind(id)


## The first place for `kind` in building `index` that leaves the ground floor free.
func _upstairs(index: int, kind: RoomKind) -> Vector2i:
	var layout := _rooms.layout_of(index)
	for y in range(1, layout.rows):
		for x in layout.columns:
			if layout.fits(kind, Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _why(index: int, id: StringName, origin: Vector2i) -> String:
	return _rooms.why_not(index, _kind(id), origin)


func _rich() -> void:
	_treasury.money = PLENTY
	_faith.belief_pool = PLENTY


## Everybody in the block of office `k` comes over.
func _free(k: int) -> void:
	for i in _districts.block_members(_districts.block_of(_districts.keys[k])):
		_districts.join(i)


## An ordinary building of your block that isn't yours yet, and has no tenants.
func _plain_building() -> int:
	for i in _districts.block_members(_districts.block_of(_hq)):
		if not _districts.is_yours(i) and not StageProfile.now().tenants.has(i):
			return i
	return -1


func _ids(building: Node3D) -> Array:
	return _menus.items(building).map(func(tag: Dictionary) -> StringName: return tag.id)


func _asking(block: int) -> Array:
	return Array(_districts.block_members(block)).filter(_districts.asks)


func _far(a: int, b: int) -> float:
	return _districts.buildings[a].global_position.distance_to(_districts.buildings[b].global_position)


## Let an inspector live for `seconds`.
func _live(inspector: Inspector, seconds: float) -> void:
	for n in roundi(seconds / STEP):
		inspector._physics_process(STEP)


## `system` lives through `seconds`.
func _run(system: Node, seconds: float) -> void:
	if "_timer" in system:
		system._timer = 0.0
	for n in roundi(seconds / STEP):
		system._physics_process(STEP)


## Whether a Rep set down a few metres before the front of office `key` is taken to mean it.
func _is_taken_near(key: int) -> bool:
	var office := _districts.buildings[key]
	var rep := _population.free_reps()[0]
	var was := rep.body.global_position
	rep.body.global_position = office.to_global(Vector3(0.0, 0.0, -BuildingBox.size_of(office).z / 2.0 - 6.0))
	var meant := Population.nearest_of(rep.body.global_position, _population.work_of(rep))
	rep.body.global_position = was
	return meant == office


## The hand lifts `body` and sets him down at `spot`.
func _carry(body: Citizen, spot: Vector3) -> void:
	body.on_grabbed()
	_run(_breaches, 1.0)
	body.global_position = Vector3(spot.x, 0.05, spot.z)
	body._from_hand = true
	body._stand_up()
	await _frames(1)


## No walk to wait for: `body` is at `spot`, his errand's door.
func _walk_to(body: Citizen, spot: Vector3) -> void:
	body.global_position = spot
	body._errand_route.clear()
	body.errand_arrived = true
	await _frames(2)


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	_failures += int(not ok)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
