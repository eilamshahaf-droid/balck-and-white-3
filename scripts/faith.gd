class_name Faith
extends Node
## Paperwork (the pool that used to be belief; the code keeps the name), witnesses and
## exposure for the whole city. The offices fill the pool (Economy, through `settle`).
##
## Miracles report what people could see (a cloud raining from a clear sky).
## A few times a second, everyone with a clear view of it reacts once per
## event, through the belief formula in balance.gd. People with phones film
## it, and every video raises exposure: how convinced the world is that you
## exist. Lifting and throwing with the hand are not reported: belief comes
## only from miracles.

## Paperwork left the pool, paying for `use` (rep, demand, upkeep, bury, room, ...).
signal spent(amount: float, use: StringName)

const B = preload("res://data/balance.tres")
const LAYER_WORLD := 1

## 0..1, shown to the player.
var exposure := 0.0
## The city has noticed something at least once: until then nobody needs to know about it.
var ever_exposed := false
## The paperwork pool: the offices fill it; rooms, floors, exit forms and the Fixer spend it.
var belief_pool := B.belief_start

var _events := {}        # subject -> {kind, intensity, situation, time_left, id}
var _next_id := 0
var _timer := 0.0


## Something visible is happening to `subject`. Call it again to keep the
## event alive; a new kind starts a new event that everyone may react to again,
## unless `replace` is false (then whatever is already going on carries on).
## deniability: how easy it is to explain without a god (0..1).
## helped: the people this miracle actually helped (they read it most kindly).
## radius: how far away it can be seen (a cloud over a roof carries further than a lifted cab).
func report(subject: Node3D, kind: StringName, intensity: float, situation: float, duration := 0.5,
		replace := true, deniability := 0.15, helped: Array = [], radius := -1.0) -> void:
	var e: Dictionary = _events.get(subject, {})
	if e.is_empty() or (replace and e.kind != kind):
		_next_id += 1
		e = {"kind": kind, "intensity": intensity, "situation": situation, "id": _next_id,
				"deniability": deniability, "helped": helped,
				"radius": radius if radius > 0.0 else B.witness_radius}
		_events[subject] = e
	e.time_left = maxf(e.get("time_left", 0.0), duration)


func end_report(subject: Node3D) -> void:
	_events.erase(subject)


## Raise (or lower) how much the city has noticed, kept in 0..1.
func add_exposure(amount: float) -> void:
	exposure = clampf(exposure + amount, 0.0, 1.0)


## Take paperwork from the pool for `use` (what it paid for, for the balance bot).
## Returns false (and takes nothing) if there isn't enough.
func spend(amount: float, use := &"other") -> bool:
	if amount > belief_pool:
		return false
	belief_pool -= amount
	spent.emit(amount, use)
	return true


## Paperwork comes back (it may go over what can be kept).
func give(amount: float) -> void:
	belief_pool += amount


## The paperwork of a round, `change` (below 0: the rooms use more than the offices make):
## never under nothing, and what comes in stops at `cap`.
func settle(change: float, cap: float) -> void:
	belief_pool = maxf(belief_pool + change, 0.0) if change < 0.0 \
			else maxf(belief_pool, minf(belief_pool + change, cap))


func _physics_process(delta: float) -> void:
	ever_exposed = ever_exposed or exposure > 0.0
	exposure = maxf(exposure - B.exposure_decay * delta, 0.0)
	for subject in _events.keys():
		_events[subject].time_left -= delta
		if not is_instance_valid(subject) or _events[subject].time_left <= 0.0:
			_events.erase(subject)
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = B.witness_interval
	var people := get_tree().get_nodes_in_group("citizens")
	for subject in _events:
		_witness(subject, _events[subject], people)


func _witness(subject: Node3D, e: Dictionary, people: Array) -> void:
	var at: Vector3 = subject.aim_point() if subject.has_method("aim_point") else subject.global_position
	var space := get_viewport().world_3d.direct_space_state
	for c in people:
		if c == subject or c.has_seen_event(e.id):
			continue
		var eye: Vector3 = c.global_position + Vector3.UP * 1.6
		if eye.distance_to(at) > e.radius:
			continue
		var query := PhysicsRayQueryParameters3D.create(eye, at, LAYER_WORLD)
		var see_through = subject.get("see_through")
		if see_through:
			query.exclude = see_through
		if space.intersect_ray(query):
			continue  # a building is in the way
		var filmed: bool = c.witness(e, at)
		if filmed:
			exposure = minf(exposure + B.exposure_per_video * e.intensity, 1.0)


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"paperwork": belief_pool, "exposure": exposure, "ever_exposed": ever_exposed}


func from_save(saved: Dictionary) -> void:
	belief_pool = saved.paperwork
	exposure = saved.exposure
	ever_exposed = saved.get("ever_exposed", true)
