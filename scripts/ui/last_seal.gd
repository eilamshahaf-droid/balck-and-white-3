class_name LastSeal
extends Control
## The end of a district full of seals (`Farewell`): the last official is conscientious to the end and
## seals the last door, from the inside. Then he knocks. The end of his paper sticks out of the crack: the hand pulls it
## out, metres of it, with the wax last, or a click does. He thanks the seal in the hand and goes,
## and once the hand lets go of it all the others in the district fall. Whoever only watches sees him
## leave by the window.

## The last seal has fallen.
signal over

enum Part { ENTERS, KNOCKS, FREE, FALLS }

const L: LastSealSettings = preload("res://data/last_seal.tres")
const U: UiSettings = preload("res://data/ui.tres")
const F: FarewellSettings = preload("res://data/farewell.tres")
const Sfx := preload("res://scripts/sfx.gd")
const STEPS := 22   # pieces of the paper between crack and hand
const BEHIND := 0.9   # metres behind the door where nobody sees him

var _part := Part.ENTERS
var _seals: Seals
var _rig: GodCamera
var _city: City
var _hand: GodHand
var _office: Node3D
var _door := LastDoor.new()
var _clerk: Clerk
var _show: Tween
var _moves: Tween   # the camera, back from the falling papers
var _time := 0.0
var _sees := 0.0                # how wide the camera does everywhere else
var _is_near_door := false
var _grows: Tween   # the glove
var _rested := 0.0      # seconds the mouse hasn't moved,
var _rests_at := Vector2.ZERO   # and where
# He knocks.
var _knock := 0                 # which one comes next
var _raps: Array[float] = []    # seconds until those of this one
var _until_knock := 0.0
var _knocking: AudioStreamPlayer
var _alone := 0.0               # seconds nobody touched the paper
# The paper.
var _has_end := false           # it sticks out of the crack
var _out := L.end_out           # pixels of it out of the crack
var _strain := 0.0              # how hard the wax holds, 0 to 1
var _held := false
var _offset := 0.0              # where on it the hand took it, from its end
var _pressed_at := Vector2.ZERO
var _by_itself: Tween
var _tip := Vector2.INF         # where its end is
var _flap := 0.0
var _heard := 0                 # tears so far,
var _torn := 0                  # and those there were
var _quiet := 0.0
# The seal in the hand.
var _seal_at := Vector2.INF
var _seal_turn := 0.0
var _falls := -1.0              # seconds since the hand let go of it
var _drop := 0.0
var _plop := INF                # seconds since the wax came through
var _is_gone := false           # he is on his way, and nothing keeps the others up


func _init(seals: Seals, rig: GodCamera, city: City, hand: GodHand, office: Node3D) -> void:
	_seals = seals
	_rig = rig
	_city = city
	_hand = hand
	_office = office
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hand.ends.append(_end_at)
	_hand.is_for_ends = true


func _exit_tree() -> void:
	_hand.ends.erase(_end_at)
	_hand.is_for_ends = false


## The camera goes to the door at `foot`, in the office's own space.
func go_near(foot: Vector3) -> void:
	_office.add_child(_door)
	_door.position = foot + Vector3(0.0, 0.0, -F.dark_clear - 0.1)
	_door.rotation.y = PI
	var place := Transform3D(_office.global_basis.orthonormalized(), _door.to_global(Vector3(L.near_aside, L.near_high, 0.0)))
	_hand.visible = false   # until there is something for it
	_is_near_door = true
	_sees = _rig.camera.fov
	_look_wide(L.near_sees, F.near_takes)
	_rig.clear_before = L.near_shows
	ArtStyle.is_all_sharp = true
	_rig.face_at(place, Vector3(L.door.x, L.door.y * 0.5, 0.0), L.near, L.near_asides, PackedFloat32Array([L.near_pitch]))


## He comes out with his paper, looks at the street and at the paper, and goes in again.
func begin() -> void:
	_clerk = Clerk.dressed()
	_clerk.remove_from_group(&"god_grabbable")
	_city.add_child(_clerk)
	_clerk.set_physics_process(false)
	_clerk.scale_by(L.clerk_scale)
	var face := Node3D.new()
	InspectorLooks.give_eyes(face)
	InspectorLooks.give_tie(face)
	_clerk.wear(face)
	_clerk.carry_roll(L.paper, L.words, LastDoor.WRITING)
	_stand(-BEHIND)
	_show = create_tween()
	_show.tween_callback(_open.bind(true))
	_show.tween_method(_stand, -BEHIND, L.stands, L.steps_out)
	for side: float in [1.0, -1.0, 0.0]:
		_show.tween_method(_turn, L.turns * (1.0 if side < 0.0 else 0.0 if side > 0.0 else -1.0), L.turns * side, 0.2)
		_show.tween_interval(L.looks if side else 0.1)
	_show.tween_property(_clerk, ^"rotation:x", L.bows, 0.2)
	_show.tween_interval(L.looks_at_roll)
	_show.tween_property(_clerk, ^"rotation:x", 0.0, 0.15)
	_show.tween_method(_stand, L.stands, -BEHIND, L.steps_in)
	_show.tween_callback(_open.bind(false))
	_show.tween_interval(L.shuts)
	_show.tween_callback(_shut_in)
	_show.tween_interval(L.paper_after)
	_show.tween_callback(func() -> void:
		Sfx.ui(get_tree(), &"inside_roll")
		_door.pull_paper(L.paper_takes))
	_show.tween_interval(L.end_after)
	_show.tween_callback(func() -> void:
		_has_end = true
		_flap = 1.0
		_rested = 0.0
		_bring_hand())
	_show.tween_interval(L.paper_takes - L.end_after + 0.2)
	_show.tween_callback(func() -> void:
		Sfx.ui(get_tree(), &"inside_stamp")
		BackgroundSound.still_hum(true))
	_show.tween_interval(L.stamp_after)
	_show.tween_callback(_door.press_wax)
	_show.tween_callback(func() -> void:
		_part = Part.KNOCKS
		_until_knock = L.silence)


## `metres` before the door, on the pavement.
func _stand(metres: float) -> void:
	var at := _door.to_global(Vector3(0.0, 0.0, metres))
	_clerk.global_position = Vector3(at.x, _door.global_position.y, at.z)


## So far to the side of the street; the more to the right as the player sees it.
func _turn(to: float) -> void:
	_clerk.rotation.y = _door.global_rotation.y + to


func _open(on: bool) -> void:
	_turn(0.0)
	_door.open(on)
	if on:
		Sfx.ui(get_tree(), &"hall_door_open")
	else:   # heard as it falls shut
		create_tween().tween_callback(Sfx.ui.bind(get_tree(), &"hall_door_shut")).set_delay(maxf(L.shuts - F.door_shuts_at, 0.0))


func _shut_in() -> void:
	_clerk.visible = false
	BackgroundSound.make_room()
	_door.show_shadow()


## Everything of it goes: the certificate has come, or the city goes on.
func put_away() -> void:
	set_process(false)
	visible = false
	_hand.is_for_ends = false
	for tween: Tween in [_show, _by_itself, _moves]:
		if tween:
			tween.kill()
	_silence_him()
	_step_back()
	BackgroundSound.still_hum(false)
	_door.queue_free()
	if is_instance_valid(_clerk) and not _is_gone:
		_clerk.queue_free()
	if _part != Part.FALLS:
		_seals.let_fall(0.0)
	_part = Part.FALLS


## The glove comes up to the paper.
func _bring_hand() -> void:
	_hand.visible = true
	_grows = create_tween()
	_grows.tween_property(_hand, ^"glove", L.glove, L.glove_comes).from(L.glove * 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## It isn't in the picture while the player only watches.
func _look_after_hand(delta: float) -> void:
	var at := get_global_mouse_position()
	_rested = 0.0 if _held or at != _rests_at else _rested + delta
	_rests_at = at
	if _hand.visible and _rested > L.glove_rests:
		_hand.visible = false
	elif not _hand.visible and _rested == 0.0:
		_bring_hand()


func _step_back() -> void:
	_hand.visible = true
	if not _is_near_door:
		return
	_is_near_door = false
	if _grows:
		_grows.kill()
	_hand.glove = 1.0
	_look_wide(_sees, F.near_takes)
	_rig.clear_before = 0.0
	ArtStyle.is_all_sharp = false


func _look_wide(degrees: float, seconds: float) -> void:
	_rig.create_tween().tween_property(_rig.camera, ^"fov", degrees, seconds).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_time += delta
	_quiet -= delta
	_flap = maxf(_flap - delta * 2.5, 0.0)
	_plop += delta
	match _part:
		Part.KNOCKS:
			_keep_knocking(delta)
			_move_paper(delta)
			_look_after_hand(delta)
		Part.FREE, Part.FALLS:
			_move_seal(delta)
	queue_redraw()


# --- He knocks ---

func _keep_knocking(delta: float) -> void:
	if _held or _by_itself:
		_alone = 0.0
		return
	_alone += delta
	for k in range(_raps.size() - 1, -1, -1):
		_raps[k] -= delta
		if _raps[k] <= 0.0:
			_raps.remove_at(k)
			_door.jump(true)
			_flap = 1.0
			if _raps.is_empty() and _knock == L.raps.size():
				Voice.say_as(self, &"secretary", L.secretary)
	_until_knock -= delta
	if _until_knock > 0.0:
		return
	if _alone > L.silence + L.patience:
		_leave_by_window()
		return
	var raps := L.raps_of(_knock)
	_knocking = Sfx.ui(get_tree(), StringName("clerk_knock_%d" % mini(_knock + 1, L.raps.size())))
	_raps.assign(raps)
	_knock += 1
	_until_knock = raps[-1] + L.between if _knock < L.raps.size() else L.again


## The hand is at the paper: he waits for it, in the middle of a knock too.
func _silence_him() -> void:
	_raps.clear()
	_until_knock = L.between
	if is_instance_valid(_knocking):
		_knocking.queue_free()
	_knocking = null


# --- The paper ---

func _crack() -> Vector2:
	return _rig.camera.unproject_position(_door.crack())


## Where its end hangs when nobody holds it.
func _rest() -> Vector2:
	var far := minf(_out, L.end_out + (_out - L.end_out) * 0.45)
	return _crack() + Vector2(far * 0.96, far * 0.12 + (_out - L.end_out) * 0.3 + sin(_time * 1.7) * 3.0 - sin(_time * 34.0) * _flap * 16.0)


func _is_near(at: Vector2, reach: float) -> bool:
	if not _has_end or _part != Part.KNOCKS or not _tip.is_finite():
		return false
	return at.distance_to(Geometry2D.get_closest_point_to_segment(at, _crack(), _tip)) < reach + L.end_wide / 2.0


## For the glove, which closes on it: the door while `at` is on the paper.
func _end_at(at: Vector2) -> Node3D:
	return _door if _is_near(at, L.takes_px) else null


## A press while all this goes on; true when it was for something here.
func press(at: Vector2) -> bool:
	if _part == Part.FREE:
		_let_go()
		return true
	if _part == Part.FALLS:
		return false   # on to the certificate
	if _part == Part.ENTERS:
		return true
	_rests_at = Vector2.INF   # it is there for whatever that click does
	if _is_near(at, L.takes_px):
		take(at)
	elif _door.has_place(_on_wall(at)):
		_door.jump(false)
		_flap = 1.6
		Sfx.ui(get_tree(), &"last_door_rattle")
	return true


## Where the mouse is on the plane of the door.
func _on_wall(at: Vector2) -> Vector3:
	var hit: Variant = Plane(_door.global_basis.z, _door.global_position).intersects_ray(
			_rig.camera.project_ray_origin(at), _rig.camera.project_ray_normal(at))
	return hit if hit != null else Vector3.INF


## The hand takes the paper at `at`.
func take(at: Vector2) -> void:
	if _by_itself:
		return
	_silence_him()
	_held = true
	_pressed_at = at
	_offset = _out - at.distance_to(_crack())


## Where the glove closes on it, on the screen.
func _fist() -> Vector2:
	return _rig.camera.unproject_position(_hand.inside(L.fist))


func is_held() -> bool:
	return _held


func pull_to(at: Vector2) -> void:
	var far := at.distance_to(_crack()) + _offset
	var whole := L.end_out + L.paper_long
	_out = clampf(far, _out, whole)
	_torn = maxi(_torn, floori((_out - L.end_out) / L.paper_long * L.tears + 0.001))
	var before := _strain
	_strain = clampf((far - whole) / L.wax_holds, 0.0, 1.0)
	if before == 0.0 and _strain > 0.0:
		Sfx.ui(get_tree(), &"wax_stuck")
	_door.bend(_strain)
	_tip = _fist() if _held else at
	if _strain >= 1.0:
		_come_out()


## The button came up: a click pulls all of it by itself.
func release(at: Vector2) -> void:
	if _part == Part.FREE and _held:
		_held = false
		_let_go()
	if not _held:
		return
	_held = false
	_strain = 0.0
	_door.bend(0.0)
	if at.distance_to(_pressed_at) < L.click_px:
		_pull_by_itself()


func _pull_by_itself() -> void:
	var from := _tip if _tip.is_finite() else _rest()
	var side := signf(size.x / 2.0 - _crack().x + 1.0)
	var way := Vector2(maxf(side, 0.0) * 2.0 - 1.0, -0.12).normalized()
	var to := _crack() + way * (L.end_out + L.paper_long + L.wax_holds + 1.0)
	_torn = L.tears   # one sound for all of it
	_heard = L.tears
	_offset = 0.0
	Sfx.ui(get_tree(), &"paper_out_whole")
	_by_itself = create_tween()
	_by_itself.tween_method(pull_to, from, to, L.by_itself).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _move_paper(delta: float) -> void:
	if _held:
		pull_to(get_local_mouse_position())
	elif _by_itself == null:
		var rest := _rest()
		_tip = rest if not _tip.is_finite() else _tip.lerp(rest, 1.0 - exp(-9.0 * delta))
	if _heard < _torn and _quiet <= 0.0:
		_heard += 1
		_quiet = L.tears_apart
		Sfx.ui(get_tree(), StringName("paper_out_%d" % _heard))


## Plop.
func _come_out() -> void:
	_part = Part.FREE
	_plop = 0.0
	_seal_at = _tip
	_by_itself = null
	Sfx.ui(get_tree(), &"wax_plop")
	BackgroundSound.still_hum(false)
	_door.let_out()
	_show = create_tween()
	_show.tween_interval(L.thanks_after)
	_show.tween_callback(func() -> void:
		_door.clear_glass()
		_clerk.visible = true
		_clerk.drop_roll()
		_open(true))
	_show.tween_method(_stand, -BEHIND, L.stands, L.steps_out)
	_show.tween_callback(func() -> void: _turn(L.turns * signf(_seal_at.x - _crack().x)))   # to the seal, not to the player
	_show.tween_interval(0.25)
	_show.tween_callback(func() -> void:
		_clerk.salute(L.salute)
		Voice.say(_clerk, L.thanks_for(Stamps.count_thanks()), Voice.When.NOW))
	_show.tween_interval(L.leaves_after)
	_show.tween_callback(_go)


## He is off, a long way home.
func _go() -> void:
	_clerk.set_physics_process(true)
	_clerk.rotation.x = 0.0
	_clerk.go_home(_city, _city.node_position(_city.farthest_node(_clerk.global_position)), 0.0)
	_is_gone = true
	_show = create_tween()
	_show.tween_interval(L.gone_after)
	_show.tween_callback(_let_go)
	if _falls >= 0.0 or not _seal_at.is_finite():
		_let_all_fall()


## Nobody helped him: out he climbs, his suitcase first, and says nothing.
func _leave_by_window() -> void:
	_part = Part.FREE
	_silence_him()
	_has_end = false
	_door.open_window()
	_door.clear_glass()
	Sfx.ui(get_tree(), &"clerk_window")
	BackgroundSound.still_hum(false)
	_clerk.visible = true
	_clerk.drop_roll()
	var foot := _door.window_foot()
	var case := _clerk.throw_case()
	_city.add_child(case)
	var inside := _door.to_global(foot + Vector3(0.0, 0.5, -BEHIND))
	var ground := _door.to_global(Vector3(foot.x + 0.9, 0.3, 1.5))
	case.global_position = inside
	case.global_rotation = _door.global_rotation
	_turn(0.0)
	_clerk.rotation.x = L.dives   # head first, or he would come through the wall
	var tall := Inspector.HEIGHT * L.clerk_scale
	_clerk.global_position = _door.to_global(foot + Vector3(0.0, 0.5, -tall))
	_show = create_tween()
	_show.tween_interval(L.window_opens + L.shutters_open)
	var falls := L.case_lands - L.window_opens - L.shutters_open
	_show.tween_property(case, ^"global_position", _door.to_global(foot + Vector3(0.3, 0.7, 0.7)), falls * 0.5)
	_show.tween_property(case, ^"global_position", ground, falls * 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_show.tween_property(_clerk, ^"global_position", _door.to_global(foot + Vector3(0.0, 0.5, 0.0)), (L.shoes_land - L.case_lands) * 0.6)
	_show.tween_property(_clerk, ^"global_position", _door.to_global(Vector3(foot.x, 0.0, 1.3)), (L.shoes_land - L.case_lands) * 0.4) \
			.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_show.parallel().tween_property(_clerk, ^"rotation:x", 0.0, (L.shoes_land - L.case_lands) * 0.4)
	_show.tween_interval(0.6)
	_show.tween_callback(func() -> void:
		case.queue_free()
		_clerk.take_case()
		_go())


# --- The seal in the hand, and all the others ---

func _move_seal(delta: float) -> void:
	if not _seal_at.is_finite():
		return
	if _falls < 0.0:
		var goal := _fist()
		_seal_turn = lerpf(_seal_turn, clampf((_seal_at.x - goal.x) * 0.012, -0.7, 0.7), 1.0 - exp(-8.0 * delta))
		_seal_at = _seal_at.lerp(goal, 1.0 - exp(-16.0 * delta))
		return
	_falls += delta
	_drop = minf(_drop + L.falls * 3.0 * delta, L.falls)
	_seal_at += Vector2(sin(_falls * 7.0) * 90.0, _drop) * delta
	_seal_turn += cos(_falls * 7.0) * 1.6 * delta
	if _seal_at.y > size.y + L.held_down:
		_seal_at = Vector2.INF


## The hand lets go of the seal: when he is off the others follow it down.
func _let_go() -> void:
	if _falls < 0.0 and _seal_at.is_finite():
		_falls = 0.0
	if _is_gone:
		_let_all_fall()


func _let_all_fall() -> void:
	if _part == Part.FALLS:
		return
	_part = Part.FALLS
	_show.kill()
	_step_back()
	_rig.face(_office, L.far, F.asides, L.far_pitches)
	_seals.let_fall(L.first_after)
	Voice.fall_silent(self)
	var middle := Vector3.ZERO
	for house in _city.building_nodes:
		middle += Vector3(house.global_position.x, 0.0, house.global_position.z) / _city.building_nodes.size()
	var back := _rig.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	back.tween_property(_rig, ^"target_pivot", middle, L.moves_back - GodCamera.S.fly_duration).set_delay(GodCamera.S.fly_duration)
	back.tween_property(_rig, ^"target_distance", L.farthest, L.moves_back).from(L.far).set_delay(L.first_after)
	back.tween_property(_rig, ^"target_pitch", deg_to_rad(L.farthest_pitch), L.moves_back).set_delay(L.first_after)
	_moves = back
	_show = create_tween()
	_show.tween_interval(L.all_at_most)
	_show.tween_callback(over.emit)
	_seals.all_fell.connect(func() -> void:
		_show.kill()
		_show = create_tween()
		_show.tween_interval(L.last_after + _seals.S.fall_seconds)
		_show.tween_callback(over.emit), CONNECT_ONE_SHOT)


# --- Drawing ---

func _draw() -> void:
	if _part == Part.KNOCKS or _part == Part.ENTERS and _has_end:
		_draw_paper()
	elif _seal_at.is_finite():
		_draw_seal()


## From the crack to the hand, hanging through when there is more of it than the way is long.
func _draw_paper() -> void:
	if not _tip.is_finite():
		_tip = _rest()
	var from := _crack()
	var far := from.distance_to(_tip)
	var slack := maxf(_out - far, 0.0)
	var middle := (from + _tip) / 2.0 + Vector2(0.0, slack * 0.7)
	# It lies in the crack: straight out of it first, and only then where the wind or the hand has it.
	var line := PackedVector2Array([from])
	from.x += L.end_in_crack
	for k in STEPS + 1:
		var f := float(k) / STEPS
		var at := from.lerp(middle, f).lerp(middle.lerp(_tip, f), f)
		at.y += sin(f * 5.0 + _time * 2.0) * 5.0 * f * (1.0 - _strain)
		line.append(at)
	var hot := _held or _by_itself != null or _is_near(get_local_mouse_position(), L.near_px)
	_draw_band(line, L.end_wide, hot, true)
	from = _crack()
	if _strain > 0.0:
		SealPainter.draw_wax(self, from - from.direction_to(_tip) * 26.0 * (1.0 - _strain), lerpf(0.5, 1.0, _strain))
		if _strain > 0.5:
			_draw_ticks(from, _strain)


## A band of City Hall's brown paper along `line`, torn at its end, with its word on it as long as it goes; its other end is
## `caught` in the door, or cut.
func _draw_band(line: PackedVector2Array, wide: float, hot := false, caught := false) -> void:
	var up := PackedVector2Array()
	var down := PackedVector2Array()
	for k in line.size():
		var way := (line[mini(k + 1, line.size() - 1)] - line[maxi(k - 1, 0)]).normalized().orthogonal() * wide / 2.0
		up.append(line[k] + way)
		down.append(line[k] - way)
	var last := line[-1]
	var along := (line[-1] - line[-2]).normalized()
	var out := up.duplicate()
	for k in range(1, 4):   # the torn end
		out.append(up[-1].lerp(down[-1], k / 4.0) + along * (9.0 if k % 2 else -3.0))
	down.reverse()
	out.append_array(down)
	if not caught:
		out.append(up[0])
	if hot:
		draw_polyline(out, U.yellow, 9.0, true)
	for k in line.size() - 1:   # piece by piece: a band that crosses itself is no polygon
		var piece := PackedVector2Array([up[k], up[k + 1], down[line.size() - 2 - k], down[line.size() - 1 - k]])
		draw_primitive(piece, PackedColorArray([L.paper, L.paper, L.paper, L.paper]), PackedVector2Array())
	draw_colored_polygon(PackedVector2Array([up[-1], up[-1].lerp(last, 0.5) + along * 9.0, last - along * 3.0,
			down[0].lerp(last, 0.5) + along * 9.0, down[0], last - along * 14.0]), L.paper)
	draw_polyline(out, L.paper_edge, 2.5, true)
	var font := LastDoor.WRITING
	var word := font.get_string_size(L.words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24)
	var step := line[0].distance_to(line[-1]) / (line.size() - 1)
	var each := ceili((word.x + 46.0) / maxf(step, 1.0))
	var half := ceili(each / 2.0)
	for k in range(line.size() - 1 - half, half - 1, -each):
		var turn := (line[k + 1] - line[k - 1]).angle()
		draw_set_transform(line[k], turn if absf(turn) < PI / 2.0 else turn + PI)
		draw_string(font, Vector2(-word.x / 2.0, 9.0), L.words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, L.ink)
	draw_set_transform(Vector2.ZERO)


## Short yellow strokes round `at`, longer the more there is of it.
func _draw_ticks(at: Vector2, much: float) -> void:
	for k in 9:
		var way := Vector2.from_angle(TAU * k / 9.0 + 0.2)
		draw_line(at + way * 58.0, at + way * (62.0 + 20.0 * much), U.yellow, 5.0, true)


func _draw_seal() -> void:
	var line := PackedVector2Array()
	for k in 9:
		var y := lerpf(-L.held_up, L.held_down, k / 8.0)
		line.append(_seal_at + Vector2(sin(k * 0.8 + _time * 3.0) * 7.0, y).rotated(_seal_turn * (0.4 + 0.6 * k / 8.0)))
	_draw_band(line, L.end_wide)
	SealPainter.draw_wax(self, line[3], L.wax_drawn, 0.0, _seal_turn)
	if _plop < 0.35:
		_draw_ticks(line[3], 1.0 - _plop / 0.35)
