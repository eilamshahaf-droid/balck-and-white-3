extends Node
## Checks the wishes that ask for one house nobody has planned yet (the Designer's after-0.47.0.md, part 2), in the
## real main scene of the second district: which are given out and to whom, what makes each true, the line that says
## what to do next, that nobody is sent to a house it can't be done in, and that a saved city keeps them.
##
## Run headless:
##   godot --headless --fixed-fps 60 --path . res://tests/house_test.tscn
## Prints one line per check and exits with code 1 if any failed.

const MAIN := preload("res://scenes/main.tscn")
const PLENTY := 10000.0

var _main: Node3D
var _districts: Districts
var _rooms: Rooms
var _wishes: Wishes
var _index := 0             # a house of four floors, three places on each
var _layout: BuildingLayout
var _failures := 0


func _ready() -> void:
	StageProfile.choose(StageProfile.of(StageProfile.FIRST).next)
	_main = MAIN.instantiate()
	add_child(_main)
	await _frames(30)
	_districts = _main.get_node("Districts")
	_rooms = _main.get_node("Rooms")
	_wishes = _main.get_node("Wishes")
	(_main.get_node("Inspectors") as Inspectors).next_in = PLENTY
	(_main.get_node("Economy") as Economy).in_city = true
	(_main.get_node("Treasury") as Treasury).money = PLENTY
	(_main.get_node("Appeals") as Appeals).set_process(false)
	_find_house()
	_test_view()
	_test_quiet()
	_test_shops()
	_test_alike()
	_test_solver()
	await _test_given()
	await _test_granted()
	await _test_others()
	print("HOUSE TEST: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


## One in the headquarters' block with its stairs at the right of every floor, without its seal.
func _find_house() -> void:
	for i in _districts.block_members(_districts.block_of(_districts.headquarters)):
		if i != _districts.headquarters:
			_districts.take(i)
	for kind in _rooms.settings.kinds:   # nothing is locked for this
		kind.after_blocks = 0
	_index = range(_districts.buildings.size()).filter(func(i: int) -> bool: return not _districts.is_key(i) \
			and _districts.block_of(i) == _districts.block_of(_districts.headquarters) \
			and i != _districts.headquarters and not _districts.is_guest(i))[0]
	_layout = _rooms.layout_of(_index)
	_layout.seal = null
	_layout.columns = 4
	_layout.rows = 4
	_layout.stairs = PackedInt32Array([3, 3, 3, 3])


func _test_view() -> void:
	_clear()
	_check(_says(&"view") == "Add a Cozy Apartment", "a view: first the flat")
	var flat := _put(&"cozy_apartment", 0, 0)
	_check(_says(&"view") == "Move it to the top floor" and _wishes.rule.todo(_kind(&"view"), _index).about == [flat], "then up with it")
	_layout.pieces.clear()
	flat = _put(&"cozy_apartment", 1, 2)
	_check(_says(&"view") == "Nobody has moved in yet" and _gap(&"view") == HouseRule.PENDING, "then somebody has to live there")
	flat.living = 1
	_check(_says(&"view") == "" and _gap(&"view") == 0, "and that is a flat with a view")


func _test_quiet() -> void:
	_clear()
	_fill_differently()
	_check(_says(&"quiet") == "Take the Barber Shop out", "quiet: a shop has to go")
	_layout.pieces = _layout.pieces.filter(func(p: BuildingLayout.Piece) -> bool: return p.kind.sort != RoomKind.Sort.SHOP)
	_check(_says(&"quiet") == "Fill 3 more places", "then its places want filling")
	_put(&"small_apartment", 0, 0)
	_check(_says(&"quiet") == "Fill 1 more place", "to the last one")
	_put(&"mail", 2, 0)
	_check(_gap(&"quiet") == 0, "and it is quiet")


func _test_shops() -> void:
	_clear()
	_check(_says(&"two_shops") == "Add two shops", "two shops: none is there")
	var one := _put(&"corner", 0, 0)
	_check(_says(&"two_shops") == "Add one more shop", "one is")
	_put(&"corner", 1, 0)
	_check(_says(&"two_shops") == "Swap one Corner Shop" and _wishes.rule.todo(_kind(&"two_shops"), _index).about.size() == 2, "two alike don't count")
	_layout.pieces.clear()
	_layout.pieces.append(one)
	one.working = 2
	var barber := _put(&"barber", 1, 0)
	barber.working = 2
	_check(_says(&"two_shops") == "Barber Shop needs 2 more people", "an empty chair is no shop")
	barber.working = 3
	_check(_says(&"two_shops") == "Barber Shop needs 1 more person", "nor is half of one")
	barber.working = 4
	_check(_gap(&"two_shops") == 0, "both open, and they are two")
	barber.open = false
	_check(_says(&"two_shops") == "Open the Barber Shop", "a closed one isn't")


func _test_alike() -> void:
	_clear()
	_check(_says(&"alike") == "Fill 12 more places", "none alike: an empty house wants filling")
	_put(&"small_apartment", 0, 0)
	_put(&"small_apartment", 0, 1)
	_check(_says(&"alike") == "Swap one Small Apartment" and _wishes.rule.todo(_kind(&"alike"), _index).about.size() == 2, "two alike: one has to go")
	_clear()
	_fill_differently()
	_check(_gap(&"alike") == 0, "six rooms, six kinds, and no place left")


func _test_solver() -> void:
	_clear()
	_layout.seal = FloorSeal.new(0, _rooms.settings.kind(&"mail"), Vector2i.ZERO)
	_check(_says(&"alike") == "Open the sealed floor" and _gap(&"alike") < HouseRule.NEVER, "nine places without a shop can't differ: the seal has to go")
	_layout.seal = null
	var wide := BuildingLayout.new()
	wide.columns = 5
	wide.rows = 5
	wide.stairs = PackedInt32Array([2, 2, 1, 1, 1])
	var kinds: Array[RoomKind] = _rooms.settings.kinds.filter(func(k: RoomKind) -> bool:
		return k.where != RoomKind.Where.OFFICE and k.id != &"shrine")
	var none: Array[BuildingLayout.Piece] = []
	var began := Time.get_ticks_usec()
	_check(not AlikeSolver.new().can_fill(wide, kinds, none, 5), "twenty places can't be filled without two alike")
	print("     in %.1f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	_check(AlikeSolver.new().can_fill(_layout, kinds, none, 5), "twelve can")
	_check(not AlikeSolver.new().can_fill(_layout, kinds, none, 9), "but not with nine rooms")


## With the third block won the two hardest go to the smallest blocks, and one wants a word.
func _test_given() -> void:
	_clear()
	for k in _districts.keys:
		if _districts.settled_count() < 3 and _districts.state_of(_districts.block_of(k)) == Districts.State.CLOSED:
			for i in _districts.block_members(_districts.block_of(k)):
				_districts.join(i)
	await _frames(60)
	var asked: Array[int] = []
	for block in _wishes.all:
		if _wishes.of(block).kind.sort == WishKind.Sort.HOUSE:
			asked.append(block)
	_check(asked.size() == 2, "two blocks want a house nobody has planned")
	if asked.size() == 2:
		asked.sort_custom(func(a: int, b: int) -> bool: return _wishes.of(a).kind.rule > _wishes.of(b).kind.rule)
		_check(_districts.block_members(asked[0]).size() <= _districts.block_members(asked[1]).size(), "the harder one where fewer wait")
	_check(_wishes.all.values().any(func(w: Wishes.Wish) -> bool: return w.kind.sort == WishKind.Sort.WORD), "one still wants a word")


## Built, the wish is true, in the planner and for good; the button opens the house that is nearest to it.
func _test_granted() -> void:
	var block: int = _wishes.all.keys()[0]
	_wishes._give(block, _kind(&"alike"))
	_clear()
	_put(&"small_apartment", 0, 0)
	await _frames(30)
	var help: WishHelp = _main.get_node("HUD/Desk/WishHelp")
	_check(_wishes.of(block).nearest >= 0 and help.why_not(block) == "" and help.go(block), "the petition's button opens a house")
	var editor: RoomEditor = _main.get_node("RoomEditor")
	editor.open_for(_districts.buildings[_index], block)
	await _frames(30)
	var note: WishNote = _main.find_children("*", "WishNote", true, false)[0]
	_check(note.visible, "the wish lies beside it")
	var saved := _wishes.to_save()
	_layout.pieces.clear()
	_fill_differently()
	await _frames(40)
	_check(_wishes.of(block).is_true and note.visible and note._granted == block, "the house is there, and the tick is on the wish")
	var said: SaidLine = _main.get_node("Said")
	_check(said._now != null and said._now.words == _kind(&"alike").cheer, "somebody calls down which wish that was")
	_clear()
	await _frames(30)
	_check(_wishes.of(block).is_true, "once and for good")
	_wishes.from_save(saved)
	_check(_wishes.of(block).kind == _kind(&"alike") and not _wishes.of(block).is_true, "a saved city still waits for it")


## Both blocks the homes pull at wait for their wish: the Secretary says once that others don't.
func _test_others() -> void:
	(_main.get_node("RoomEditor") as RoomEditor).close()
	var pull: Pull = _main.get_node("Pull")
	var news: SecretaryNews = (_main.get_node("HUD/Desk/Mission") as MissionCard).news
	var open: Array[int] = []
	for block in _wishes.all:
		if pull.why_not(block) == "":
			open.append(block)
	_check(open.size() >= 3, "there are blocks to turn to (%d)" % open.size())
	pull._set_targets(open.slice(0, 2) as Array[int])
	_check(news._other_block() < 0, "nobody waits yet")
	for block in pull.targets:
		_wishes._give(block, _kind(&"quiet"))
		while _districts.joined_in(block) < _wishes.anyway(block):
			_districts.join(pull.next_building(block))
	await _frames(5)
	_check(pull.targets.all(_wishes.holds_back) and open.slice(2).has(news._other_block()), "both wait, another one wouldn't")
	news._told_others = false
	var saved := news.to_save()
	news._tell_of(news._other_block())
	_check((_main.get_node("HUD/Desk/Wishes") as WishCards)._nod_left > 0.0, "and its card nods")
	news._told_others = true
	news.from_save(saved)
	_check(not news._told_others and not saved.told_others, "whether that was said is saved")
	await _test_open_paper(_districts.buildings[_districts.office_of(open[0])])


## An open paper changes sides only when mouse or city moved.
func _test_open_paper(office: Node3D) -> void:
	var paper: OpenPaper = _main.get_node("HUD/Desk/Open")
	(_main.get_node("CameraRig") as GodCamera).fly_to(office.global_position, true)
	await _frames(3)
	paper.building = office
	paper.by_hand = true
	paper._side = -1
	var narrow := Vector2(200.0, 260.0)
	var wide := Vector2(420.0, 160.0)
	var r := paper.place(office, wide, narrow)
	_check(r.size == wide or r.size == narrow, "it is laid out one way or the other")
	for side in OpenPaper.SIDES * 2:
		paper._side = side
		paper._lies = Rect2()
		r = paper.place(office, wide, narrow)
		_check(paper._side == side and r.size == (wide if side < OpenPaper.SIDES else narrow), "with the mouse at rest it stays on side %d" % side)


## Six kinds, every place taken.
func _fill_differently() -> void:
	_put(&"barber", 0, 0)
	_put(&"corner", 2, 0)
	_put(&"row_apartment", 0, 1)
	_put(&"normal_apartment", 0, 2)
	_put(&"mail", 1, 2)
	_put(&"cozy_apartment", 1, 2)


func _put(id: StringName, x: int, y: int) -> BuildingLayout.Piece:
	return _layout.add(_rooms.settings.kind(id), Vector2i(x, y))


func _clear() -> void:
	_layout.pieces.clear()


func _kind(id: StringName) -> WishKind:
	return _wishes.settings.kind(id)


func _says(id: StringName) -> String:
	return _wishes.rule.todo(_kind(id), _index).words


func _gap(id: StringName) -> int:
	return _wishes.rule.gap(_kind(id), _index)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	_failures += int(not ok)
