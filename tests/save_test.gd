extends Node
## Checks that a saved city comes back as it was (Saving): a city is played by hand in the
## real main scene (rooms, a floor, buildings signed over, an office taken, Reps and Fixers
## at work, one in training, a block coming over, an inspector out), written to a file, and
## put back over a new one; then the two are compared piece by piece, and both go on.
##
## Run headless:
##   godot --headless --fixed-fps 60 --path . res://tests/save_test.tscn
## Prints one line per check and exits with code 1 if any failed.

const MAIN := preload("res://scenes/main.tscn")
const PATH := "user://save_test.save"
const PLENTY := 100000.0

var _main: Node3D
var _failures := 0
var _taken := -1    # the office taken
var _won := -1      # the block coming over
var _opened := -1   # the office a Fixer works on
var _lost := -1     # a house of a free block that City Hall got back
var _asked := -1    # the free house that asked the player in
var _half := -1     # the block whose wish is half true


func _ready() -> void:
	await _open()
	await _play()
	var saving: Saving = _main.get_node("Saving")
	_check(saving.write(PATH), "the city is written to a file")
	var before: Dictionary = bytes_to_var(var_to_bytes(saving.state()))
	var header := Saving.look(PATH)
	var won := (_main.get_node("Districts") as Districts).settled_count()
	_check(header.fits and header.free + header.taken == won and header.version != "",
			"its header says what it is (%d free, %d taken)" % [header.free, header.taken])
	var roofs := _roofs()
	var rates := _rates()

	_main.free()
	await _open()
	saving = _main.get_node("Saving")
	var started := {}
	get_tree().node_added.connect(func(n: Node) -> void: started[n.get_class()] = true)
	saving.restore(Saving.read(PATH))
	_check(not started.has("AudioStreamPlayer") and not started.has("AudioStreamPlayer3D"),
			"putting it back makes no sound")
	_check(_main.get_node("HUD/Desk/Notes").get_child_count() == 0, "and floats no notes")
	var after: Dictionary = bytes_to_var(var_to_bytes(saving.state()))
	for piece: String in before:
		_check(_same(before[piece], after[piece]), "%s comes back as it was%s" % [piece,
				"" if _same(before[piece], after[piece]) else "\n  %s\n  %s" % [before[piece], after[piece]]])
	_check(_same(roofs, _roofs()), "the raised buildings stand as high as they did")
	_check(_same(rates, _rates()), "the takings are the same (%s)" % [rates])
	_check((_main.get_node("EdictShow") as EdictShow)._stands.size() == 1, "its statue stands")
	_check(not (after.street.done as Dictionary).is_empty(), "and the street of a free block keeps what its people did")
	await _go_on(before)
	await _win()

	var file := FileAccess.open(PATH, FileAccess.WRITE)
	header.format = Saving.FORMAT + 1
	file.store_var(header)
	file.close()
	_check(not Saving.look(PATH).fits and Saving.read(PATH).is_empty(),
			"a save this build can't read is known by its header and left alone")
	DirAccess.remove_absolute(PATH)
	print("SAVE TEST: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _open() -> void:
	_main = MAIN.instantiate()
	add_child(_main)
	await _frames(20)


func _play() -> void:
	var districts: Districts = _main.get_node("Districts")
	var rooms: Rooms = _main.get_node("Rooms")
	var population: Population = _main.get_node("Population")
	var campaigns: Campaigns = _main.get_node("Campaigns")
	var breaches: Breaches = _main.get_node("Breaches")
	var inspectors: Inspectors = _main.get_node("Inspectors")
	var pull: Pull = _main.get_node("Pull")
	var hq := districts.headquarters
	districts.take(StageProfile.now().tenants.keys()[0])   # a house with tenants
	_give()
	for id: StringName in [&"secret", &"rep_center", &"mail", &"office", &"small_apartment", &"small_apartment",
			&"small_apartment"]:
		_check(rooms.place_anywhere(hq, rooms.settings.kind(id)), "%s is fitted" % id)
	(_main.get_node("Decrees") as Decrees).issue(&"floors", districts.start_building())
	await _frames(60 * 70)   # the homes fill, the courses end, a neighbour signs over
	_give()
	_check(population.fixers().size() == 1 and population.free_reps().size() == 2, "a Fixer and two Reps are out")
	_taken = districts.keys[0]
	_opened = districts.keys[1]
	districts.open_key(_taken)
	districts.take(_taken)
	_give()
	for id: StringName in [&"mail", &"small_apartment", &"small_apartment", &"office", &"rep_center"]:
		rooms.place_anywhere(_taken, rooms.settings.kind(id))
	_won = districts.block_of(_opened)   # both ways at once
	for i in pull.order_of(_won).slice(0, 2):
		districts.join(i)
	for i in districts.block_members(districts.block_of(districts.keys[2])):
		districts.join(i)
	_asked = range(districts.buildings.size()).filter(districts.asks)[0]
	_check(rooms.place_anywhere(_asked, rooms.settings.kind(&"small_apartment")), "a home in the house that asked")
	(_main.get_node("Faith") as Faith).add_exposure(0.4)
	_check(inspectors.bury(), "a file is buried")
	await _frames(30)   # a building of the taken block is up next
	_check(pull.target == _won or pull.aim(_won), "the homes pull at a block")
	pull._done[pull.next_building()] = 0.4
	(_main.get_node("Knocks") as Knocks)._knocked[pull.next_building()] = true
	_check(campaigns.send(campaigns.next_in(districts.block_of(_taken))), "a Rep goes to a door")
	var key := districts.buildings[_opened]
	_check(breaches.send(key), "the Fixer goes to an office")
	breaches.fixer_at(key).body.global_position = BuildingBox.door_of(key)
	for i in 60:
		if not breaches.is_at(key):
			await _frames(30)
	_give()
	_check(breaches.act(key, breaches.actions_at(key)[0]), "the Fixer is at work")
	inspectors.send_to(districts.start_building())
	for i in districts.block_members(districts.block_of(districts.keys[2])):
		if i != _asked and not districts.is_office(i):
			_lost = i
	districts.lose(_lost)
	(_main.get_node("Appeals") as Appeals)._let_out(districts.keys[3], _taken)
	(_main.get_node("Stamps") as Stamps).thrown = 7
	var tapes: Tapes = _main.get_node("Tapes")
	tapes.put(_taken, tapes.choose(_taken))
	(_main.get_node("Treasury") as Treasury).money = 432.0
	(_main.get_node("Faith") as Faith).belief_pool = 87.0
	for id: StringName in [&"secret", &"mail"]:   # the first is too dear, so both wait
		var kind := rooms.settings.kind(id)
		_check((_main.get_node("Pencil") as Pencil).draw(_taken, kind, rooms.first_place(_taken, kind)) != null,
				"%s is pencilled in" % id)
	var pencil: Pencil = _main.get_node("Pencil")
	var plan := HousePlan.new()
	plan.layout = BuildingLayout.new()
	plan.layout.draw_in(rooms.settings.kind(&"mail"), Vector2i(0, 1))
	plan.layout.draw_in(rooms.settings.kind(&"small_apartment"), Vector2i(0, 2))
	var empty: int = districts.converted_buildings().map(districts.index_of).filter(
			func(i: int) -> bool: return pencil.draw_house(i, plan))[0]
	pencil.saving_for = pencil.line[0]
	pencil._next = pencil.line[1]
	_check(pencil.built_in(empty) == Vector2i(0, 2), "builders wait for the money too")
	var plots: Plots = _main.get_node("Plots")
	for i in districts.block_members(plots.all[1].block):
		districts.join(i)
	_give()
	_check(plots.build(1, 0, plots.settings.kind(&"park")) and plots.build(1, 3, plots.settings.kind(&"park")),
			"two pieces of a park stand in a free block")
	_check((_main.get_node("Edicts") as Edicts).choose(districts.block_of(_taken), Edicts.Edict.STATUE), "a decree for the block you took")
	var wishes: Wishes = _main.get_node("Wishes")
	_half = districts.block_of(districts.keys[4])
	wishes._give(_half, wishes.settings.kind(&"homes"))
	_check(districts.converted_buildings().map(districts.index_of).any(func(i: int) -> bool:
			return i != empty and rooms.place_anywhere(i, rooms.settings.kind(&"cozy_apartment"))), "a Cozy Apartment is fitted")
	breaches._bar[key] = 0.3   # somebody heard a word already
	breaches._told[key] = 1
	breaches._worked[key] = true
	(_main.get_node("Treasury") as Treasury).money = 432.0
	(_main.get_node("Faith") as Faith).belief_pool = 87.0
	var grants: Grants = _main.get_node("Grants")
	(_main.get_node("Faith") as Faith).belief_pool = 237.0
	grants.is_open = true
	_check(grants.apply(), "an application for a grant is on its way")
	var favour: Favour = _main.get_node("Favour")
	favour.office = key
	favour._set_state(Favour.State.GONE)
	(_main.get_node("Cabs") as Cabs)._is_paid = true
	(_main.get_node("Cabs") as Cabs)._was_said = true
	(_main.get_node("Surprise") as Surprise).used.append(districts.index_of(key))
	for n in 2:
		inspectors.send_to(districts.start_building())
	inspectors._waiting = [Inspectors.ANY]
	await _frames(120)
	_check(inspectors.out.size() == 3 and inspectors._waiting.size() == 1, "three inspectors are out, one waits")
	_check(wishes.missing(wishes.of(_half).kind) == 1, "a wish is half true")
	_check((_main.get_node("Appeals") as Appeals).clerk != null, "a clerk is after the office you took")
	_check((_main.get_node("Training") as Training).courses.size() == 1, "somebody is in training")


## The city that came back goes on: the Fixer finishes, the Rep gets to his door, the
## course ends and its Reps leave with their room.
func _go_on(before: Dictionary) -> void:
	var districts: Districts = _main.get_node("Districts")
	var breaches: Breaches = _main.get_node("Breaches")
	var population: Population = _main.get_node("Population")
	var rooms: Rooms = _main.get_node("Rooms")
	_check(breaches.doing_at(districts.buildings[_opened]) != null, "the work at hand is at hand again")
	var appeals: Appeals = _main.get_node("Appeals")
	_check(appeals.clerk != null and appeals.building() == districts.buildings[_taken], "the clerk is on his way again")
	_check(districts.was_won(districts.block_of(_lost)) and not districts.is_joined(_lost),
			"the house City Hall got back is still theirs")
	_check(districts.asks(_asked) and not districts.is_yours(_asked), "the house that asked is still theirs")
	var plots: Plots = _main.get_node("Plots")
	_check(plots.all[1].kind.id == &"park" and plots.all[1].count() == 2 and plots.gain_of(1) == 120.0,
			"the park is there, and visited")
	var tapes: Tapes = _main.get_node("Tapes")
	_check(tapes.on.has(_taken) and not tapes.on[_taken].piece.runs() and tapes.on[_taken].piece.taped > 60.0,
			"the red tape is still on")
	_check((_main.get_node("Graves") as Graves).newest() != Vector3.ZERO, "the buried file has its stone")
	_check((_main.get_node("Pull") as Pull).target == _won, "the homes still pull at the block")
	var wishes: Wishes = _main.get_node("Wishes")
	_check(wishes.says(_half) == wishes.of(_half).kind.last and not wishes.is_glad(_half), "half a wish is still half true")
	var parts: Array[int] = []
	breaches.part_filled.connect(func(_building: Node3D, part: int) -> void: parts.append(part))
	var grants: Grants = _main.get_node("Grants")
	_check((_main.get_node("Surprise") as Surprise).used.size() == 1, "the office that was inspected")
	_check((_main.get_node("Cabs") as Cabs).to_save() == {"paid": true, "said": true}, "the taxi City Hall paid for")
	var favour: Favour = _main.get_node("Favour")
	_check(favour.state == Favour.State.GONE and favour.office != null and favour.was_in(districts.block_of(districts.index_of(favour.office))),
			"the man from the cellar has been and gone")
	_check(grants.left > 60.0 and not grants.can_apply(), "the grant is still on its way")
	_check(appeals.race_share() < 1.0, "the race with the clerk goes on")
	_give()
	await _frames(60 * 60)
	_check(breaches.bar_of(districts.buildings[_opened]) > 0.3, "and the Fixer finishes what he was at")
	_check(not parts.has(1), "who heard a word doesn't hear it twice")
	_check(population.missionary_count == 4, "the course ends (%d Reps)" % population.missionary_count)
	for piece in rooms.layout_of(districts.headquarters).pieces:
		if piece.kind.reps > 0:
			rooms.remove(districts.headquarters, piece.cells()[0])
			break
	_check(population.missionary_count == 2, "a Rep Center taken out still takes its own Reps")
	_check((_main.get_node("EventLog") as EventLog).seconds > before.events.seconds + 50.0, "the minutes go on")


## Filed when the last office had given up, and the certificate had not been read.
func _win() -> void:
	var districts: Districts = _main.get_node("Districts")
	for key in districts.keys:
		for i in districts.block_members(districts.block_of(key)):
			if not districts.is_won():
				districts.join(i)
	var left := districts.left_office()
	_check(left >= 0 and (_main.get_node("Saving") as Saving).write(PATH), "a won district is written")
	_main.free()
	await _open()
	(_main.get_node("Saving") as Saving).restore(Saving.read(PATH))
	await _frames(3)
	_check((_main.get_node("Districts") as Districts).left_office() == left, "the same office is still empty")
	var farewell: Farewell = _main.get_node("Farewell")
	_check(farewell.is_on(), "and the certificate is on the desk")
	farewell.keep_playing()
	_check(farewell.to_save(), "until it is read")


func _give() -> void:
	(_main.get_node("Treasury") as Treasury).money = PLENTY
	(_main.get_node("Faith") as Faith).belief_pool = PLENTY


func _rates() -> Array[float]:
	var economy: Economy = _main.get_node("Economy")
	return [economy.money_rate, economy.paperwork_rate, economy.points]


func _roofs() -> Array[float]:
	var out: Array[float] = []
	for b in (_main.get_node("Districts") as Districts).buildings:
		out.append(b.global_position.y + BuildingBox.size_of(b).y / 2.0)
	return out


## Equal, with a hair's room for numbers; the order of a dictionary's keys is no matter.
func _same(a: Variant, b: Variant) -> bool:
	if a is float and b is float:
		return a == b or absf(a - b) < 0.001
	if a is Vector2 and b is Vector2:
		return (a as Vector2).distance_to(b) < 0.01
	if a is Dictionary and b is Dictionary:
		return a.size() == b.size() and a.keys().all(
				func(k: Variant) -> bool: return b.has(k) and _same(a[k], b[k]))
	if a is Array and b is Array:
		return a.size() == b.size() and range(a.size()).all(
				func(i: int) -> bool: return _same(a[i], b[i]))
	return a == b


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
