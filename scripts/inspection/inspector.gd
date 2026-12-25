class_name Inspector
extends RigidBody3D
## One City Hall inspector: he walks the streets from a key building to the door he was
## sent to. The hand can lift him and set him down (or throw him) somewhere else; he
## lies there a moment, gets up and starts walking again. Inspectors decides what
## happens when he arrives. City Hall learns: later ones wear a helmet, which the first throw
## only dents, and the last come as a neighbour, whom only their case gives away (Look).

## The hand let go of him (thrown or set down).
signal thrown
## He comes down after that, at so many metres a second.
signal landed(speed: float)
## He set out along a new way (InspectorTrails draws it).
signal set_out
## He lay there once too often: he goes back to his office.
signal had_enough
## He sat for a moment and gets up to go home for good.
signal got_up
## He came to rest on a roof, and sits there.
signal sat_on_roof
## A pink sheet fell out of his case at `at` (Leavings).
signal sheet_lost(at: Vector3)
## His moustache fell on the street: `thing`.
signal mask_lost(thing: LostThing)
## He lay there, and walks on (Cabs).
signal on_his_feet

enum State { WALKING, HELD, FLYING, SITTING, WAITING, RIDING }
enum Look { HAT, HELMET, NEIGHBOUR }
## What is on his head at the moment, as his sign and his slip show it.
enum Wear { HAT, HELMET, DENTED, BARE, NEIGHBOUR }

const ON_A_ROOF := 3.0   # metres up: that is no street
const I: InspectorSettings = preload("res://data/inspectors.tres")
const BODY := Vector3(0.6, 1.0, 0.4)
const HEAD := Vector3(0.38, 0.38, 0.38)
const HAT := Vector3(0.5, 0.12, 0.5)
const HEIGHT := 1.8
const HAT_AT := Vector3(0.0, 0.5 + BODY.y + HEAD.y + HAT.y / 2.0, 0.0)
const LEGS_AT := Vector3(0.0, 0.25, 0.0)
const SEAT := 0.4   # how much lower he is sitting down
const REST_SPEED := 0.4
const LOST_BELOW := -30.0

## The building he is after: one of yours, or a key building with the Fixer at its door.
var building: Node3D
## Which of the places at that door is his, the middle is 0, and how far from it that is.
var place := 0
var aside := Vector3.ZERO
var arrived := false
## Seconds since he left his office.
var age := 0.0
## He was at a door and asked for his paperwork: he asks only once.
var asked := false
## And got so much of it.
var took := 0.0
## Seconds he still has to look around at the door.
var inspecting_left := I.inspect_seconds
## Fell off the world.
var lost := false
## The hand let go of him in a swing the last time, rather than setting him down.
var flung := false
## The god yawned at him (Yawns): his clocks stand still until he wakes.
var is_asleep := false
## What he learned to wear.
var look := Look.HAT
## One who came as a neighbour has lost his moustache.
var is_unmasked := false
## He took a taxi once: seconds until it lets him out, and where.
var has_ridden := false
var ride_left := 0.0
var walks_left := 0.0   # and on foot after that
var taxi: Taxi          # he sits in it
var gets_out := Vector3.ZERO

var _state := State.WALKING
var _lifted_from := Vector3.ZERO
var _lifted_as := State.WALKING
var _throws := 0
var _falls := 0.0   # how fast, since the hand let go
var _goes_home := false
var _down := 0.0
var _city: City
var _goal := Vector3.ZERO
var _route: Array[Vector3] = []
var _rest := 0.0
var _body := Node3D.new()   # what is seen of him, apart from his physics
var _hint: Tween
var _hat: Node3D             # or his helmet, or his moustache: what flies off
var _hat_size := HAT
var _hat_at := HAT_AT
var _sheet_in := I.sheet_every
var _legs: MeshInstance3D
var _stands_for := 0.0   # seconds he still looks up at the hand
var _house: Node3D       # whose roof he sits on
var _climb: Tween        # his way down from there
var _looks_again := 0.0  # his age from which he would once more
var _slip: Tween      # his moustache does
var _held_for := 0.0
var _hat_off: LostThing   # it flew off his head
var _kerb := Vector3.ZERO  # he waits for a taxi there
var _arm: Node3D          # he waves with it
var _wave: Tween


func build(coat: Material, skin: Material) -> void:
	add_to_group("god_grabbable")
	set_meta("surface", &"flesh")
	mass = I.mass
	add_child(_body)
	collision_layer = 4
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(BODY.x, HEIGHT, BODY.z)
	shape.shape = box
	shape.position.y = HEIGHT / 2.0
	add_child(shape)
	_part(BODY, Vector3(0.0, 0.5 + BODY.y / 2.0, 0.0), coat)
	_part(HEAD, Vector3(0.0, 0.5 + BODY.y + HEAD.y / 2.0, 0.0), skin)
	_hat = _part(HAT, HAT_AT, coat)
	_legs = _part(Vector3(BODY.x * 0.8, 0.5, BODY.z), LEGS_AT, coat)


## In a coat, a red tie and with his case, and with what `p_look` puts on his head.
func dress(p_look: Look) -> void:
	look = p_look
	var hides := look == Look.NEIGHBOUR
	build(InspectorLooks.paint(I.disguise_shirts.pick_random() if hides else I.coat_color),
			InspectorLooks.paint(I.skin_color))
	InspectorLooks.give_tie(_body)
	InspectorLooks.give_eyes(_body)
	InspectorLooks.give_case(_body)
	if look == Look.HAT:
		return
	_hat.free()
	if hides:
		_legs.material_override = InspectorLooks.paint(I.coat_color)
		InspectorLooks.box(_body, InspectorLooks.HAIR, InspectorLooks.HAIR_AT, I.moustache_color)
		_hat = InspectorLooks.moustache()
		_hat_size = InspectorLooks.MOUSTACHE * Vector3(2.4, 1.0, 1.0)
		_hat_at = InspectorLooks.MOUSTACHE_AT
	else:
		_hat = InspectorLooks.helmet()
		_hat_size = InspectorLooks.HELMET * Vector3(1.0, 8.0, 1.0)
		_hat_at = InspectorLooks.HELMET_AT
	_hat.position = _hat_at
	_body.add_child(_hat)


## `thing` goes with him from now on, in his body's own space (he faces +z).
func wear(thing: Node3D) -> void:
	_body.add_child(thing)


## He passes for a neighbour until he stands at a door.
func is_hiding() -> bool:
	return look == Look.NEIGHBOUR and not is_unmasked and not arrived and not _goes_home and not is_asleep


## A click on one who passes for a neighbour: the moustache slips, and he puts it back.
func on_tapped(_from: Vector3) -> void:
	if not is_hiding() or _slip and _slip.is_running():
		return
	_slip = create_tween()
	_slip.tween_property(_hat, ^"position", _hat_at + I.slips_to, 0.1)
	_slip.parallel().tween_property(_hat, ^"rotation:z", I.slips_lean, 0.1)
	_slip.tween_interval(I.slips_seconds)
	_slip.tween_property(_hat, ^"position", _hat_at, 0.12)
	_slip.parallel().tween_property(_hat, ^"rotation:z", 0.0, 0.12)


## The moustache falls: it stays on the street, and everybody sees who he is.
func _unmask() -> void:
	is_unmasked = true
	mask_lost.emit(lose_hat())


## Larger than life by `factor`, to be seen from far away (his physics stay as they are).
func scale_by(factor: float) -> void:
	_body.scale = Vector3.ONE * factor


## The hand is over him: he rises a little off the street, to say he can be lifted.
func show_liftable(on: bool) -> void:
	if _goes_home:
		return   # nobody lifts him any more
	if _hint:
		_hint.kill()
	_hint = create_tween()
	_hint.tween_property(_body, ^"position:y", (I.hover_lift if on else 0.0) - (SEAT if is_asleep else 0.0), I.hover_seconds)


## The hand is over him: he stops for a moment and leans back to see it, but not again and again.
func look_up() -> void:
	if _state != State.WALKING or is_hiding() or age < _looks_again or _route.is_empty():
		return
	_looks_again = age + I.look_up_again
	_stands_for = I.look_up_seconds
	var lean := create_tween()
	lean.tween_property(_body, ^"rotation:x", -I.look_up_lean, 0.1)
	lean.tween_interval(I.look_up_seconds - 0.2)
	lean.tween_property(_body, ^"rotation:x", 0.0, 0.1)


## The corners of the walk left, from where he stands to the door; empty when he isn't
## walking.
func route_left() -> Array[Vector3]:
	return _route if _state == State.WALKING else ([] as Array[Vector3])


## Seconds left to the door from where he is, were he to walk all the way; by taxi, with that.
func seconds_away() -> float:
	if is_by_taxi():
		return ride_left + walks_left
	var metres := 0.0
	var from := global_position
	from.y = 0.0
	for p in _route:
		metres += from.distance_to(p)
		from = p
	return metres / I.speed


## Seconds until he gives up and goes home.
## He won't make it to his door.
func gives_up() -> bool:
	return is_walking() and not _goes_home and patience_left() <= seconds_away()


func patience_left() -> float:
	return I.patience_seconds - age


## Does he wait for a taxi, or sit in one.
func is_by_taxi() -> bool:
	return _state == State.WAITING or _state == State.RIDING


func is_waiting() -> bool:
	return _state == State.WAITING


func is_riding() -> bool:
	return _state == State.RIDING


## Where the camera should go for him: in a taxi to the corner where he gets out.
func place_to_see() -> Vector3:
	return gets_out if _state == State.RIDING else global_position


## He goes to `kerb` and waves down a taxi.
func hail(kerb: Vector3) -> void:
	_state = State.WAITING
	_kerb = kerb
	_arm = _part(Vector3(0.16, 0.8, 0.16), Vector3(BODY.x / 2.0, 0.4, 0.0), InspectorLooks.paint(I.coat_color))
	var shoulder := Node3D.new()
	shoulder.position = Vector3(0.0, 0.4 + BODY.y, 0.0)
	_body.add_child(shoulder)
	_arm.reparent(shoulder, false)
	_arm = shoulder
	_wave = create_tween().set_loops()
	_wave.tween_property(shoulder, ^"rotation:z", -0.5, 0.18)
	_wave.tween_property(shoulder, ^"rotation:z", 0.15, 0.18)


## With a hop into `cab`; he is seen no more until he gets out.
func get_in(cab: Taxi) -> void:
	var at := cab.global_position
	taxi = cab
	_stop_waving()
	_state = State.RIDING
	has_ridden = true
	collision_layer = 0
	remove_from_group("god_grabbable")
	var hop := create_tween()
	hop.tween_property(self, ^"global_position", (global_position + at) / 2.0 + Vector3.UP * 1.2, I.taxi_boards * 0.4)
	hop.tween_property(self, ^"global_position", at, I.taxi_boards * 0.4)
	hop.tween_callback(hide)


## What he has on his head, for the roof of the taxi; null when nothing.
func spare_hat() -> Node3D:
	return _hat.duplicate() if _hat.visible else null


## Out of the taxi at `at`, and along `way` to the door, with time enough for it.
func get_out(at: Vector3, way: Array[Vector3]) -> void:
	taxi = null
	show()
	global_position = Vector3(at.x, 0.0, at.z)
	collision_layer = 4
	if _goes_home:   # City Hall gave up meanwhile
		head_for(_city, _goal)
		return
	add_to_group("god_grabbable")
	_route = way
	_state = State.WALKING
	age = minf(age, I.patience_seconds - seconds_away() - I.taxi_spare)
	set_out.emit()


func _stop_waving() -> void:
	if _wave:
		_wave.kill()
		_wave = null
		_arm.queue_free()


## Walk along the streets of `city` to `goal`, from wherever he stands now, past the place `by` if there is one.
func head_for(city: City, goal: Vector3, by := Vector3.INF) -> void:
	_city = city
	_goal = goal
	_route.clear()
	var from := city.nearest_node(global_position)
	if by.is_finite():
		for n in city.route(from, city.nearest_node(by)):
			_route.append(city.node_position(n))
		_route.append(Vector3(by.x, 0.0, by.z))
		from = city.nearest_node(by)
	for n in city.route(from, city.nearest_node(goal)):
		_route.append(city.node_position(n))
	_route.append(Vector3(goal.x, 0.0, goal.z) + aside)
	arrived = false
	_stop_waving()
	_state = State.WALKING
	set_out.emit()


## Back to his office at `door`, where he is seen no more; first he sits for so many seconds.
func go_home(city: City, door: Vector3, sits: float) -> void:
	_goes_home = true
	_city = city
	_goal = door
	aside = Vector3.ZERO
	if sits <= 0.0:
		if _state == State.WALKING or _state == State.WAITING:   # else he goes once he is on his feet
			head_for(city, door)
		return
	_state = State.SITTING
	_rest = sits
	_sit(true)


## He sits down where he is, his hat over his eyes. In the hand or thrown he sleeps on.
func fall_asleep() -> void:
	is_asleep = true
	_sit(true)
	_pull_hat(true)


func wake_up() -> void:
	is_asleep = false
	_sit(false)
	_pull_hat(false)


## Before the door at `door` he looks at his list, shrugs and walks `inward` through it.
func go_in(door: Vector3, inward: Vector3, how: SurpriseSettings) -> void:
	_goes_home = true
	_state = State.SITTING
	_rest = INF
	freeze = true
	_fetch_hat()
	global_position = door
	rotation = Vector3(0.0, atan2(-inward.x, -inward.z), 0.0)   # to whoever set him down
	var list := _part(how.list_size, Vector3(0.0, 1.25, 0.42), InspectorLooks.paint(Color.WHITE))
	list.rotation.x = -0.5
	var part := how.goes_in / 6.0
	var tween := create_tween()
	tween.tween_interval(part * 2.0)
	tween.tween_property(_body, ^"position:y", how.shrugs, part * 0.5)
	tween.tween_property(_body, ^"position:y", 0.0, part * 0.5)
	tween.tween_callback(func() -> void: rotation.y += PI)
	tween.tween_property(self, ^"global_position", door + inward * (BuildingBox.PAVEMENT + BODY.x * 2.0), part * 3.0)
	tween.tween_callback(queue_free)


## His hat, to be left on the street: the one that flew off or the one on his head; null when he has none.
func lose_hat() -> LostThing:
	if _hat_off == null and _hat.visible:
		_throw_hat(Vector3.ZERO)
	var hat := _hat_off
	_hat_off = null
	return hat


func _physics_process(delta: float) -> void:
	if is_asleep:
		if _state == State.FLYING:
			_fly(delta)
		return
	age += delta
	match _state:
		State.HELD:
			_held_for += delta
			if look == Look.NEIGHBOUR and not is_unmasked and _held_for >= I.mask_holds:
				_unmask()
		State.WALKING:
			_walk(delta)
		State.WAITING:
			_step_to_kerb(delta)
		State.FLYING:
			_fly(delta)
		State.SITTING:
			_rest -= delta
			if _rest <= 0.0:
				_sit(false)
				got_up.emit()
				head_for(_city, _goal)


## A hat that is still his goes with him.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_hat_off):
		_hat_off.queue_free()


func on_grabbed() -> void:
	_house = null
	_lifted_from = global_position
	_lifted_as = _state
	_state = State.HELD
	arrived = false
	_held_for = 0.0
	_stop_waving()
	freeze = false
	if _climb:
		_climb.kill()
	_sit(false)


func on_released(throw_velocity: Vector3) -> void:
	var saved := look == Look.HELMET and _throws == 0
	if saved and throw_velocity != Vector3.ZERO:
		_dent()
	elif look == Look.NEIGHBOUR:
		if not is_unmasked:
			_unmask()
	elif throw_velocity != Vector3.ZERO and _hat_off == null:
		_throw_hat(throw_velocity * I.hat_share + Vector3.UP * I.hat_up)
	lie_down(I.dent_seconds if saved else I.stun_seconds * pow(1.0 - I.stun_shortens, _throws))
	_throws += 1
	flung = throw_velocity != Vector3.ZERO
	thrown.emit()


## The hand took him only for a moment: he goes on as if nothing had been.
func put_back() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_position = _lifted_from
	on_tapped.call_deferred(_lifted_from)
	if _lifted_as == State.WALKING or _lifted_as == State.WAITING:
		freeze = true
		head_for(_city, _goal)
		if _lifted_as == State.WAITING:
			on_his_feet.emit()
	else:
		_state = State.FLYING   # he lay there already


## Drop where he is and stay down `seconds` once he has come to rest (the balance bot's
## stand-in for a throw uses it too).
func lie_down(seconds: float) -> void:
	_state = State.FLYING
	freeze = false
	arrived = false
	_rest = 0.0
	_falls = 0.0
	_down = seconds


## How often the hand let go of him.
func throws() -> int:
	return _throws


func wears() -> Wear:
	if not _hat.visible:
		return Wear.BARE
	match look:
		Look.HELMET: return Wear.DENTED if _throws > 0 else Wear.HELMET
		Look.NEIGHBOUR: return Wear.NEIGHBOUR
	return Wear.HAT


func is_walking() -> bool:
	return _state == State.WALKING


## Where the hand should aim to pick him.
func aim_point() -> Vector3:
	return global_position + Vector3.UP * (HEIGHT / 2.0)


func _walk(delta: float) -> void:
	if _route.is_empty():
		arrived = true
		if _goes_home:
			queue_free()
		return
	if _stands_for > 0.0:
		_stands_for -= delta
		return
	var to_point := _route[0] - global_position
	to_point.y = 0.0
	var reach := I.arrive_radius if _route.size() == 1 else I.speed * delta + 0.5
	if to_point.length() <= reach:
		_route.pop_front()
		return
	if is_hiding():
		_sheet_in -= delta
		if _sheet_in <= 0.0:
			_sheet_in = I.sheet_every
			sheet_lost.emit(_body.to_global(InspectorLooks.CASE_AT))
	var dir := to_point.normalized()
	rotation = Vector3(0.0, atan2(dir.x, dir.z), 0.0)
	global_position = Vector3(global_position.x + dir.x * I.speed * delta, 0.0,
			global_position.z + dir.z * I.speed * delta)


func _step_to_kerb(delta: float) -> void:
	var to := _kerb - global_position
	to.y = 0.0
	if to.length() > I.speed * delta:
		rotation = Vector3(0.0, atan2(to.x, to.z), 0.0)
		global_position += to.normalized() * I.speed * delta


## Thrown or dropped: once he has come to rest he lies there a moment, then gets up.
func _fly(delta: float) -> void:
	if global_position.y < LOST_BELOW:
		lost = true
		return
	if _falls > I.lands_from and linear_velocity.y > -_falls / 2.0:
		landed.emit(_falls)
		_falls = -INF   # once
	_falls = maxf(_falls, -linear_velocity.y) if _falls >= 0.0 else _falls
	if linear_velocity.length() > REST_SPEED:
		_rest = 0.0
		return
	_rest += delta
	if _house == null and _rest >= I.roof_rest and global_position.y > ON_A_ROOF:
		_house = _house_under()
		if _house:
			freeze = true
			rotation = Vector3(0.0, rotation.y, 0.0)
			_sit(true)
			sat_on_roof.emit()
	if _rest < (_down if _house == null else maxf(_down, I.roof_seconds)):
		return
	freeze = true
	if _house:
		_climb_down()
	else:
		_get_up()


## The building he lies on, or null.
func _house_under() -> Node3D:
	var from := global_position + Vector3.UP
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 5.0, 1))
	return BuildingBox.building_of(hit.collider) if hit else null


## Over the edge above the door, down the wall, and on his feet.
func _climb_down() -> void:
	_state = State.SITTING
	_rest = INF
	_sit(false)
	var door := BuildingBox.door_of(_house)
	_house = null
	_climb = create_tween()
	_climb.tween_property(self, ^"global_position", Vector3(door.x, global_position.y, door.z), I.roof_crosses)
	_climb.tween_property(self, ^"global_position", door, I.roof_climbs)
	_climb.tween_callback(_get_up)


func _get_up() -> void:
	global_position.y = 0.0
	if _has_had_enough():
		rotation = Vector3(0.0, rotation.y, 0.0)
		had_enough.emit()
	else:
		_fetch_hat()
		head_for(_city, _goal)
		on_his_feet.emit()


## He was thrown so often that he goes home.
func _has_had_enough() -> bool:
	return I.throws_home > 0 and _throws >= I.throws_home


func _throw_hat(velocity: Vector3) -> void:
	var there: Node3D = _hat.duplicate()
	there.position = Vector3.ZERO
	_hat_off = LostThing.new(_hat_size, there, I.hat_mass)
	get_parent().add_child(_hat_off)
	_hat_off.global_transform = Transform3D(global_basis.orthonormalized(), _body.to_global(_hat_at))
	_hat_off.linear_velocity = velocity
	_hat_off.angular_velocity = Vector3(randf_range(-9.0, 9.0), 6.0, randf_range(-9.0, 9.0))
	_hat.visible = false


## The helmet did its work: it leans and has a crack.
func _dent() -> void:
	_hat.rotation.z = I.dent_lean
	_hat.scale.y = I.dent_squash
	(_hat.get_node(^"Dent") as Node3D).visible = true


## It hops back onto his head.
func _fetch_hat() -> void:
	if is_instance_valid(_hat_off):
		_hat.global_position = _hat_off.global_position
		_hat_off.queue_free()
		create_tween().tween_property(_hat, ^"position", _hat_at + (I.hat_asleep if is_asleep else Vector3.ZERO), I.hat_back) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hat_off = null
	_hat.visible = not is_unmasked


## Over his eyes, or back where it belongs.
func _pull_hat(down: bool) -> void:
	_hat.position = _hat_at + (I.hat_asleep if down else Vector3.ZERO)
	_hat.rotation.x = I.hat_asleep_leans if down else 0.0


## On the street with his legs before him, or up again.
func _sit(on: bool) -> void:
	if _hint:
		_hint.kill()
	_body.position.y = -SEAT if on else 0.0
	_legs.position = Vector3(0.0, SEAT + BODY.z / 2.0, 0.4) if on else LEGS_AT
	_legs.rotation.x = PI / 2.0 if on else 0.0


func _part(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = SharedMeshes.box(Vector3.ONE)
	mesh.material_override = material
	mesh.scale = size
	mesh.position = at
	_body.add_child(mesh)
	return mesh


## What a saved city keeps of him (Saving). One who is in the air or lies on the street is
## on his feet again when it opens.
func to_save() -> Dictionary:
	var at := place_to_see()   # out of a taxi he is out already
	return {"at": Vector2(at.x, at.z), "age": age if _state != State.RIDING else minf(age, I.patience_seconds - I.taxi_walks - I.taxi_spare),
			"ridden": has_ridden, "throws": _throws, "look": look,
			"asked": asked, "took": took, "inspecting_left": inspecting_left, "asleep": is_asleep,
			"unmasked": is_unmasked}


func from_save(saved: Dictionary) -> void:
	global_position = Vector3(saved.at.x, 0.0, saved.at.y)
	age = saved.age
	_throws = saved.throws
	if look == Look.HELMET and _throws > 0:
		_dent()
	is_unmasked = saved.get("unmasked", false)
	has_ridden = saved.get("ridden", false)
	_hat.visible = not is_unmasked
	asked = saved.asked
	took = saved.get("took", 0.0)
	inspecting_left = saved.inspecting_left
	head_for(_city, _goal)
	if _throws > 0:
		on_his_feet.emit()
	if saved.get("asleep", false):
		fall_asleep()
