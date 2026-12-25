extends Node
## Drives the god's hand in the real main scene with simulated mouse input and
## checks that the basics still work: hover, pick up, throw, tap, knock, wind,
## the wheel, and letting go when the window loses focus.
##
## Run headless (the mouse can only be simulated without a real window):
##   godot --headless --path . res://tests/hand_test.tscn
## Prints one line per check and exits with code 1 if any failed.

const MAIN := preload("res://scenes/main.tscn")
const ALONE := 4.0   # metres
## Frames before the first check: the city's first frames are slow (styling, props), and
## a throw is read from real mouse speed, so a slow frame turns it into a put-down.
const SETTLE := 150
const S: HandSettings = preload("res://data/hand_settings.tres")

var _main: Node3D
var _hand: Node3D
var _tools: Node
var _camera: Camera3D
var _failures := 0


func _ready() -> void:
	# A headless window has no real size; give it the game's.
	get_window().size = Vector2i(1600, 900)
	_main = MAIN.instantiate()
	add_child(_main)
	_hand = _main.get_node("GodHand")
	_tools = _main.get_node("HandTools")
	_camera = get_viewport().get_camera_3d()
	await _frames(SETTLE)
	await _test_pick_and_throw()
	await _test_carry_to_the_edge()
	await _test_focus_loss_while_holding()
	await _test_held_vanishes()
	await _test_tap_taxi()
	await _test_knock()
	await _test_wind()
	await _test_wind_target_freed()
	await _test_trees_stay_rooted()
	await _test_drag_from_high_up()
	await _test_pigeons()
	await _test_wheel_focus_loss()
	await _test_bag_squash()
	await _test_red_tape()
	await _test_near_miss()
	print("HAND TEST: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _test_pick_and_throw() -> void:
	var person := await _hover_one_of(_people_alone())
	_check(person != null, "hover a person")
	if person == null:
		return
	await _press()
	await _drag(Vector2(0, -30), 6)
	_check(_hand.held == person, "drag picks the person up")
	await _drag(Vector2(220, -60), 4)
	await _release()
	_check(_hand.held == null, "release lets go")
	_check(person.velocity.length() > 1.0, "a fast release throws")
	await _frames(240)


## Whoever carries somebody to the edge of the screen moves the city on.
func _test_carry_to_the_edge() -> void:
	var rig: GodCamera = _main.get_node("CameraRig")
	var person := await _lift_one()
	_check(person != null, "somebody to carry")
	if person == null:
		return
	var from := rig.target_pivot
	_move(get_viewport().get_visible_rect().size / 2.0)
	await get_tree().create_timer(0.6).timeout
	_check(rig.target_pivot == from, "in the middle of the screen the city stays")
	_move(Vector2(get_viewport().get_visible_rect().size.x - 5.0, 450.0))
	await get_tree().create_timer(1.0).timeout
	_check(_hand.held == person and rig.target_pivot.distance_to(from) > 5.0, "held at its edge it moves on")
	_move(get_viewport().get_visible_rect().size / 2.0)
	await _physics(3)
	await _release()
	from = rig.target_pivot
	_move(Vector2(get_viewport().get_visible_rect().size.x - 5.0, 450.0))
	await get_tree().create_timer(0.6).timeout
	_check(rig.target_pivot == from, "with nobody in the hand it doesn't")
	rig.go_home()
	await get_tree().create_timer(2.5).timeout


## A man is small: the hand takes him from a little way off, and thrown he turns over and stays near.
func _test_near_miss() -> void:
	var man := (_main.get_node("Inspectors") as Inspectors).send_to((_main.get_node("Districts") as Districts).start_building())
	(_main.get_node("CameraRig") as GodCamera).fly_to(man.global_position, true, 60.0)
	await _frames(90)
	var beside := Vector2(S.near_miss_px * 0.6, 0.0)
	_move(_camera.unproject_position(man.aim_point()) + beside)
	await _frames(2)
	_check(_hand.reach.near_man() == man, "an inspector is caught from beside him")
	_check(_hand.reach.near_man(false, beside.x * 0.5) == null, "but not from anywhere")
	var paper := func(_at: Vector2) -> Node3D: return (_main.get_node("Districts") as Districts).start_building()
	_hand.papers.append(paper)
	_check(_hand.reach.near_man(true) == man, "nor does a paper over him save him")
	var population: Population = _main.get_node("Population")
	var who := population.recruit((_main.get_node("Districts") as Districts).start_building())
	population.convert_to(who, Resident.Rank.MISSIONARY)
	population.bring_out(who)   # whether he has a body by himself is chance
	await _frames(2)
	var rep := who.body
	var was := rep.global_position
	rep.global_position = man.global_position + Vector3(0.0, 0.0, 0.2)
	man.global_position += Vector3(500.0, 0.0, 0.0)
	_check(_hand.reach.near_man() == rep and _hand.reach.near_man(true) == null, "but one of the player's own behind it stays where he is")
	man.global_position -= Vector3(500.0, 0.0, 0.0)
	rep.global_position = was
	population.dismiss(who)
	_hand.papers.erase(paper)
	_hand._grab(man)
	await _physics(30)
	_check(man.global_position.distance_to(_hand.global_position) < 4.0, "and hangs close under the fingers")
	await _drag(Vector2(220, 0), 6)
	var from := man.global_position
	_hand._release()
	_check(man.angular_velocity.length() > 1.0, "thrown he turns over")
	await _physics(60 * 5)
	var away := Vector2(man.global_position.x - from.x, man.global_position.z - from.z).length()
	# How fast the hand was depends on the length of the frames, so on a busy machine this wanders by a few metres.
	_check(away > 8.0 and away < 100.0, "and lands about a street away (%.0f m)" % away)


func _test_focus_loss_while_holding() -> void:
	_check(await _lift_one() != null, "holding before focus loss")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(2)
	_check(_hand.held == null, "focus loss puts the held person down")
	await _release()  # the real button-up arrives later; it must do nothing
	_check(_hand.held == null, "late button-up is harmless")
	await _frames(120)


## Whatever hangs from the hand can be taken out of the city by somebody else: the hand is free, and works on.
func _test_held_vanishes() -> void:
	var person := await _lift_one()
	_check(person != null, "holding whoever will vanish")
	if person == null:
		return
	person.queue_free()
	await _frames(3)
	_check(_hand.held == null and _hand._press == GodHand.Press.NONE, "the hand is empty when he is gone")
	await _release()
	_check(await _lift_one() != null, "and picks up the next one")
	await _release()
	await _frames(120)


func _test_tap_taxi() -> void:
	var taxi := await _hover_one_of(_parked_taxis())
	_check(taxi != null, "hover a taxi")
	if taxi == null:
		return
	await _press()
	await _release()
	_check(taxi.is_processing(), "a tap sets off the taxi alarm")


func _test_knock() -> void:
	var doors := get_tree().get_nodes_in_group("doors")
	for door: Node3D in doors:
		var at := door.global_position + Vector3.UP * 1.2
		if not _on_screen(at):
			continue
		_move(_camera.unproject_position(at))
		await _physics(3)
		if _hand.hovered != null:
			continue
		await _press()
		await _release()
		_main.get_node("RoomEditor").close()
		_tools.call("_close")
		for d: Node3D in doors:
			if d.is_physics_processing():
				_check(true, "a tap on a wall opens a door")
				return
	_check(false, "a tap on a wall opens a door")


func _test_wind() -> void:
	var tree := await _point_at_a_tree()
	_check(tree != null, "a tree on screen")
	if tree == null:
		return
	# The wind comes from a moving hand: wave it around the crown.
	# Next to a wall the hand climbs it and leaves the tree behind, so any bend counts.
	var centre := get_viewport().get_mouse_position()
	var bent := false
	for i in 12:
		_move(centre + Vector2(30.0, 0.0).rotated(i * 1.2))
		await _physics(1)
		bent = bent or tree.get("_push") != Vector2.ZERO
	_check(bent, "the hand's wind bends a nearby tree")
	_move(Vector2(5, 5))
	await _physics(10)
	_check(tree.get("_push") == Vector2.ZERO, "the tree stops bending once the hand is gone")


## A tree in the wind can be freed (demolished with its block) between two ticks.
func _test_wind_target_freed() -> void:
	var tree := await _point_at_a_tree()
	if tree == null:
		_check(false, "hover a tree to free")
		return
	var centre := get_viewport().get_mouse_position()
	for i in 6:
		_move(centre + Vector2(30.0, 0.0).rotated(i * 1.2))
		await _physics(1)
	tree.free()
	_move(Vector2(5, 5))
	await _physics(5)
	var windy: Dictionary = _hand._wind._reached
	_check(windy.keys().all(func(n: Variant) -> bool: return is_instance_valid(n)),
			"the wind survives a tree freed while it blows on it")


func _test_pigeons() -> void:
	var birds := get_tree().get_nodes_in_group("wind_reactive").filter(
			func(n: Node) -> bool: return n.has_method("_flap") and n.state == 0)
	if birds.is_empty():
		_check(false, "a resting pigeon")
		return
	var bird: Node3D = birds[0]
	# Pigeons sit on the street, often hidden by towers: go down to them first.
	_main.get_node("CameraRig").fly_to(bird.global_position, true)
	await get_tree().create_timer(2.0).timeout
	_move(_camera.unproject_position(bird.global_position))
	await _physics(10)
	_check(bird.state != 0, "pigeons fly off when the hand comes close")


func _test_wheel_focus_loss() -> void:
	# The headquarters has tags; the hand must land on its roof with nobody in between.
	var home := (_main.get_node("Districts") as Districts).start_building()
	(_main.get_node("CameraRig") as GodCamera).start_at(home)
	await _physics(5)
	_move(_camera.unproject_position(home.global_position + Vector3.UP * BuildingBox.size_of(home).y / 2.0))
	await _physics(3)
	await _press()
	await get_tree().create_timer(S.wheel_hold_time + 0.3).timeout
	_check(_hand.get("_point_anchor") != Vector3.INF, "holding still opens a wheel")
	var tags: ActionTags = (_tools as HandTools).get("_wheel")
	var spots: Array[Vector2] = tags.get("_spots")
	var apart := spots.size() == tags.items.size() and spots.size() > 1
	for i in spots.size():
		for j in range(i + 1, spots.size()):
			apart = apart and spots[i].distance_to(spots[j]) > 10.0
	tags.point_at(spots[1] if spots.size() > 1 else Vector2.ZERO)
	_check(apart and tags.highlighted == 1, "its tags hang apart, and pointing at one lights it")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(2)
	_check(_hand.get("_point_anchor") == Vector3.INF, "focus loss closes the wheel")
	await _release()
	await _press()
	await get_tree().create_timer((S.tap_max_time + S.wheel_hold_time) / 2.0).timeout
	await _release()
	_check(_main.get_node("RoomEditor").visible, "a slow press let go before the tags open is a click")
	_main.get_node("RoomEditor").close()
	await _test_tags_stay(home)
	await _test_opening(home)
	await _test_closed_office()
	await _test_asked_in()
	await _test_used_tag(home)


## The tag that was chosen stays a moment, and a second click doesn't go through it.
func _test_used_tag(home: Node3D) -> void:
	(_main.get_node("Treasury") as Treasury).add_money(500.0)
	var tags: ActionTags = (_tools as HandTools).get("_wheel")
	_tools.call("_open", {"collider": home}, get_viewport().get_mouse_position())
	_tools.call("_stay")
	var spot: Vector2 = tags.get("_spots")[1]
	_move(spot)
	await _physics(3)
	await _press()
	await _release()
	_check(tags.is_kept() and home.get_meta(&"decree_floors", 0) == 1, "a floor is bought, and its tag stays a moment")
	await _press()
	await _release()
	_check(_hand.get("_point_anchor") == Vector3.INF and home.get_meta(&"decree_floors", 0) == 1,
			"a second click on it does nothing")
	await get_tree().create_timer(1.1).timeout
	_check(not tags.visible, "then it goes")


## Let go, the tags stay: a click on one picks it, a click beside them puts them away.
func _test_tags_stay(home: Node3D) -> void:
	var editor: RoomEditor = _main.get_node("RoomEditor")
	var tags: ActionTags = (_tools as HandTools).get("_wheel")
	var roof := get_viewport().get_mouse_position()
	for on_tag: bool in [false, true]:
		_move(roof)
		await _physics(3)
		await _press()
		await get_tree().create_timer(S.wheel_hold_time + 0.3).timeout
		await _release()
		_check(_hand.get("_point_anchor") != Vector3.INF, "let go, the tags stay open")
		var spot: Vector2 = tags.get("_spots")[0]
		_move(spot if on_tag else Vector2(spot.x, 890.0))
		await _physics(3)
		await _press()
		await _release()
		_check(_hand.get("_point_anchor") == Vector3.INF and editor.visible == on_tag,
				"a click on the first opens the rooms" if on_tag else "a click beside them puts them away")
	editor.close()
	_move(roof)
	await _physics(3)
	_check(BuildingBox.building_of(_hand.reach.ray().get("collider")) == home, "the hand is back on the roof")


## A click on a closed office opens its tags, and they stay; the click that puts them away does
## nothing else.
func _test_closed_office() -> void:
	var districts: Districts = _main.get_node("Districts")
	var editor: RoomEditor = _main.get_node("RoomEditor")
	var office := districts.buildings[districts.keys[0]]
	(_main.get_node("CameraRig") as GodCamera).start_at(office)
	await _physics(5)
	_move(_camera.unproject_position(office.global_position + Vector3.UP * BuildingBox.size_of(office).y / 2.0))
	await _physics(3)
	await _press()
	await _release()
	_check(_hand.get("_point_anchor") != Vector3.INF, "a click on a closed office opens its tags")
	_move(Vector2(800.0, 890.0))
	await _physics(3)
	await _press()
	await _release()
	_check(_hand.get("_point_anchor") == Vector3.INF and not editor.visible, "a click elsewhere only puts them away")


## The house of a free block that asks the player in opens on a click on its sign.
func _test_asked_in() -> void:
	var districts: Districts = _main.get_node("Districts")
	var editor: RoomEditor = _main.get_node("RoomEditor")
	var flags: NeedFlags = _main.get_node("HUD/Desk/Flags")
	for i in districts.block_members(districts.block_of(districts.keys[0])):
		districts.join(i)
	var asking := range(districts.buildings.size()).filter(districts.asks)
	_check(asking.size() == 1, "one house of a free block asks")
	var house := districts.buildings[asking[0]]
	(_main.get_node("CameraRig") as GodCamera).start_at(house)
	await get_tree().create_timer(1.0).timeout
	_check(not flags.is_flagged(house), "but not while the block is celebrated")
	await get_tree().create_timer(UiSettings.new().party_banner_seconds).timeout
	var foot: Vector2 = _camera.unproject_position(flags.call("_foot_of", house))
	_move(foot + (flags.call("_card_of", house, foot) as Rect2).get_center())
	await _physics(3)
	await _press()
	await _release()
	_check(editor.visible, "a click on its sign opens its rooms")
	editor.close()


## A house of yours opens on a click, and on one just beside it; the second of a double click does
## nothing in there.
func _test_opening(home: Node3D) -> void:
	var editor: RoomEditor = _main.get_node("RoomEditor")
	await _press()
	await _release()
	_check(editor.visible, "a click on a house of yours opens its rooms")
	editor.close()
	var hand := _hand as GodHand
	hand._press_hit = {"collider": home}
	hand._press_target = _parked_taxis()[0]
	_check(hand._is_house_meant(), "even with something to pick up under the hand")
	hand._press_target = null
	var over := true
	while over:   # to the first place beside its wall
		_move(get_viewport().get_mouse_position() + Vector2(4.0, 0.0))
		await _physics(1)
		over = BuildingBox.building_of(_hand.reach.ray().get("collider")) == home
	await _press()
	await _release()
	_check(editor.visible, "a click just beside it opens it too")
	editor.close()
	await _physics(3)


func _test_trees_stay_rooted() -> void:
	var tree := await _point_at_a_tree(12.0)
	if tree == null:
		_check(false, "a tree on screen to grab")
		return
	await _press()
	await _drag(Vector2(0, -60), 6)
	_check(_hand.held != tree, "the hand doesn't pick up trees")
	await _release()


## What the hand has hold of stays under it, from as far away as the camera goes too.
func _test_drag_from_high_up() -> void:
	var rig: GodCamera = _main.get_node("CameraRig")
	rig.target_distance = GodCamera.S.distance_max
	rig.target_pitch = deg_to_rad(60.0)
	rig.target_pivot = Vector3.ZERO
	await get_tree().create_timer(1.0).timeout
	_move(get_viewport().get_visible_rect().size / 2.0 + Vector2(30.0, 40.0))
	await _physics(2)
	var held := rig.cursor_point()
	await _press()
	await _drag(Vector2(160.0, 90.0), 8)
	await _physics(5)
	var at := get_viewport().get_mouse_position()
	_check(rig._ground_drag and _camera.unproject_position(held).distance_to(at) < 3.0, "the spot the hand holds stays under it from high up")
	await _release()
	await get_tree().create_timer(0.6).timeout
	_check(_camera.unproject_position(held).distance_to(at) < 3.0, "and after it let go")
	rig.go_home()
	await get_tree().create_timer(2.5).timeout
	_check(is_equal_approx(rig.target_distance, rig._opening_distance) and absf(rig.yaw - rig._opening_view.x) < 0.02, "home is the first picture of the city")


# --- Helpers ---

## Points the mouse at a tree the hand can get close to (not one behind a
## building). Trees aren't hovered: the hand doesn't lift them.
func _point_at_a_tree(within := 6.0) -> SwayingTree:
	for n in get_tree().get_nodes_in_group("wind_reactive"):
		if n is SwayingTree:
			if not _on_screen(n.aim_point()):
				(_main.get_node("CameraRig") as GodCamera).fly_to(n.global_position, true)
				await get_tree().create_timer(1.0).timeout
			_move(_camera.unproject_position(n.aim_point()))
			await _physics(3)
			if _hand.global_position.distance_to(n.aim_point()) < within:
				return n
	return null


## Points the mouse at each candidate in turn; returns the first one the hand highlights.
func _hover_one_of(candidates: Array) -> Node3D:
	for c: Node3D in candidates:
		var at: Vector3 = c.aim_point() if c.has_method("aim_point") else c.global_position
		if not _on_screen(at):
			continue
		_move(_camera.unproject_position(at))
		await _physics(3)
		if _hand.hovered == c:
			return c
	return null


## People with nobody else within arm's reach, so the hand can only mean them (every
## building keeps someone on its corner, and neighbours stand close together), and nobody who still
## slides along from an earlier throw: he is gone before the button is down.
## Somebody who hangs from the hand now, or null. On a busy machine frames are long, and who was under the hand
## has walked on by the time it closes: then somebody else is tried.
func _lift_one() -> Node3D:
	for n in 3:
		var person := await _hover_one_of(_people_alone())
		if person:
			await _press()
			await _drag(Vector2(0, -30), 6)
			if _hand.held == person:
				return person
			await _release()
			await _frames(60)
	return null


func _people_alone() -> Array:
	var all := get_tree().get_nodes_in_group("citizens")
	return all.filter(func(c: Citizen) -> bool:
		if c.state != Citizen.State.WALKING:
			return false
		for other: Node3D in all:
			if other != c and other.global_position.distance_to(c.global_position) < ALONE:
				return false
		return true)


func _parked_taxis() -> Array:
	return get_tree().get_nodes_in_group("god_grabbable").filter(
			func(n: Node) -> bool: return n is RigidBody3D and n.has_method("on_tapped"))


func _on_screen(at: Vector3) -> bool:
	if _camera.is_position_behind(at):
		return false
	var p := _camera.unproject_position(at)
	return get_viewport().get_visible_rect().grow(-40.0).has_point(p)


func _move(to: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = to - get_viewport().get_mouse_position()
	e.position = to
	e.global_position = to
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else 0
	Input.parse_input_event(e)


func _drag(by: Vector2, steps: int) -> void:
	var start := get_viewport().get_mouse_position()
	for i in steps:
		_move(start + by * float(i + 1) / steps)
		await _physics(1)


func _press() -> void:
	await _button(true)


func _release() -> void:
	await _button(false)


func _button(down: bool, double := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.double_click = double
	e.position = get_viewport().get_mouse_position()
	e.global_position = e.position
	Input.parse_input_event(e)
	# Input is handed out once per frame, before its physics steps; a slow frame runs
	# several steps, so wait for the next frame or the click may not have arrived yet.
	await get_tree().process_frame
	await _physics(2)


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


## City Hall's tape comes off with one click on its scrap, or one pull at any of it.
func _test_red_tape() -> void:
	var tapes: Tapes = _main.get_node("Tapes")
	var rooms: Rooms = _main.get_node("Rooms")
	var home := (_main.get_node("Districts") as Districts).start_building()
	var index: int = _main.get_node("Districts").headquarters
	var flat := rooms.settings.kind(&"small_apartment")
	(_main.get_node("Treasury") as Treasury).money = 900.0
	rooms.place(index, flat, Vector2i(0, 4))
	var piece := rooms.layout_of(index).piece_at(Vector2i(0, 4))
	var scraps: TapeScraps = _main.get_node("HUD/Desk/Tape")
	var rig: GodCamera = _main.get_node("CameraRig")
	rig.fly_to(home.global_position, false)
	rig.target_yaw = home.global_rotation.y + PI
	await _physics(120)
	for way: String in ["a click on the scrap", "a pull"]:
		tapes.put(index, piece)
		var ends := tapes.on[index].lines()
		await _physics(3)
		_move(_camera.unproject_position((ends[0] + ends[1]) / 2.0) if way == "a pull" \
				else scraps._shown[tapes.on[index]].get_center())
		await _physics(3)
		await _press()
		_check(_hand._press == GodHand.Press.PULLING, "the hand has hold of the red tape")
		if way == "a pull":
			await _drag(Vector2(80, 0), 6)
			_check(tapes.on.is_empty(), "a pull takes it off before the button goes up")
		await _release()
		_check(tapes.on.is_empty() and piece.runs() and not _main.get_node("RoomEditor").visible,
				"%s takes it off, and nothing else happens" % way)


## A trash bag dropped on another squashes it, and both still sit in the street.
func _test_bag_squash() -> void:
	var bags: Array[StreetProp] = []
	for node in _main.get_node("CityProps").get_children():
		if node is StreetProp and (node as StreetProp).is_squashy():
			bags.append(node)
		if bags.size() == 2:
			break
	_check(bags.size() == 2, "the sidewalks have trash bags")
	if bags.size() < 2:
		return
	var below := bags[0]
	var above := bags[1]
	above.global_position = below.global_position + Vector3.UP * 1.5
	above.linear_velocity = Vector3.DOWN * 4.0
	above.sleeping = false
	below.sleeping = false
	await _frames(60)
	_check(below.squash_amount() > 0.1, "a bag dropped on a bag squashes it")
