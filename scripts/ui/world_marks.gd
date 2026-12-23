class_name WorldMarks
extends Control
## What a message on the desk points at in the city (the UI brief): the refused building
## in a red dashed outline, and for every inspector out a red tag over his head and a named brass tack on the roof
## he is after (red push pins are Reps only; his way there is InspectorTrails).
## One Control draws them all over the city and under the paper, and draws again only
## while something moves.

const S: UiSettings = preload("res://data/ui.tres")
const HEAD := Vector3(0.0, 2.2, 0.0)

@export var inspectors: Inspectors
@export var districts: Districts
@export var camera: Camera3D

var _refused: Node3D
var _seen := Transform3D()   # the camera when this was last drawn
var _blank := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Outline `building` as refused.
func show_refused(building: Node3D) -> void:
	_refused = building
	queue_redraw()


func clear_refused() -> void:
	_refused = null
	queue_redraw()


func _process(_delta: float) -> void:
	var busy := not inspectors.out.is_empty()
	if busy or not _blank and camera.global_transform != _seen or not busy and _refused == null \
			and not _blank:
		queue_redraw()


func _draw() -> void:
	_seen = camera.global_transform
	_blank = inspectors.out.is_empty() and _refused == null
	for inspector in inspectors.out:
		if is_instance_valid(inspector.building):
			_draw_tack(inspector.building)
	if is_instance_valid(_refused):
		_outline(_refused)
	for inspector in inspectors.out:
		_draw_alert(inspector)


## A dashed line round `building` as it is seen now.
func _outline(building: Node3D) -> void:
	var hull := _silhouette(building)
	var shade := Color(S.note_paper, S.mark_under)   # so it shows on a red wall too
	for i in hull.size() - 1:
		draw_line(hull[i], hull[i + 1], shade, S.mark_width + 2.0, true)
	for i in hull.size() - 1:
		draw_dashed_line(hull[i], hull[i + 1], S.red, S.mark_width, S.mark_dash)


## Where the outline of `building` lies on screen; empty when it can't be seen.
func bounds_of(building: Node3D) -> Rect2:
	var hull := _silhouette(building)
	if hull.is_empty():
		return Rect2()
	var box := Rect2(hull[0], Vector2.ZERO)
	for p in hull:
		box = box.expand(p)
	return box


## The outline of `building`'s box on screen, a little off its walls; the first point
## again at the end. Empty when part of it is behind the camera.
func _silhouette(building: Node3D) -> PackedVector2Array:
	var half := BuildingBox.size_of(building) / 2.0
	var corners := PackedVector2Array()
	for x: float in [-half.x, half.x]:
		for y: float in [-half.y, half.y]:
			for z: float in [-half.z, half.z]:
				var corner := building.global_transform * Vector3(x, y, z)
				if camera.is_position_behind(corner):
					return PackedVector2Array()
				corners.append(camera.unproject_position(corner))
	var hull := Geometry2D.convex_hull(corners)
	hull.remove_at(hull.size() - 1)
	var grown := Geometry2D.offset_polygon(hull, S.mark_margin, Geometry2D.JOIN_MITER)
	if grown.is_empty():
		return PackedVector2Array()
	var out: PackedVector2Array = grown[0]
	out.append(out[0])
	return out


func _draw_tack(building: Node3D) -> void:
	# At the end of the roof farther right on screen: its middle is for picket signs.
	var half := BuildingBox.size_of(building) / 2.0
	var at := Vector2(-INF, 0.0)
	for side: float in [-1.0, 1.0]:
		var end := building.global_transform * Vector3(half.x * side * 0.85, half.y, 0.0)
		if camera.is_position_behind(end):
			return
		var seen := camera.unproject_position(end)
		if seen.x > at.x:
			at = seen
	draw_texture_rect(S.target_texture,
			Rect2(at - Vector2(S.target_size.x / 2.0, S.target_size.y), S.target_size), false)
	var body := get_theme_font(&"font", &"Label")
	var wide := body.get_string_size(S.target_note, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 16.0
	var scrap := Rect2(at + Vector2(S.target_size.x / 2.0, -S.target_size.y), Vector2(wide, S.scrap_height))
	draw_rect(scrap, S.tape_color)
	draw_string(body, scrap.position + Vector2(8.0, 17.0), S.target_note, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)


## The red tag on a string over the inspector; at the screen's edge when he is off it.
func _draw_alert(inspector: Inspector) -> void:
	var head := inspector.global_position + HEAD
	var at := camera.unproject_position(head)
	if camera.is_position_behind(head):
		at = Vector2(size.x - at.x, size.y)
	var mid := at - Vector2(0.0, S.alert_above + S.alert_size.y / 2.0)
	var edge := Vector2.ONE * S.alert_edge
	var kept := mid.clamp(edge, size - edge)
	if kept == mid:
		draw_line(at, mid, S.red, 2.0, true)
	var half := S.alert_size / 2.0
	# A luggage tag: a rectangle with its top corners cut.
	var cut := half.x * 0.55
	var shape := PackedVector2Array([Vector2(-half.x, half.y), Vector2(-half.x, -half.y + cut),
			Vector2(-half.x + cut, -half.y), Vector2(half.x - cut, -half.y),
			Vector2(half.x, -half.y + cut), half])
	draw_set_transform(kept)
	draw_colored_polygon(shape, S.red)
	shape.append(shape[0])
	draw_polyline(shape, S.note_paper, 2.0, true)
	draw_set_transform(Vector2.ZERO)
	var font := get_theme_font(&"font", &"Number")
	var width := font.get_string_size("!", HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	draw_string(font, kept + Vector2(-width / 2.0, 12.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 30,
			S.note_paper)
