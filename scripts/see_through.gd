class_name SeeThrough
extends Node
## Buildings between the camera (GodCamera) and what it looks at turn to glass, like the Sims' cutaway walls, and are
## solid again when they are out of the way.

## `building` is in the way and nearly gone, or it is back: what hangs on it goes and comes with it.
signal seen_through(building: Node3D, on: bool)

const S: HandSettings = preload("res://data/hand_settings.tres")
const SHORT := 3.0             # metres before what is looked at that nothing is in the way any more
const PROPS_GO := 0.5          # so far faded a building loses what hangs on it, and the hand reaches through it

var rig: GodCamera

var _fade := {}                 # building body -> current fade (0 solid .. 1 fully faded)
var _in_the_way := {}           # building bodies to fade, as a set
var _shown: Array[Node3D] = []  # nothing may hide these buildings
var _look_in := 0.0             # seconds until the next look for them
var _probe := CapsuleShape3D.new()


## Buildings currently see-through enough that the hand reaches through them.
func rids() -> Array[RID]:
	var found: Array[RID] = []
	for body in _fade:
		if _fade[body] > PROPS_GO and is_instance_valid(body):
			found.append(body.get_rid())
	return found


## Whatever hides `building` goes nearly away, however far it is, until this is called with
## null (the end of the district).
func look_through_to(building: Node3D) -> void:
	_shown.clear()
	if building:
		_shown.append(building)


## The same for several, none of which goes away for another.
func look_through_to_all(buildings: Array[Node3D]) -> void:
	_shown = buildings.duplicate()


## What stands in the way of the view: three shape queries, so a few times a second.
func _find_blockers() -> void:
	# Fade what hides the centre of the view, and anything the camera is in or
	# brushing against. Never fade the building the hand is on: the hand always
	# sits in front of what it points at, and later it will work with buildings.
	# Nor the building the view is centred on (the pivot is on its roof or at its
	# foot): that is what the player is looking at, not something in the way.
	var wanted := _in_the_way
	wanted.clear()
	for shown in _shown:
		var size := BuildingBox.size_of(shown)
		for way: float in [-0.4, 0.0, 0.4]:
			for body in bodies_between(rig.camera.global_position,
					shown.to_global(Vector3(size.x * way, -size.y * 0.3, -size.z / 2.0)), S.fade_radius):
				if BuildingBox.building_of(body) not in _shown:
					wanted[body] = true
					if not _fade.has(body):
						_fade[body] = 0.0
	if not _shown.is_empty():
		return
	var cam := rig.camera.global_position
	var to_pivot := rig.pivot - cam
	var end := cam + to_pivot * maxf(0.0, 1.0 - SHORT / maxf(to_pivot.length(), 0.01))
	for body in bodies_between(cam, end, S.fade_radius):
		# A building far from the camera is not "in the way" however the tube
		# crosses it; fading it only looks like a random glitch.
		if body.global_position.distance_to(cam) <= S.fade_max_distance:
			wanted[body] = true
	for body in bodies_between(cam, cam + Vector3.UP * 0.1, S.fade_near_camera):
		wanted[body] = true
	wanted.erase(rig.hand.pointed_part)
	for body in bodies_between(rig.pivot, rig.pivot + Vector3.UP * 0.1, S.fade_keep_radius):
		wanted.erase(body)
	for body in bodies_between(cam, cam + Vector3.UP * 0.1, 0.1):
		wanted[body] = true   # except when the camera is in it
	var inspector: Node3D = rig.hand.reach.near_inspector()
	if inspector:
		for body in bodies_between(cam, inspector.global_position + Vector3.UP * 1.5, 0.3):
			wanted[body] = true
	for body in wanted:
		if not _fade.has(body):
			_fade[body] = 0.0


## Once a picture, with the camera where it will be.
func look(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = S.fade_look_every
		_find_blockers()
	var clearest := float(rig.target_pivot.distance_squared_to(rig.sharp_at) < 1.0)
	for body in _fade:
		clearest = maxf(clearest, _fade[body])
	ArtStyle.look_past(clearest * rig.camera.global_position.distance_to(rig.pivot))
	if _fade.is_empty():
		return
	var w := 1.0 - exp(-S.fade_speed * delta)
	for body in _fade.keys():
		if not is_instance_valid(body):
			_fade.erase(body)
			continue
		var goal: float = 1.0 if _in_the_way.has(body) else 0.0
		var before: float = _fade[body]
		_fade[body] = lerpf(before, goal, w)
		if (before > PROPS_GO) != (_fade[body] > PROPS_GO):
			seen_through.emit(BuildingBox.building_of(body), _fade[body] > PROPS_GO)
		var done: bool = goal == 0.0 and _fade[body] < 0.01
		for mesh in body.find_children("*", "MeshInstance3D", false, false):
			_set_ghost(mesh, 0.0 if done else _fade[body] * (S.fade_amount if _shown.is_empty() else S.fade_shown))
		if done:
			_fade.erase(body)


## Swap a building's material for a see-through copy (works on every renderer),
## and back to the original once it is solid again.
func _set_ghost(mesh: MeshInstance3D, amount: float) -> void:
	if amount <= 0.0:
		if mesh.has_meta("solid_material"):
			mesh.material_override = mesh.get_meta("solid_material")
			mesh.remove_meta("solid_material")
		return
	if not mesh.has_meta("solid_material"):
		mesh.set_meta("solid_material", mesh.material_override)
		mesh.material_override = ArtStyle.make_ghost(mesh.material_override)
	ArtStyle.set_ghost_alpha(mesh.material_override, 1.0 - amount)


## How many buildings would turn to glass for whoever looks from `eye` at `middle`.
func would_go(eye: Vector3, middle: Vector3) -> int:
	var keep := bodies_between(middle, middle + Vector3.UP * 0.1, S.fade_keep_radius)
	var before := bodies_between(eye, middle.move_toward(eye, SHORT), S.fade_radius)
	return before.filter(func(body: Node3D) -> bool:
		return body not in keep and body.global_position.distance_to(eye) <= S.fade_max_distance).size()


## The buildings within `radius` of the way from one place to the other.
func bodies_between(from: Vector3, to: Vector3, radius: float) -> Array:
	var length := from.distance_to(to)
	if length < 0.01:
		return []
	_probe.radius = radius
	_probe.height = length + radius * 2.0
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _probe
	params.collision_mask = GodCamera.LAYER_WORLD
	var up := (to - from) / length
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	params.transform = Transform3D(Basis(side, up, side.cross(up)), (from + to) / 2.0)
	var found := []
	for hit in rig.get_world_3d().direct_space_state.intersect_shape(params, 32):
		if BuildingBox.building_of(hit.collider):
			found.append(hit.collider)
	return found
