extends Node
## Checks the Shrine and the yawn in the real main scene (the Designer's workers-brief.md, step W2 and
## part D): when the house comes and what goes in it, its candles, whom a yawn puts to sleep and what
## becomes of them, the clerk of an appeal, and that a saved city keeps all of it.
##
## Run headless:
##   godot --headless --fixed-fps 60 --path . res://tests/shrine_test.tscn
## Prints one line per check and exits with code 1 if any failed.

const MAIN := preload("res://scenes/main.tscn")
const PATH := "user://shrine_test.save"
const PLENTY := 100000.0

var _main: Node3D
var _districts: Districts
var _rooms: Rooms
var _shrine: Shrine
var _yawns: Yawns
var _inspectors: Inspectors
var _failures := 0


func _ready() -> void:
	StageProfile.choose(StageProfile.of(StageProfile.FIRST).next)
	await _open()
	await _test_coming()
	await _test_candles()
	await _test_yawn()
	await _test_saved()
	await _test_clerk()
	StageProfile.choose(StageProfile.FIRST)
	await _open()
	_check(_districts.gift < 0 and not _shrine.is_here(), "the first district has no Shrine")
	print("SHRINE TEST: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _open() -> void:
	if _main:
		_main.free()
	_main = MAIN.instantiate()
	add_child(_main)
	await _frames(20)
	_districts = _main.get_node("Districts")
	_rooms = _main.get_node("Rooms")
	_shrine = _main.get_node("Shrine")
	_yawns = _main.get_node("Yawns")
	_inspectors = _main.get_node("Inspectors")
	_inspectors.next_in = PLENTY
	(_main.get_node("Economy") as Economy).in_city = true
	(_main.get_node("Treasury") as Treasury).money = PLENTY
	(_main.get_node("Faith") as Faith).belief_pool = PLENTY


## W2.1, D1, D2.
func _test_coming() -> void:
	await _frames(300)
	var gift := _districts.gift
	_check(gift >= 0 and not _shrine.is_here() and not _districts.planned_buildings().has(_districts.buildings[gift]),
			"until a block is won there is only a yard")
	var block := _districts.block_of(_districts.keys[0])
	for i in _districts.block_members(block):
		_districts.join(i)
	await _frames(60 * 30)
	_check(_shrine.is_here() and _shrine.house() == _districts.buildings[gift], "after the first somebody left you a house")
	_check(not _districts.is_yours(gift) and _districts.plans(gift), "it is nobody's, and you plan it")
	var layout := _rooms.layout_of(gift)
	_check(layout.columns == 5 and layout.rows == 4 and layout.pieces.size() == 1 and layout.pieces[0].kind.id == &"shrine",
			"five wide and four high, with the Shrine in it")
	_check(not _rooms.remove(gift, layout.pieces[0].cells()[0]), "which can't be taken out")
	_check(layout.is_free(layout.pieces[0].origin + _shrine.S.gap), "it leaves room for a mail room")
	_check(not _rooms.offers(gift, _kind(&"corner")) and not _rooms.offers(gift, _kind(&"office"))
			and _rooms.offers(gift, _kind(&"small_apartment")), "homes go in, no shop and no office")
	_check(not (_main.get_node("Decrees") as Decrees).issue(&"floors", _shrine.house()), "nor a floor on top")
	var seals: Seals = _main.get_node("Seals")
	_check(seals.of(gift) == null, "City Hall never sealed it")


## D3, W2.2.
func _test_candles() -> void:
	await _frames(60)
	_check(not _shrine.is_lit and _shrine.a_minute == 0.0, "nobody lights a candle in an empty house")
	_check(_rooms.place_anywhere(_districts.gift, _kind(&"mail")) and _rooms.place_anywhere(_districts.gift, _kind(&"small_apartment")),
			"a mail room and a home")
	await _frames(60 * 10)
	_check(not _shrine.is_lit, "nor while they are moving in")
	await _frames(60 * 90)
	var home := _rooms.layout_of(_districts.gift).pieces.filter(func(p: BuildingLayout.Piece) -> bool: return p.kind.residents > 0)
	_check(_shrine.is_lit and _shrine.a_minute == home[0].living, "a full home lights a candle a minute each (%d)" % _shrine.a_minute)
	_shrine.candles = 0.0
	await _frames(60 * 60)
	_check(absf(_shrine.candles - _shrine.a_minute) < 0.2, "a minute later there are as many")
	_shrine.candles = 59.9
	await _frames(60 * 10)
	_check(_shrine.candles == 60.0 and _shrine.yawns() == 3, "it holds sixty, three yawns")


## D5, W2.3, W2.4, W2.5.
func _test_yawn() -> void:
	_shrine.candles = 19.0
	_check(not _yawns.take(), "one candle short there is no yawn")
	_shrine.candles = 30.0
	_check(_yawns.take() and not _yawns.take(), "with thirty the hand can take one")
	_yawns.put_back()
	_check(_yawns.state == Yawns.State.NONE and _shrine.candles == 30.0, "and put it back, for nothing")
	var near := await _walker(0.0)
	var far := await _walker(_shrine.S.reach + 6.0)
	_cast(near.global_position)
	_check(is_equal_approx(_shrine.candles, 10.0) and get_tree().paused, "let go it costs twenty, and the clocks stand still")
	await _seconds(_shrine.S.night_at + 0.2)
	_check(not get_tree().paused and _yawns.state == Yawns.State.NIGHT, "until it is night")
	_check(near.is_asleep and not far.is_asleep, "whoever is in it sleeps, whoever isn't walks on")
	var stood := near.global_position
	var left := near.patience_left()
	await _seconds(20.0)
	_check(near.is_asleep and near.global_position.distance_to(stood) < 0.5 and near.patience_left() == left,
			"he stays where he is, and his clock stands still")
	_check(not _yawns.take(), "one night at a time")
	await _seconds(45.0)
	_check(_yawns.state == Yawns.State.NONE and not _inspectors.out.has(near), "a minute later his shift is over")
	_check(_yawns.asks_left > 0.0 or _yawns.count == 1, "it was the first one")


## Half a night in a file.
func _test_saved() -> void:
	_shrine.candles = 45.0
	var one := await _walker(0.0)
	_cast(one.global_position)
	await _seconds(20.0)
	var saving: Saving = _main.get_node("Saving")
	_check(one.is_asleep and saving.write(PATH), "the city is filed at night")
	var left := _yawns.seconds_left()
	var candles := _shrine.to_save()
	var slept := _yawns.sleepers.size()
	await _open()
	(_main.get_node("Saving") as Saving).restore(Saving.read(PATH))
	DirAccess.remove_absolute(PATH)
	_check(_shrine.is_here() and _shrine.to_save() == candles, "the Shrine comes back with its candles")
	_check(_yawns.state == Yawns.State.NIGHT and is_equal_approx(_yawns.seconds_left(), left), "and the night")
	var sleeping := _inspectors.out.filter(func(who: Inspector) -> bool: return who.is_asleep)
	_check(sleeping.size() == slept, "and who sleeps")
	await _seconds(left + 1.0)
	_check(_yawns.state == Yawns.State.NONE and not _inspectors.out.has(sleeping[0]), "who goes home all the same")


## The clerk of an appeal stops, and goes on.
func _test_clerk() -> void:
	var appeals: Appeals = _main.get_node("Appeals")
	for n in [1, 2]:
		for i in _districts.block_members(_districts.block_of(_districts.keys[n])):
			_districts.join(i)
	await _seconds(60.0)
	_check(appeals.clerk != null, "City Hall appeals")
	if appeals.clerk == null:
		return
	_shrine.candles = 20.0
	await _seconds(3.0)
	_cast(appeals.clerk.global_position)
	await _seconds(_shrine.S.night_at + 0.5)
	var saved := appeals.to_save()
	_check(appeals.clerk.is_asleep, "a yawn catches its clerk too")
	await _seconds(30.0)
	_check(appeals.to_save() == saved, "his time stands still")
	await _seconds(35.0)
	_check(appeals.clerk != null and not appeals.clerk.is_asleep and appeals.to_save() != saved, "and he goes on")


## An inspector on his way, so many metres from the headquarters.
func _walker(away: float) -> Inspector:
	var who := _inspectors.send_to(_districts.start_building())
	await _frames(2)
	who.global_position = _districts.start_building().global_position * Vector3(1, 0, 1) + Vector3(away, 0, 14)
	return who


func _cast(at: Vector3) -> void:
	_yawns.take()
	_yawns.at = Vector3(at.x, 0.0, at.z)
	_yawns.cast()


func _kind(id: StringName) -> RoomKind:
	return _rooms.settings.kind(id)


func _seconds(n: float) -> void:
	await _frames(ceili(n * 60.0))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
