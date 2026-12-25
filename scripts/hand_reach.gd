class_name HandReach
extends RefCounted
## What the god's hand (GodHand) can get hold of: what the mouse is on, and who or what is near enough to it.

const S: HandSettings = preload("res://data/hand_settings.tres")

var _hand: GodHand
var _query := PhysicsShapeQueryParameters3D.new()


func _init(hand: GodHand) -> void:
	_hand = hand
	# The pick only looks at what is near the hand; the physics engine already knows where everything is.
	_query.shape = SphereShape3D.new()
	_query.collision_mask = GodHand.LAYER_CITIZENS | GodHand.LAYER_PROPS


## What the hand is reaching for. One rule for everything grabbable, with no
## per-object code: the whole drawn hand is the grab area, and each object
## counts by its real size on screen, so a big tree is as easy to catch as it
## looks and a far-away person still gets a fair margin. An inspector goes before whatever
## else is there.
func pick(hit: Dictionary) -> Node3D:
	var camera := _hand.get_viewport().get_camera_3d()
	var mouse := _hand.get_viewport().get_mouse_position()
	var under: Node3D = hit.collider if hit and is_grabbable(hit.collider) else null
	if under and (under is Inspector or _hand.inspectors.out.is_empty()):
		return under
	var reach := maxf(S.pick_assist_px, screen_radius(camera, _hand.global_position, S.hand_scale)) * S.grab_reach
	var px_per_m := screen_radius(camera, _hand.global_position, 1.0)
	var best: Node3D = null
	var best_score := reach
	# Only things near the hand in the world can be under it on screen.
	(_query.shape as SphereShape3D).radius = reach / maxf(px_per_m, 0.01) * 2.0 + 2.0
	_query.transform = Transform3D(Basis.IDENTITY, _hand.global_position)
	var seen := {}
	for near in _hand.get_world_3d().direct_space_state.intersect_shape(_query, 64):
		var obj: Node3D = near.collider
		if seen.has(obj) or not is_grabbable(obj) or under and not obj is Inspector:
			continue
		seen[obj] = true
		var bounds := _bounds_of(obj)
		var center: Vector3 = obj.global_transform * bounds.position
		var radius: float = bounds.size.x
		if camera.is_position_behind(center):
			continue
		var large := screen_radius(camera, center, radius)
		if large < S.least_pick_px and not obj is Inspector:
			continue   # from high up a press beside a taxi means the city
		# Size helps only up to the hand's own reach, so a big tree crown can't
		# swallow the people standing under it.
		var score := camera.unproject_position(center).distance_to(mouse) - minf(large, reach)
		if score < reach and obj is Inspector:
			score -= reach * 4.0   # before taxis and passers-by
		if score < best_score:
			best = obj
			best_score = score
	if best:
		var query := PhysicsRayQueryParameters3D.create(camera.global_position, aim_point(best), GodHand.LAYER_WORLD)
		query.exclude = _hand.rig.glass.rids()
		if _hand.get_world_3d().direct_space_state.intersect_ray(query):
			return under  # hidden behind a building
	return best if best else under


## The inspector the hand is within `reach` pixels of, or null. The camera makes what hides
## him glass.
func near_inspector(reach: float = S.glass_reach_px) -> Node3D:
	var camera := _hand.get_viewport().get_camera_3d()
	var mouse := _hand.get_viewport().get_mouse_position()
	var best: Node3D = null
	var best_d := reach
	for inspector in _hand.inspectors.out:
		var at := inspector.global_position + Vector3.UP
		var d := camera.unproject_position(at).distance_to(mouse)
		if inspector != _hand.held and not inspector.is_riding() and not camera.is_position_behind(at) and d < best_d:
			best = inspector
			best_d = d
	return best


## Whoever may be lifted (an inspector, a Rep, the Fixer) and is nearest to the hand on the screen,
## near enough for a press to take him, or null. City Hall's men go before the player's own, who
## don't count behind a paper (`only_theirs`). One who passes for a neighbour counts while he walks (his name
## lies over him then): a press on him must not take one of the player's own who stands farther off.
func near_man(only_theirs := false, reach := S.near_miss_px) -> Node3D:
	var camera := _hand.get_viewport().get_camera_3d()
	var mouse := _hand.get_viewport().get_mouse_position()
	var best: Node3D = null
	var least := reach + S.own_behind_px
	for body: Node3D in _hand.inspectors.out + (_hand.population.liftable() if not only_theirs else []):
		var at := body.global_position + Vector3.UP
		var far := camera.unproject_position(at).distance_to(mouse)
		var inspector := body as Inspector
		if far >= reach or inspector and inspector.is_riding():
			continue
		if inspector == null:
			far += S.own_behind_px
		if far < least and not camera.is_position_behind(at) and not (inspector and inspector.is_hiding() and not inspector.is_walking()):
			best = body
			least = far
	return best


## An object's grab sphere, measured once from its meshes: position = centre in
## the object's own space, size.x = radius.
func _bounds_of(obj: Node3D) -> AABB:
	if obj.has_meta("pick_bounds"):
		return obj.get_meta("pick_bounds")
	var into_obj := obj.global_transform.affine_inverse()
	var box := AABB()
	var first := true
	for mesh in obj.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (into_obj * mesh.global_transform) * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var bounds := AABB(box.get_center(), Vector3.ONE * box.size.length() * 0.3)
	obj.set_meta("pick_bounds", bounds)
	return bounds


## `world_radius` metres at `at`, in pixels.
func screen_radius(camera: Camera3D, at: Vector3, world_radius: float) -> float:
	if camera.is_position_behind(at):
		return 0.0
	var edge := at + camera.global_transform.basis.x * world_radius
	return camera.unproject_position(edge).distance_to(camera.unproject_position(at))


## Where the hand leans to for `obj`.
func aim_point(obj: Node3D) -> Vector3:
	return obj.global_transform * _bounds_of(obj).position


func is_grabbable(obj: Object) -> bool:
	return obj != null and obj is Node and obj.is_in_group("god_grabbable")


## What the mouse is on, or a place `beside` it: whatever stands there that isn't in the hand.
func ray(mask := 0xFFFFFFFF, through_faded := true, beside := Vector2.ZERO) -> Dictionary:
	var camera := _hand.get_viewport().get_camera_3d()
	if not camera:
		return {}
	var mouse := _hand.get_viewport().get_mouse_position() + beside
	var from := camera.project_ray_origin(mouse)
	var query := PhysicsRayQueryParameters3D.create(from, from + camera.project_ray_normal(mouse) * GodHand.RAY_LENGTH, mask)
	# See-through buildings don't block the hand.
	var exclude: Array[RID] = []
	if through_faded:
		exclude = _hand.rig.glass.rids()
	if _hand.held is CollisionObject3D:
		exclude.append(_hand.held.get_rid())
	query.exclude = exclude
	return _hand.get_world_3d().direct_space_state.intersect_ray(query)
