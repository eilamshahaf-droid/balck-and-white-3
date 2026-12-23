extends Node
## Random hands on a half-played city, looking for what nobody thought to try: clicks on
## buttons and buildings, drags, holds, gestures and keys, with the city saved and put back
## over a new one now and then. It has no checks but one, that a saved city is the same when
## it comes back; run it with --debug and read the output for errors.
##
## Run headless:
##   godot --headless --debug --fixed-fps 60 --resolution 1280x720 --path . \
##       res://tests/monkey_test.tscn -- --seed=1 --steps=3000
## Add --taken=80 for a city near its end (12 buildings without it).

const SCREEN := Vector2(1280.0, 720.0)
const PLENTY := 5000.0
const TOP_UP_EVERY := 40
const SWAP_EVERY := 600
const KEYS: Array[Key] = [KEY_ESCAPE, KEY_ESCAPE, KEY_SPACE, KEY_SPACE, KEY_H, KEY_V, KEY_B,
		KEY_F1, KEY_R, KEY_ENTER, KEY_TAB, KEY_DELETE, KEY_Q, KEY_E]

var _rng := RandomNumberGenerator.new()
var _at := SCREEN / 2.0
var _city: Node
var _differences := 0
var _taken := 12


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var steps := 3000
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			_rng.seed = int(arg.trim_prefix("--seed="))
			seed(_rng.seed)
		elif arg.begins_with("--steps="):
			steps = int(arg.trim_prefix("--steps="))
		elif arg.begins_with("--taken="):
			_taken = int(arg.trim_prefix("--taken="))
	StageScreens.set_seen(true)
	# Quitting to the title changes the scene: this node has to outlive that.
	await get_tree().process_frame
	get_tree().current_scene = null
	await _open()
	_advance()
	for n in steps:
		_city = get_tree().current_scene
		if n % TOP_UP_EVERY == 0 and _in_city():
			(_city.get_node("Treasury") as Treasury).money = PLENTY
			(_city.get_node("Faith") as Faith).belief_pool = PLENTY
		if n % SWAP_EVERY == SWAP_EVERY - 1 and _in_city():
			await _swap()
		await _step()
	print("MONKEY TEST: %d steps, %s" % [steps, "PASS" if _differences == 0
			else "%d saves came back different" % _differences])
	get_tree().quit(1 if _differences > 0 else 0)


func _in_city() -> bool:
	return _city != null and _city.has_node("Treasury")


func _open() -> void:
	_city = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_city)
	get_tree().current_scene = _city
	await _frames(20)


## Some way into the game: buildings taken, free Reps, the Fixer, inspectors about.
func _advance() -> void:
	var districts: Districts = _city.get_node("Districts")
	var population: Population = _city.get_node("Population")
	var followers: Followers = _city.get_node("Followers")
	var rooms: Rooms = _city.get_node("Rooms")
	(_city.get_node("Treasury") as Treasury).money = PLENTY * 20.0
	(_city.get_node("Faith") as Faith).belief_pool = PLENTY * 20.0
	followers._grow(5.0)
	for id: StringName in [&"shop", &"desks", &"family", &"training", &"training"]:
		rooms.place_anywhere(districts.headquarters, rooms.settings.kind(id))
	for k in _taken:
		for i in districts.buildings.size():
			if not districts.is_yours(i) and not districts.is_key(i) and districts.can_claim(i):
				districts.add_meter(i, 1.0)
				(_city.get_node("Campaigns") as Campaigns)._take(districts.buildings[i],
						_enlist(population, Resident.Rank.MISSIONARY))
				rooms.place_anywhere(i, rooms.settings.kind(&"family"))
				break
		followers._grow(5.0)
	for k in 3:
		population.bring_out(_enlist(population, Resident.Rank.MISSIONARY))
	population.bring_out(_enlist(population, Resident.Rank.AGENT))
	(_city.get_node("Faith") as Faith).exposure = 0.5


func _enlist(population: Population, rank: Resident.Rank) -> Resident:
	var who := population.recruit(Vector3.ZERO)
	population.convert_to(who, rank)
	return who


## Quit and Continue, without the title: the city written down, a new one, and back.
func _swap() -> void:
	var before: Dictionary = bytes_to_var(var_to_bytes((_city.get_node("Saving") as Saving).state()))
	get_tree().paused = false
	_city.free()
	await _open()
	var saving: Saving = _city.get_node("Saving")
	saving.restore(before)
	var after: Dictionary = bytes_to_var(var_to_bytes(saving.state()))
	for piece: String in before:
		if var_to_str(before[piece]) != var_to_str(after[piece]):
			_differences += 1
			print("%s came back different\n  %s\n  %s" % [piece, before[piece], after[piece]])


func _step() -> void:
	var r := _rng.randf()
	if r < 0.12:
		await _press_a_button()
	elif r < 0.35:
		await _move(_somewhere())
	elif r < 0.62:
		await _click(_rng.randi_range(1, 4))
	elif r < 0.72:   # hold still for the tags, then slide to one
		await _click(50, Vector2(_rng.randf_range(-10.0, 260.0), _rng.randf_range(-160.0, 160.0)))
	elif r < 0.8:
		_button(MOUSE_BUTTON_LEFT, true)
		for i in 3:
			await _move(_at + _any_way(250.0))
		_button(MOUSE_BUTTON_LEFT, false)
	elif r < 0.86:
		_button(MOUSE_BUTTON_RIGHT, true)
		await _move(_at + _any_way(60.0))
		_button(MOUSE_BUTTON_RIGHT, false)
	elif r < 0.9:
		_button(MOUSE_BUTTON_MIDDLE, true)
		await _move(_at + _any_way(200.0))
		_button(MOUSE_BUTTON_MIDDLE, false)
	elif r < 0.95:
		var wheel := MOUSE_BUTTON_WHEEL_UP if _rng.randf() < 0.6 else MOUSE_BUTTON_WHEEL_DOWN
		for i in 4:
			_button(wheel, true)
			_button(wheel, false)
	else:
		await _press_a_key(KEYS[_rng.randi() % KEYS.size()])
	await _frames(200 if _rng.randf() < 0.03 else 1)


func _press_a_button() -> void:
	var buttons := get_tree().root.find_children("*", "BaseButton", true, false).filter(
			func(b: BaseButton) -> bool: return b.is_visible_in_tree())
	if buttons.is_empty():
		return
	await _move((buttons[_rng.randi() % buttons.size()] as Control).get_global_rect().get_center())
	await _click(2)


## A place on the screen: any, or on a building (more often one of yours, or a key building).
func _somewhere() -> Vector2:
	var any := Vector2(_rng.randf(), _rng.randf()) * SCREEN
	var camera := get_viewport().get_camera_3d()
	if not _in_city() or camera == null or _rng.randf() < 0.4:
		return any
	var districts: Districts = _city.get_node("Districts")
	var pool: Array[Node3D] = []
	var r := _rng.randf()
	for i in districts.buildings.size():
		if r < 0.2 or (districts.is_key(i) if r < 0.4 else districts.is_yours(i)):
			pool.append(districts.buildings[i])
	var spot := pool[_rng.randi() % pool.size()].global_position
	if _rng.randf() < 0.3:
		(_city.get_node("CameraRig") as GodCamera).fly_to(spot, false, _rng.randf_range(20.0, 150.0))
	return any if camera.is_position_behind(spot) else camera.unproject_position(spot)


func _any_way(most: float) -> Vector2:
	return Vector2(_rng.randf_range(-most, most), _rng.randf_range(-most, most))


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _click(frames: int, slide := Vector2.ZERO) -> void:
	_button(MOUSE_BUTTON_LEFT, true)
	await _frames(frames)
	if slide != Vector2.ZERO:
		await _move(_at + slide)
	_button(MOUSE_BUTTON_LEFT, false)


func _button(button: MouseButton, on: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = on
	event.position = _at
	event.global_position = _at
	Input.parse_input_event(event)


func _move(to: Vector2) -> void:
	var from := _at
	to = to.clamp(Vector2.ONE, SCREEN - Vector2.ONE)
	for i in 4:
		var event := InputEventMouseMotion.new()
		event.position = from.lerp(to, (i + 1) / 4.0)
		event.global_position = event.position
		event.relative = event.position - _at
		_at = event.position
		Input.parse_input_event(event)
		await get_tree().process_frame


func _press_a_key(key: Key) -> void:
	for on: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = on
		Input.parse_input_event(event)
		await get_tree().process_frame
