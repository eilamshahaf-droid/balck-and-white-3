extends Node
## Checks the house that comes along to the next district (the Designer's workers-brief.md, step W3): which
## can be chosen, how it stands there, its licence, the gifts of Freedom and Control, and that a saved city
## keeps all of it.
##
## Run headless:
##   godot --headless --fixed-fps 60 --path . res://tests/along_test.tscn
## Prints one line per check and exits with code 1 if any failed.

const MAIN := preload("res://scenes/main.tscn")
const PATH := "user://along_test.save"
const PLENTY := 100000.0

var _main: Node3D
var _districts: Districts
var _rooms: Rooms
var _economy: Economy
var _population: Population
var _pull: Pull
var _failures := 0


func _ready() -> void:
	await _test_packing()
	await _test_free()
	await _test_saved()
	await _test_control()
	await _test_light()
	await _test_stray()
	Carried.choose(null)
	StageProfile.choose(StageProfile.FIRST)
	await _open()
	_check(_districts.carried < 0 and _districts.heard < 0, "nothing comes along to the first district")
	_check(_rooms.layout_of(_districts.headquarters).pieces.is_empty(), "and nothing stands in its headquarters")
	print("ALONG TEST: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _open(stage := StageProfile.FIRST) -> void:
	if _main:
		_main.free()
	StageProfile.choose(stage)
	_main = MAIN.instantiate()
	add_child(_main)
	await _frames(20)
	_districts = _main.get_node("Districts")
	_rooms = _main.get_node("Rooms")
	_economy = _main.get_node("Economy")
	_population = _main.get_node("Population")
	_pull = _main.get_node("Pull")
	(_main.get_node("Inspectors") as Inspectors).next_in = PLENTY
	_economy.in_city = true
	(_main.get_node("Treasury") as Treasury).money = PLENTY
	(_main.get_node("Faith") as Faith).belief_pool = PLENTY


## W3.1 and what is packed.
func _test_packing() -> void:
	Carried.choose(null)
	await _open()
	for k in StageProfile.now().free_to_win:
		for i in _districts.block_members(_districts.block_of(_districts.keys[k])):
			_districts.join(i)
	await _frames(5)
	var asked := range(_districts.buildings.size()).filter(_districts.asks)
	for id: StringName in [&"mail", &"small_apartment", &"small_apartment"]:
		_rooms.place_anywhere(asked[0], _rooms.settings.kind(id))
	_rooms.place_anywhere(asked[1], _rooms.settings.kind(&"small_apartment"))
	_rooms.place_anywhere(_districts.headquarters, _rooms.settings.kind(&"mail"))
	while _rooms.place_anywhere(_districts.headquarters, _rooms.settings.kind(&"small_apartment")):   # half empty it would be no plan
		(_main.get_node("Treasury") as Treasury).money = PLENTY
	_rooms.layout_of(asked[1]).looked_at = 500.0
	await _frames(60)
	var choice := HouseChoice.new(_districts, _rooms, _economy, _main.get_node("CameraRig"), _main.get_node("GodHand"),
			(_main.get_node("RoomEditor") as RoomEditor).photographer())
	add_child(choice)
	_check(choice.houses() == ([asked[1], asked[0]] as Array[int]),
			"the houses you planned can come, the one you worked on longest first; not the headquarters (%s)" % [choice.houses()])
	var chosen: Array[int] = []
	choice.chosen.connect(func(index: int) -> void: chosen.append(index))
	(_main.get_node("GodHand") as GodHand).carried_to.emit(_districts.start_building())
	_check(chosen.is_empty(), "somebody has to stay: a click on the headquarters takes nothing")
	(_main.get_node("GodHand") as GodHand).carried_to.emit(_districts.buildings[asked[0]])
	_check(chosen == ([asked[0]] as Array[int]), "a click on a house takes it")
	choice.free()
	_check((_main.get_node("GodHand") as GodHand).carried == null, "and the hand is free again")
	var packed := Packing.carry(asked[0], _districts, _rooms, true)
	_check(packed.how == Carried.How.FREEDOM and packed.plans.size() == 2, "it says how it ended, and has the plans of the others")
	Carried.choose(Carried.from_save(bytes_to_var(var_to_bytes(packed.to_save()))))


## W3.3 to W3.8, after Freedom.
func _test_free() -> void:
	await _open(StageProfile.of(StageProfile.FIRST).next)
	var house := _districts.carried
	_check(house >= 0 and _districts.number_of(house) == 2, "it stands there, as number 2")
	_check(_districts.city.address_of(house) == Carried.now().house.address, "with its old address (%s)" % _districts.city.address_of(house))
	_check(_rooms.layout_of(house).pieces.size() == Carried.now().house.layout.rooms.size(), "and all of its rooms")
	_check(_economy.points == 0.0 and _economy.sum_of(house).money == 0.0 and _economy.sum_of(house).paperwork == 0.0,
			"until a block is won it earns nothing, pulls nothing and costs nothing")
	_check(_economy.living_in(house) > 0, "but its people live there")
	var decrees: Decrees = _main.get_node("Decrees")
	_check(not decrees.issue(&"floors", _districts.buildings[house]), "it gets no more floors")
	_check((_main.get_node("Seals") as Seals).of(house) == null, "and has no seal")
	_check_early()
	var heard := _districts.heard
	_check(heard >= 0 and _districts.asks(heard) and _districts.plans(heard), "a neighbour has heard about you, and asks from the start")
	_check(not _districts.is_yours(heard) and _districts.joined_in(_districts.block_of(heard)) == 0, "which doesn't count for its block")
	var order := _pull.order_of(_districts.block_of(heard))
	_check(order[-1] == heard, "it joins last of all")
	_check(_population.agent_count == 0, "no Fixer comes after Freedom")
	for i in order:
		_districts.join(i)
	await _frames(60)
	_check(_economy.sum_of(house).points > 0.0, "the first block won, its homes pull (%d)" % _economy.sum_of(house).points)
	_check(not _districts.is_unlicensed(house) and _districts.asks(heard), "its licence is good, and the neighbour still asks")
	_districts.take(_districts.keys[1])
	_check(not HousePlan.all_for(_districts.keys[1], _rooms, _economy).is_empty(), "the plan of the last headquarters lies in the first office you take")


## Three rooms stand in the headquarters, and the rest of the last one lies there in pencil.
func _check_early() -> void:
	var pencil: Pencil = _main.get_node("Pencil")
	var home := _districts.headquarters
	var layout := _rooms.layout_of(home)
	var ids := layout.pieces.map(func(p: BuildingLayout.Piece) -> StringName: return p.kind.id)
	_check(ids == [&"small_apartment", &"mail", &"office"], "three rooms stand in the headquarters (%s)" % [ids])
	var last: Array = Carried.now().home.rooms
	_check(last.any(func(r: Dictionary) -> bool: return r.kind == &"mail" and r.origin == layout.pieces[1].origin),
			"the mail room where it was in the last one")
	_check(layout.pieces.all(func(p: BuildingLayout.Piece) -> bool: return _rooms.money_back(p) == 0.0), "they give no money back")
	_check(_economy.fitted, "so the first step is done")
	var drawn := pencil.remembered.size()
	_check(drawn > 2 and drawn == layout.remembered.size() and pencil.is_remembered(home), "the rest lies there in thin pencil (%d)" % drawn)
	_run(pencil, 90.0)
	_check(pencil.line.is_empty() and layout.pieces.size() == 3, "nothing of it is built by itself")
	var sum := 0.0
	for plan in pencil.remembered:
		sum += pencil.rooms.money_of(plan.drawing.kind)
	_check(sum > 0.0 and pencil.price_of_remembered().x == sum, "and the button says what all of it costs ($%d)" % sum)
	var one := pencil.remembered[0].drawing
	_check(pencil.take_up(one) and pencil.next().drawing == one, "a click has one built")
	_run(pencil, 2.0)
	_check(pencil.line.is_empty() and pencil.remembered.size() == drawn - 1 and layout.pieces.size() == 4, "and only that one")
	_check(pencil.why_not(home, pencil.remembered[0].drawing.kind, pencil.remembered[0].drawing.origin) == "", "the others take no place")
	pencil.draw(home, pencil.remembered[0].drawing.kind, pencil.remembered[0].drawing.origin)
	_check(pencil.remembered.size() == drawn - 2, "drawn over, one is rubbed out")
	pencil.rub_out(pencil.line[0].drawing)
	pencil.forget()
	_check(pencil.remembered.is_empty() and layout.remembered.is_empty() and layout.pieces.size() == 4, "one click rubs out the rest")
	var secret := _rooms.settings.kind(&"secret")
	pencil.remember(home, [{"kind": &"secret", "origin": _rooms.first_place(home, secret), "age": 99.0}] + last)   # and for the save
	_check(pencil.remembered.size() > 2 and pencil.remembered[-1].drawing.kind == secret and pencil.remembered[0].drawing.kind.money <= 300.0,
			"the Secret Office is drawn last, however old it is")


func _run(node: Node, seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		node._physics_process(1.0 / 60.0)


func _test_saved() -> void:
	var saving: Saving = _main.get_node("Saving")
	var before: Dictionary = bytes_to_var(var_to_bytes(saving.state()))
	_check(saving.write(PATH), "the city can be written")
	var header := Saving.look(PATH)
	var house := _districts.carried
	Carried.choose(Carried.from_save(header.carried))
	await _open(header.stage)
	saving = _main.get_node("Saving")
	saving.restore(Saving.read(PATH))
	DirAccess.remove_absolute(PATH)
	_check(_districts.carried == house and not _districts.is_unlicensed(house), "it stands in the saved city, its licence good")
	for piece: String in ["districts", "rooms", "along", "pencil"]:
		_check(before[piece] == bytes_to_var(var_to_bytes(saving.state()))[piece], "%s comes back as it was" % piece)


## After Control: a Fixer until the first block is won.
func _test_control() -> void:
	Carried.now().how = Carried.How.CONTROL
	await _open(StageProfile.now().id)
	var along: Along = _main.get_node("Along")
	_check(_population.agent_count == 1 and along.fixer != null and _districts.heard < 0, "after Control one Fixer comes along, and nobody asks")
	var office := Array(_districts.keys).filter(func(i: int) -> bool: return _districts.borders_open(_districts.block_of(i)))[0] as int
	var breaches: Breaches = _main.get_node("Breaches")
	_check(breaches.send(_districts.buildings[office]), "he can be sent to an office with no Secret Office built")
	_districts.take(office)
	await _frames(roundi((Along.S.fixer_stays + 1.0) * 60.0))
	_check(_population.agent_count == 0 and along.fixer == null, "and he goes once the first block is won")


func _test_light() -> void:
	Carried.now().house = {}
	Carried.now().how = Carried.How.FREEDOM
	await _open(StageProfile.now().id)
	_check(_districts.carried < 0 and _districts.heard >= 0, "whoever travels light has no house, but the gift")


func _test_stray() -> void:
	Carried.choose(StageProfile.now().stray.carried())
	await _open(StageProfile.now().id)
	var house := _districts.carried
	_check(house >= 0 and _districts.heard >= 0, "a stray house follows who starts in the second district, and a neighbour has heard")
	_check(_rooms.layout_of(house).pieces.size() == StageProfile.now().stray.rooms.size() + 1, "with all of its rooms")
	_check(_rooms.tenant_of(house) == StageProfile.now().stray.tenant, "and somebody in it")
	_check(_rooms.layout_of(_districts.headquarters).pieces.size() == 3 and (_main.get_node("Pencil") as Pencil).line.is_empty(),
			"three rooms stand in the headquarters, and there is nothing to remember")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
