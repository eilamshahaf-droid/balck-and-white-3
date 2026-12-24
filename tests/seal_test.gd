extends Node
## Checks the second district in the real main scene: its profile and map, and the floors City
## Hall sealed there (Seals; the Designer's workers-brief.md, part B, whose rule numbers are
## used here): where they are, what can't be done on them, both ways to open one, what is behind
## it, what is seen of it in the planner and on the street, that a saved city keeps them, and that
## they all fall when City Hall gives up.
##
## Run headless:
##   godot --headless --fixed-fps 60 --path . res://tests/seal_test.tscn
## Prints one line per check and exits with code 1 if any failed.

const MAIN := preload("res://scenes/main.tscn")
const PATH := "user://seal_test.save"
const PLENTY := 100000.0

var _main: Node3D
var _districts: Districts
var _rooms: Rooms
var _seals: Seals
var _faith: Faith
var _failures := 0


func _ready() -> void:
	StageProfile.choose(StageProfile.of(StageProfile.FIRST).next)
	await _open()
	_test_district()
	_test_where()
	_test_building()
	_test_opening()
	await _test_planner()
	await _test_saved()
	await _test_inspectors()
	await _test_falling()
	StageProfile.choose(StageProfile.FIRST)
	await _open()
	_check(_seals.on.is_empty(), "the first district has no seals")
	print("SEAL TEST: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _open() -> void:
	if _main:
		_main.free()
	_main = MAIN.instantiate()
	add_child(_main)
	await _frames(20)
	_districts = _main.get_node("Districts")
	_rooms = _main.get_node("Rooms")
	_seals = _main.get_node("Seals")
	_faith = _main.get_node("Faith")
	(_main.get_node("Treasury") as Treasury).money = PLENTY


func _test_district() -> void:
	_check(StageProfile.now().id == &"workers" and _districts.keys.size() == 7, "the second district has seven offices")
	var factories := 0
	var ordinary := 0
	for i in _districts.buildings.size():
		var layout := _rooms.layout_of(i)
		if not _districts.is_office(i):
			ordinary += 1
			factories += int(layout.columns == 6 and layout.rows == 3)
	_check(absi(factories * 2 - ordinary) <= 2, "half of its houses are factories (%d of %d)" % [factories, ordinary])
	_check(_kind(&"laundry").title != "" and not _rooms.is_locked(_kind(&"laundry")), "the laundry is open from the start")


## B1, B9: one in every house but the headquarters, another floor from house to house.
func _test_where() -> void:
	var all := range(_districts.buildings.size()).filter(func(i: int) -> bool: return i != _districts.headquarters and not _districts.is_gift(i))
	_check(all.all(func(i: int) -> bool: return _seals.of(i) != null) and _seals.of(_districts.headquarters) == null and _seals.of(_districts.gift) == null,
			"every house has a sealed floor, not the headquarters or the Shrine's")
	var first := (_main.get_node("Campaigns") as Campaigns).next_in(_districts.block_of(_districts.headquarters))
	_check(_seals.of(first).row > 0, "the first to sign over has it over the ground floor")
	_check(all.all(func(i: int) -> bool:
			var seal := _seals.of(i)
			var on_ground := seal.row == 0 and not _districts.is_office(i)
			return (seal.kind.id == &"stationery") == on_ground or seal.kind.id == &"small_apartment"),
			"a Stationery Shop on the ground floor, a home on the others")
	_check(all.all(func(i: int) -> bool:
			var seal := _seals.of(i)
			return seal.kind.cells_at(seal.origin).all(func(c: Vector2i) -> bool:
				return c.y == seal.row and c.x < _rooms.layout_of(i).columns and not _rooms.layout_of(i).is_stairs(c))),
			"and all of it stands on that floor, off the stairs")


## B2, B5, B7.
func _test_building() -> void:
	var i := _house(1)
	var layout := _rooms.layout_of(i)
	var seal := _seals.of(i)
	_check(_rooms.why_not(i, _kind(&"small_apartment"), seal.origin) == _rooms.settings.sealed_refusal,
			"nothing can be built on a sealed floor")
	_check(range(layout.columns).all(func(x: int) -> bool: return not layout.is_free(Vector2i(x, seal.row))),
			"and it has no free place")
	var decrees: Decrees = _main.get_node("Decrees")
	_faith.belief_pool = PLENTY
	_check(not decrees.issue(&"floors", _districts.buildings[i]), "no floor more while it is sealed")
	var plan := HousePlan.new()
	plan.layout = BuildingLayout.new()
	plan.layout.columns = layout.columns
	plan.layout.rows = layout.rows
	plan.layout.stairs = layout.stairs.duplicate()
	plan.layout.draw_in(_kind(&"small_apartment"), seal.origin)
	_check(not (_main.get_node("Pencil") as Pencil).draw_house(i, plan), "builders build nothing on it")
	_seals.open(i)
	_check(decrees.issue(&"floors", _districts.buildings[i]), "opened, it takes a floor more")


## B4, B6, B9.
func _test_opening() -> void:
	_check(_seals.price() == 90.0, "the first opened with papers cost 60, the next costs 90")
	_faith.belief_pool = 89.0
	_faith.exposure = 0.2
	var i := _house(1)
	var seal := _seals.of(i)
	_check(not _seals.open(i) and _seals.of(i) != null, "one paper short it stays shut")
	_check(_seals.tear(i) and is_equal_approx(_faith.exposure, 0.5), "torn by hand it costs 30% exposure")
	_check(_faith.belief_pool == 89.0 and _seals.price() == 90.0, "and no papers, nor does the price rise")
	var room := _rooms.layout_of(i).piece_at(seal.origin)
	_check(room != null and room.kind == seal.kind and room.runs() and room.found, "the room behind it is yours")
	var money := (_main.get_node("Treasury") as Treasury).money
	_check(_rooms.remove(i, seal.origin) and (_main.get_node("Treasury") as Treasury).money == money,
			"taken out it gives no money back")
	_faith.exposure = 0.7
	_check(not _seals.tear(_house(1)), "from 70% exposure they are watching")
	_check(not _seals.open(_districts.keys[0]), "a house that isn't yours can't be opened")


	var filed := _seals.filed
	_seals.filed = 9
	_check(_seals.price() == 180.0, "and none costs more than 180")
	_seals.filed = filed


func _test_planner() -> void:
	var editor: RoomEditor = _main.get_node("RoomEditor")
	_faith.exposure = 0.1
	var i := _house(1)
	editor.open(_districts.buildings[i])
	await _frames(3)
	var view: DollhouseView = editor._view
	var paper := view.shape.slot(_seals.of(i).origin)
	view.point_to(paper.position + Vector2.ONE * 6.0)
	_check(view.seal_under() == SealPainter.On.PAPER, "the planner has the paper over that floor")
	view.take_paper(paper.position)
	_check(not view.pull_paper(paper.position + Vector2(view.shape.house().size.x * 0.2, 0.0)), "pulled a little it holds")
	view.let_go_of_paper()
	view.take_paper(paper.position)
	_check(view.pull_paper(paper.position + Vector2(view.shape.house().size.x * 0.5, 0.0)), "pulled further it tears")
	view.let_go_of_paper()
	editor.close()


func _test_saved() -> void:
	_faith.belief_pool = 100.0
	var saving: Saving = _main.get_node("Saving")
	_check(saving.write(PATH), "the city is written to a file")
	var left := _seals.to_save()
	var rooms_left := _rooms.to_save()
	await _open()
	(_main.get_node("Saving") as Saving).restore(Saving.read(PATH))
	_check(_seals.to_save() == left, "its seals come back, and their price")
	_check(_rooms.to_save() == rooms_left, "and the rooms that were behind the others")
	_check(range(_districts.buildings.size()).all(func(i: int) -> bool:
			var marked := _districts.buildings[i].has_meta(Seals.MARK)
			return _rooms.layout_of(i).seal == _seals.of(i) and marked == (_seals.of(i) != null)),
			"in the rooms and on the houses too")
	DirAccess.remove_absolute(PATH)


## Two from the start, never more than three; from the second mark on they come sooner.
func _test_inspectors() -> void:
	var inspectors: Inspectors = _main.get_node("Inspectors")
	_faith.exposure = 0.1
	_check(inspectors.at_once() == 2 and not inspectors.is_hurried(), "two inspectors at a time")
	_check(inspectors.brings(0.3) == 3, "a loud thing would bring a third")
	_faith.exposure = 0.95
	_check(inspectors.at_once() == 3 and inspectors.is_hurried(), "never more than three")
	inspectors.next_in = 0.0
	await _frames(30)
	_check(is_equal_approx(roundf(inspectors.next_in / 5.0) * 5.0, 90.0), "but every 90 seconds")
	_check(inspectors.out.size() == 3, "three are out")
	inspectors.next_in = 0.0
	await _frames(30)
	_check(inspectors.out.size() == 3 and inspectors._waiting.size() == 3, "the others wait in their office")
	inspectors._remove(inspectors.out[0])
	await _frames(30)
	_check(inspectors.out.size() == 3 and inspectors._waiting.size() == 2, "until one is back")


## When City Hall gives up every seal comes off, also those saved half-way down the street.
func _test_falling() -> void:
	var fell: Array[int] = []
	_seals.fell.connect(func(index: int, _turn: int) -> void: fell.append(index))
	var mine := _house(0)
	var first_free := _districts.block_of(_districts.keys[1])
	for i in _districts.block_members(first_free):
		_districts.join(i)
	_check(Array(_districts.block_members(first_free)).any(func(i: int) -> bool: return _seals.of(i) != null),
			"a free block keeps its seals")
	for key in _districts.keys:
		for i in _districts.block_members(_districts.block_of(key)):
			if not _districts.is_won():
				_districts.join(i)
	await _frames(ceili((_seals.S.falls_after + 1.0) * 60.0))
	_check(_districts.is_won() and not fell.is_empty() and not _seals.on.is_empty(), "one after another falls")
	var saving: Saving = _main.get_node("Saving")
	_check(saving.write(PATH), "filed meanwhile")
	await _open()
	(_main.get_node("Saving") as Saving).restore(Saving.read(PATH))
	await _frames(60 * 30)
	_check(_seals.on.is_empty(), "all of them are off")
	var room := _rooms.layout_of(mine).pieces.filter(func(p: BuildingLayout.Piece) -> bool: return p.found)
	_check(_rooms.layout_of(mine).seal == null and room.size() == 1, "and the room behind yours is yours")
	_check((_main.get_node("SealPapers") as SealPapers)._papers.is_empty(), "no paper is left on the street")
	DirAccess.remove_absolute(PATH)


## A sealed ordinary house, yours now, with the seal on floor `least` or higher.
func _house(least: int) -> int:
	for i in _districts.buildings.size():
		if _seals.of(i) and _seals.of(i).row >= least and not _districts.is_office(i):
			if not _districts.is_yours(i):
				_districts.take(i)
			return i
	return -1


func _kind(id: StringName) -> RoomKind:
	return _rooms.settings.kind(id)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
