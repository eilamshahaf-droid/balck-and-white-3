class_name EdgeLabel
## A label about something out of sight, at the edge of the screen it lies beyond: where it
## goes, and the small arrow on it. City Hall's appeal (AppealLabel) and the way back to town
## (WayHome) use it; only one of them shows at a time.

const S: UiSettings = preload("res://data/ui.tres")


## Is `point` in the world off the screen.
static func is_out(camera: Camera3D, point: Vector3) -> bool:
	return camera.is_position_behind(point) \
			or not camera.get_viewport().get_visible_rect().has_point(camera.unproject_position(point))


## Which way `point` lies from the middle of the screen.
static func way_to(camera: Camera3D, point: Vector3) -> Vector2:
	var at := camera.unproject_position(point) - camera.get_viewport().get_visible_rect().size / 2.0
	return (-at if camera.is_position_behind(point) else at).normalized()


## The place of a label of `size` about `point`: as far that way as the desk's papers let it.
static func place(camera: Camera3D, frame: DeskFrame, size: Vector2, point: Vector3) -> Rect2:
	var screen := camera.get_viewport().get_visible_rect().size
	var way := way_to(camera, point)
	var room := screen / 2.0 - size / 2.0
	var far := minf(room.x / maxf(absf(way.x), 0.001), room.y / maxf(absf(way.y), 0.001))
	var r := Rect2(screen / 2.0 + way * far - size / 2.0, size)
	r.position.y = clampf(r.position.y, S.edge_head, screen.y - S.edge_foot - size.y)
	r = frame.inside(r, -Vector2.ONE * screen.length())
	var slip := frame.mission.get_global_rect()
	if frame.mission.visible and r.intersects(slip):   # the slip says what to do about it
		r.position.y = slip.end.y + S.frame_gap
	return r


## The arrow in the round place `at`, toward `point`.
static func draw_arrow(on: CanvasItem, camera: Camera3D, at: Vector2, point: Vector3, color: Color) -> void:
	var turn := Transform2D(way_to(camera, point).angle(), at)
	var arrow := S.edge_arrow
	on.draw_line(turn * Vector2(-arrow, 0.0), turn * Vector2(arrow * 0.3, 0.0), color, 4.0, true)
	on.draw_colored_polygon(turn * PackedVector2Array([Vector2(arrow, 0.0), Vector2(0.0, -arrow * 0.65),
			Vector2(0.0, arrow * 0.65)]), color)
