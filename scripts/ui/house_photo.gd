class_name HousePhoto
extends SubViewport
## A live picture of one house of the city, for whoever can't see it from where they are: on the planner's mat
## (LastPhoto) and among City Hall's cards (NoSlip).

const S: DollhouseSettings = preload("res://data/dollhouse.tres")
const UI: UiSettings = preload("res://data/ui.tres")

var _camera := Camera3D.new()


## `room` is how large it is on the screen.
func _init(room: Vector2) -> void:
	size = Vector2i(room * S.last_sharp)
	render_target_update_mode = UPDATE_DISABLED
	positional_shadow_atlas_size = 0
	_camera.cull_mask &= ~ArtStyle.SCREEN_LAYER   # the blur over the player's own view is no business of this one
	_camera.fov = S.last_fov
	add_child(_camera)


## Take `building` from the side the player last looked from, if it can be seen from there; or from its street,
## where its sign hangs (`front`).
func aim(building: Node3D, rig: GodCamera, front := false) -> void:
	var tall := BuildingBox.size_of(building)
	var spots: Array[Vector3] = [building.to_global(Vector3(0.0, tall.y / 2.0, 0.0)),
			building.to_global(Vector3(0.0, 0.0, -tall.z / 2.0 - 0.5))]
	var first := atan2(-building.global_basis.z.x, -building.global_basis.z.z) + S.front_turned if front else rig.yaw
	var yaws: Array[float] = []
	for k in S.last_turns:
		yaws.append(first + TAU * k / S.last_turns)
	var away := tall.length() * S.last_away
	var view := rig.best_view(spots, building.global_position, away, yaws, [deg_to_rad(S.last_pitch)])
	var back := Vector3(sin(view.x) * cos(view.y), sin(view.y), cos(view.x) * cos(view.y))
	_camera.look_at_from_position(building.global_position + back * away, building.global_position)


## Take a place in the city as somebody sees it who is flown there.
func look(sight: Sight, rig: GodCamera) -> void:
	var view := sight.view(rig)
	var at := sight.global_position
	_camera.fov = rig.camera.fov
	var back := Vector3(sin(view.x) * cos(view.y), sin(view.y), cos(view.x) * cos(view.y))
	_camera.look_at_from_position(at + back * sight.away, at)


## Whether `spot` is in the picture, no farther than `reach` metres, with nothing before it.
func shows(spot: Vector3, reach: float) -> bool:
	return _camera.global_position.distance_to(spot) < reach and not _camera.is_position_behind(spot) \
			and Rect2(Vector2.ZERO, size).has_point(_camera.unproject_position(spot)) \
			and _camera.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			spot, _camera.global_position, 1)).is_empty()


## Draw it over `picture`, with the bar round `building` as in the city, full to `share`.
func draw_on(on: CanvasItem, picture: Rect2, building: Node3D, share: float) -> void:
	on.draw_texture_rect(get_texture(), picture, false)
	var line := HouseLine.of(_camera, building)
	if not line.is_empty():
		for k in line.points.size():
			line.points[k] = picture.position + line.points[k] / S.last_sharp
		line.draw(on, UI.note_paper, UI.join_line * 0.6, UI.line_thin)
		line.draw(on, UI.freedom, UI.join_line * 0.4, UI.line_thin, share)
	on.draw_rect(picture, UI.ink, false, 1.5)
