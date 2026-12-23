extends Node
## Checks that a saved city comes back as it was (Saving): a city is played by hand in the
## real main scene (rooms, floors, a building taken, a Rep at a door, one in training, the
## Fixer at a key building, inspectors out, a loan), written to a file, and put back over a
## new one; then the two are compared piece by piece, and both go on running.
##
## Run headless:
##   godot --headless --fixed-fps 60 --path . res://tests/save_test.tscn
## Prints one line per check and exits with code 1 if any failed.

const MAIN := preload("res://scenes/main.tscn")
const F: FollowersSettings = preload("res://data/followers.tres")
const PATH := "user://save_test.save"
const PLENTY := 100000.0

var _main: Node3D
var _failures := 0


func _ready() -> void:
	await _open()
	await _play()
	var saving: Saving = _main.get_node("Saving")
	_check(saving.write(PATH), "the city is written to a file")
	var before: Dictionary = bytes_to_var(var_to_bytes(saving.state()))
	var header := Saving.look(PATH)
	_check(header.fits and header.buildings == 3 and header.version != "",
			"its header says what it is (%d buildings)" % header.buildings)
	var roofs := _roofs()

	_main.free()
	await _open()
	saving = _main.get_node("Saving")
	var started := {}
	(_main.get_node("SoundCues") as SoundCues).get_tree().node_added.connect(
			func(n: Node) -> void: started[n.get_class()] = true)
	saving.restore(Saving.read(PATH))
	_check(not started.has("AudioStreamPlayer") and not started.has("AudioStreamPlayer3D"),
			"putting it back makes no sound")
	var after: Dictionary = bytes_to_var(var_to_bytes(saving.state()))
	for piece: String in before:
		_check(_same(before[piece], after[piece]), "%s comes back as it was%s" % [piece,
				"" if _same(before[piece], after[piece]) else "\n  %s\n  %s" % [before[piece], after[piece]]])
	_check(_same(roofs, _roofs()), "the raised buildings stand as high as they did")
	await _go_on(before)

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
	var treasury: Treasury = _main.get_node("Treasury")
	var faith: Faith = _main.get_node("Faith")
	var campaigns: Campaigns = _main.get_node("Campaigns")
	var breaches: Breaches = _main.get_node("Breaches")
	var inspectors: Inspectors = _main.get_node("Inspectors")
	var office := districts.headquarters
	_give(PLENTY)
	(_main.get_node("Followers") as Followers)._grow(1.0)
	for id: StringName in [&"shop", &"desks", &"family", &"training", &"training"]:
		rooms.place_anywhere(office, rooms.settings.kind(id))
	(_main.get_node("Decrees") as Decrees).issue(&"floors", districts.start_building())
	(_main.get_node("Followers") as Followers)._grow(10.0)
	var reach := _claimable(districts)
	for i in reach.slice(0, 2):
		districts.add_meter(i, 1.0)
		var rep := population.recruit(districts.buildings[i].global_position)
		population.convert_to(rep, Resident.Rank.MISSIONARY)
		campaigns._take(districts.buildings[i], rep)
	rooms.place_anywhere(reach[0], rooms.settings.kind(&"family"))
	rooms.place_anywhere(reach[0], rooms.settings.kind(&"shop"))
	(_main.get_node("Followers") as Followers).change_sellers(office, -1)
	_give(PLENTY)
	population.start_training(Resident.Rank.MISSIONARY, districts.start_building())
	campaigns._start(districts.buildings[_claimable(districts)[0]]).auto = true
	var fixer := population.recruit(districts.start_building().global_position)
	population.convert_to(fixer, Resident.Rank.AGENT)
	population.bring_out(fixer)
	var key := districts.buildings[districts.keys[1]]
	breaches.send(key)
	fixer.body.global_position = breaches._door_of(key)
	for i in 60:
		if not breaches.is_at(key):
			await _frames(30)
	_give(PLENTY)
	_check(breaches.act(key, breaches.actions_at(key)[0]), "the Fixer is at work at a key building")
	inspectors.send_to(districts.buildings[reach[0]])
	treasury.borrow()
	treasury.money = 432.0
	faith.belief_pool = 87.0
	await _frames(120)
	_check(campaigns.marked().size() == 1 and inspectors.out.size() >= 1,
			"a Rep is on his way to a door and an inspector is out")


## The city that came back goes on: the Rep reaches his door, the Fixer finishes.
func _go_on(before: Dictionary) -> void:
	var breaches: Breaches = _main.get_node("Breaches")
	var campaigns: Campaigns = _main.get_node("Campaigns")
	_check(breaches.doing != null and campaigns.marked().size() == 1, "the work at hand is at hand again")
	_give(PLENTY)
	await _frames(60 * 90)
	var target := (_main.get_node("Districts") as Districts).buildings[before.breaches.target]
	_check(breaches.bar_of(target) > 0.0, "and the Fixer finishes what he was at")
	var mission: MissionCard = _main.get_node("HUD/Desk/Mission")
	_check(mission._item >= before.mission.item, "the minutes go on from their item")


func _give(amount: float) -> void:
	(_main.get_node("Treasury") as Treasury).money = amount
	(_main.get_node("Faith") as Faith).belief_pool = amount


func _claimable(districts: Districts) -> Array[int]:
	var out: Array[int] = []
	for i in districts.buildings.size():
		if not districts.is_yours(i) and not districts.is_key(i) and districts.can_claim(i):
			out.append(i)
	return out


func _roofs() -> Array[float]:
	var out: Array[float] = []
	for b in (_main.get_node("Districts") as Districts).buildings:
		out.append(b.global_position.y + BuildingBox.size_of(b).y / 2.0)
	return out


## Equal, with a hair's room for numbers; the order of a dictionary's keys is no matter.
func _same(a: Variant, b: Variant) -> bool:
	if a is float and b is float:
		return absf(a - b) < 0.001
	if a is Vector2 and b is Vector2:
		return (a as Vector2).distance_to(b) < 0.01
	if a is Dictionary and b is Dictionary:
		return a.size() == b.size() and a.keys().all(
				func(k: Variant) -> bool: return b.has(k) and _same(a[k], b[k]))
	if a is Array and b is Array or a is PackedFloat32Array and b is PackedFloat32Array:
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
