extends Node
## Checks what hangs under the windows in the real main scene (the Designer's window-decorations.md): where a thing
## can hang, what it costs and gives back, how many count and for what, a sweep of the hand, the money that runs out,
## a floor more, builders who bring it along, a house that is lost, and that a saved city keeps it.
##
## Run headless:
##   godot --headless --fixed-fps 60 --path . res://tests/sill_test.tscn
## Prints one line per check and exits with code 1 if any failed.

const MAIN := preload("res://scenes/main.tscn")
const PLENTY := 10000.0

var _main: Node3D
var _districts: Districts
var _sills: Sills
var _view: SillView
var _treasury: Treasury
var _home := 0
var _flowers: SillKind
var _air: SillKind
var _cameras: SillKind
var _failures := 0


func _ready() -> void:
	StageProfile.choose(StageProfile.of(StageProfile.FIRST).next)
	await _open()
	_test_places()
	_test_prices()
	_test_shares()
	await _test_tag()
	await _test_sweep()
	await _test_floor()
	await _test_plan()
	_test_saved()
	StageProfile.choose(StageProfile.FIRST)
	await _open()
	_test_first_district()
	print("SILL TEST: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


## There it waits for the fourth block, and what the city hung on your houses goes then.
func _test_first_district() -> void:
	var props: CityProps = _main.get_node("CityProps")
	for k in 4:
		_check(not _sills.is_open(_home) and not props.is_stripped(_districts.buildings[_home]), "not after %d blocks of the first district" % k)
		for i in _districts.block_members(_districts.block_of(_districts.keys[k])):
			_districts.join(i)
	_check(_sills.is_open(_home) and props.is_stripped(_districts.buildings[_home]), "with the fourth your fronts are bare and yours to dress")
	_check(not props.is_stripped(_districts.buildings[_districts.keys[5]]), "the others keep what they have")


func _open() -> void:
	if _main:
		_main.free()
	_main = MAIN.instantiate()
	add_child(_main)
	await _frames(30)
	_districts = _main.get_node("Districts")
	_sills = _main.get_node("Sills")
	_view = _main.get_node("HUD/Desk/Windows")
	_treasury = _main.get_node("Treasury")
	(_main.get_node("Inspectors") as Inspectors).next_in = PLENTY
	(_main.get_node("Economy") as Economy).in_city = true
	_home = _districts.index_of(_districts.start_building())
	_flowers = _sills.settings.kind(&"flowers")
	_air = _sills.settings.kind(&"air")
	_cameras = _sills.settings.kind(&"cameras")
	_treasury.money = 1000.0


func _test_places() -> void:
	_check(not _sills.is_open(_home), "nothing hangs anywhere before a block is won")
	for i in _districts.block_members(_districts.block_of(_districts.keys[0])):
		_districts.join(i)
	_check(_sills.is_open(_home) and not _sills.is_open(_districts.keys[1]), "then only on houses of yours")
	_check(_sills.has_place(_home, Vector2i(0, 1)) and not _sills.has_place(_home, Vector2i(0, 0)), "none on the ground floor")
	var sealed: int = range(_districts.buildings.size()).filter(func(i: int) -> bool: return _sealed_row(i) > 0)[0]
	var row := _sealed_row(sealed)
	_check(row == 0 or not _sills.has_place(sealed, Vector2i(0, row)), "and none on a boarded floor")


func _test_prices() -> void:
	var at := Vector2i(0, 1)
	_check(_sills.hang(_home, at, _flowers) and _treasury.money == 1000.0 - _flowers.price, "a flower box costs its price")
	_check(not _sills.hang(_home, at, _flowers), "and hangs there once")
	_check(_sills.hang(_home, at, _cameras) and _treasury.money == 1000.0 - _cameras.price, "another thing costs the difference")
	_check(_sills.take_off(_home, at) and _treasury.money == 1000.0, "taken off it gives all of it back")
	_treasury.money = 5.0
	_check(not _sills.hang(_home, at, _flowers) and _treasury.money == 5.0, "without the money nothing hangs")
	_treasury.money = 1000.0


func _test_shares() -> void:
	for n in 12:
		_sills.hang(_home, Vector2i(n, 2), _cameras)
	_check(_sills.count(_home, _cameras) == 12 and is_equal_approx(_sills.share_of(_home, &"cameras"), 0.1), "twelve hang, ten count")
	var inspectors: Inspectors = _main.get_node("Inspectors")
	_check(is_equal_approx(inspectors.demand_cost(_districts.buildings[_home]), inspectors.demand_cost() * 0.9)
			or roundi(inspectors.demand_cost(_districts.buildings[_home])) == roundi(inspectors.demand_cost() * 0.9),
			"an inspector there asks a tenth less")
	for n in 12:
		_sills.take_off(_home, Vector2i(n, 2))


func _test_sweep() -> void:
	_view.open(_districts.start_building())
	await _frames(120)
	_check(_view.is_open() and _view.kind == _flowers, "the view opens with a flower box in the hand")
	_check((_main.get_node("Said") as SaidLine).call("_is_blocked") as bool, "and nobody speaks over its cards")
	_check((_main.get_node("Pencil") as Pencil).is_held, "nor takes the pencil the money meanwhile")
	var row := _sills.front(_home)[3].size() as int
	await _sweep_row(3, row)
	_check(_sills.count(_home, _flowers) == row, "one fast sweep hangs one under each window it passed")
	_check(_view._window_at(_spot(Vector2i(1, 3)).lerp(_spot(Vector2i(2, 3)), 0.49)) == Vector2i(1, 3), "between two places it is the nearer one")
	_view.kind = _air
	await _sweep_row(3, row)
	_check(_sills.count(_home, _air) == row and _sills.count(_home, _flowers) == 0, "another thing takes their places")
	await _sweep_row(3, row)
	_check(_sills.count(_home, _air) == 0 and _treasury.money >= 1000.0, "the same again takes them off, for all the money")
	_treasury.money = 50.0
	_view.kind = _flowers
	await _sweep_row(3, row)
	_check(_sills.count(_home, _flowers) == 3 and _treasury.money >= 5.0, "the money out, the sweep stops")
	_view.put_away()
	await _frames(10)
	_check(not _view.is_open(), "and back")


## The room that fills the last place of a house with a bare front brings the tag that leads there.
func _test_tag() -> void:
	var rooms: Rooms = _main.get_node("Rooms")
	var editor: RoomEditor = _main.get_node("RoomEditor")
	var had: Dictionary[Vector2i, SillKind] = {}
	for window in _sills.windows_of(_home):
		had[window] = _sills.kind_at(_home, window)
		_sills.take_off(_home, window)
	editor.open(_districts.start_building())
	var layout := rooms.layout_of(_home)
	var before := layout.pieces.duplicate()
	var tag: WindowsTag = editor._windows
	_treasury.money = PLENTY * 10.0
	var home := rooms.settings.kind(&"small_apartment")
	_check(rooms.place_anywhere(_home, home) and layout.free_cells() > 0 and not tag.visible, "nothing is said while there is room")
	while rooms.place_anywhere(_home, home):
		pass
	var office := rooms.settings.kind(&"mail")
	var gaps := layout.free_cells()
	for n in gaps:   # whatever is left, but the last
		if n < gaps - 1:
			layout.add(office, rooms.first_place(_home, office))
	if gaps > 0:
		var last := layout.add(office, rooms.first_place(_home, office))
		rooms.placed.emit(_home, last)
	await _frames(3)
	_check(layout.free_cells() == 0 and tag.visible, "with the last place taken the tag is there")
	tag.stand(editor._view.shape, editor._view.position, [], 700.0, Rect2(0.0, 0.0, 9999.0, 9999.0))
	_check(tag.modulate.a == 0.0 and tag.mouse_filter == Control.MOUSE_FILTER_IGNORE, "but not under what somebody calls just then")
	layout.pieces.pop_back()
	editor._stand_side()
	_check(not tag.visible, "with a free place it goes")
	tag.look(_home, before[0] if not before.is_empty() else layout.pieces[0])
	_check(not tag.visible, "and stays away")
	layout.add(office, rooms.first_place(_home, office))
	tag.look(_home, layout.pieces[0])
	tag.pressed.emit()
	_check(not editor.visible and _view.is_open(), "a click goes to the front of the house")
	_view.put_away()
	layout.pieces.assign(before)
	for window in had:
		_sills.hang(_home, window, had[window])
	_treasury.money = 1000.0


func _test_floor() -> void:
	_treasury.money = PLENTY
	(_main.get_node("Faith") as Faith).belief_pool = PLENTY
	var hung := _sills.windows_of(_home).size()
	var top := _sills.front(_home).size() - 1
	_check((_main.get_node("Decrees") as Decrees).issue(&"floors", _districts.start_building()), "a floor more")
	await _frames(150)
	_check(_sills.front(_home).size() == top + 2 and _sills.windows_of(_home).size() == hung, "has windows of its own, and nothing fell off")


func _test_plan() -> void:
	var pencil: Pencil = _main.get_node("Pencil")
	var rooms: Rooms = _main.get_node("Rooms")
	for i in _districts.block_members(_districts.block_of(_districts.headquarters)):
		_districts.take(i)
	var houses := _districts.planned_buildings().map(_districts.index_of).filter(func(i: int) -> bool:
		return not _districts.is_office(i) and _sills.front(i).size() > 3)
	_treasury.money = PLENTY
	var from := -1
	var to := -1
	var windows: Array[Vector2i] = []
	for one: int in houses:   # two with a window in common that no paper covers
		for other: int in houses:
			if one != other and windows.is_empty():
				from = one
				to = other
				for f in range(1, 4):
					if _sills.has_place(one, Vector2i(0, f)) and _sills.has_place(other, Vector2i(0, f)):
						windows.append(Vector2i(0, f))
	for f in range(1, 4):
		_sills.hang(from, Vector2i(0, f), _flowers)
	var plan := HousePlan.new()
	plan.layout = BuildingLayout.new()
	plan.layout.draw_in(rooms.settings.kind(&"small_apartment"), rooms.first_place(to, rooms.settings.kind(&"small_apartment")))
	plan.hung = _sills.fitting(to, from)
	_check(not windows.is_empty() and plan.hung.size() == windows.size(), "a plan brings what finds a window there")
	_treasury.money = rooms.money_of(rooms.settings.kind(&"small_apartment")) + 1.0
	_check(pencil.draw_house(to, plan), "the builders come")
	await _frames(120)
	_check(not pencil.has_builders(to) and _sills.count(to, _flowers) == 0, "rooms first")
	_treasury.money = PLENTY
	await _frames(120)
	_check(_sills.count(to, _flowers) == windows.size(), "then what hangs under the windows")
	_districts.lose(to)
	_check(_sills.count(to, _flowers) == 0, "a house that is lost loses it")


func _test_saved() -> void:
	var saved := _sills.to_save()
	var hung := _sills.windows_of(_home).size()
	_sills.from_save(bytes_to_var(var_to_bytes(saved)))
	_check(hung > 0 and _sills.windows_of(_home).size() == hung and _sills.to_save() == saved, "a saved city keeps it")


# --- Helpers ---

func _sealed_row(i: int) -> int:
	var seal := (_main.get_node("Rooms") as Rooms).seals.of(i)
	return seal.row if seal else -1


## Over row `f` in two steps.
func _sweep_row(f: int, count: int) -> void:
	await _button(true, _spot(Vector2i(0, f)))
	for at: Vector2 in [_spot(Vector2i(roundi(count / 2.0), f)), _spot(Vector2i(count - 1, f))]:
		var move := InputEventMouseMotion.new()
		move.position = at
		_view._gui_input(move)
	await _button(false, _spot(Vector2i(count - 1, f)))
	await _frames(5)


func _button(on: bool, at: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = on
	click.position = at
	_view._gui_input(click)
	await _frames(1)


func _spot(window: Vector2i) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(_districts.buildings[_home].global_transform
			* _sills.place(_home, window) * Vector3(0.0, 0.7, 0.0))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
