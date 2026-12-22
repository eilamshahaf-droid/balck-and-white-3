class_name WorldMarks
extends Control
## What a message on the desk points at in the city (the UI brief): the refused building
## in a red dashed outline and the one that would help in a dotted white one with a short
## slip, and for every inspector out a red tag over his head, his way in red dots, and
## his destination outlined with a brass tack on its roof (red push pins are Reps only).
## One Control draws them all over the city and under the paper, and draws again only
## while something moves.

const S: UiSettings = preload("res://data/ui.tres")
const HEAD := Vector3(0.0, 2.2, 0.0)
const SLIP_PADDING := Vector2(10, 7)

@export var inspectors: Inspectors
@export var districts: Districts
@export var camera: Camera3D

var _refused: Node3D
var _helper: Node3D
var _helper_lines := PackedStringArray()
var _seen := Transform3D()   # the camera when this was last drawn
var _blank := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Outline `building` as refused, and `helper` (or null) as what would help, `lines` on
## its slip.
func show_refused(building: Node3D, helper: Node3D, lines: PackedStringArray) -> void:
	_refused = building
	_helper = helper
	_helper_lines = lines
	queue_redraw()


func clear_refused() -> void:
	_refused = null
	_helper = null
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
		_draw_route(inspector)
		if is_instance_valid(inspector.building):
			_outline(inspector.building, S.red, S.mark_dash)
			_draw_tack(inspector.building)
	if is_instance_valid(_refused):
		_outline(_refused, S.red, S.mark_dash)
	if is_instance_valid(_helper):
		_outline(_helper, S.mark_helper, S.mark_helper_dash)
		_draw_slip(_helper)
	for inspector in inspectors.out:
		_draw_alert(inspector)


## A dashed line round `building` as it is seen now.
func _outline(building: Node3D, color: Color, dash: float) -> void:
	var hull := _silhouette(building)
	# Paper under the red, ink under the white, so both show on any wall.
	var shade := S.note_paper if color == S.red else S.ink
	shade.a = S.mark_under
	for i in hull.size() - 1:
		draw_line(hull[i], hull[i + 1], shade, S.mark_width + 2.0, true)
	for i in hull.size() - 1:
		draw_dashed_line(hull[i], hull[i + 1], color, S.mark_width, dash)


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


## Dots along the streets from the door back to the inspector, so they stand still while
## he walks over them.
func _draw_route(inspector: Inspector) -> void:
	var way := inspector.route_left()
	if way.is_empty():
		return
	var from := way[-1]
	for i in range(way.size() - 2, -2, -1):
		var to := way[i] if i >= 0 else inspector.global_position
		if not camera.is_position_behind(from) and not camera.is_position_behind(to):
			draw_dashed_line(camera.unproject_position(from), camera.unproject_position(to), S.red,
					S.route_dot, S.route_dot * 1.4)
		from = to


func _draw_tack(building: Node3D) -> void:
	var roof := building.global_position + Vector3.UP * BuildingBox.size_of(building).y / 2.0
	if camera.is_position_behind(roof):
		return
	var at := camera.unproject_position(roof)
	draw_texture_rect(S.target_texture,
			Rect2(at - Vector2(S.target_size.x / 2.0, S.target_size.y), S.target_size), false)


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


## What the helper would need, on a paper slip under it.
func _draw_slip(building: Node3D) -> void:
	var hull := _silhouette(building)
	if hull.is_empty() or _helper_lines.is_empty():
		return
	var low := hull[0]
	for p in hull:
		low = p if p.y > low.y else low
	var font := get_theme_font(&"font", &"Label")
	var px := get_theme_font_size(&"font_size", &"SlipText")
	var width := 0.0
	for line in _helper_lines:
		width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var line_height := font.get_height(px)
	var paper := Vector2(width, line_height * _helper_lines.size()) + SLIP_PADDING * 2.0
	var at := (low + Vector2(-paper.x / 2.0, 6.0)).clamp(Vector2.ZERO, size - paper)
	draw_rect(Rect2(at + Vector2(2, 3), paper), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(at, paper), S.note_paper)
	for i in _helper_lines.size():
		draw_string(font, at + SLIP_PADDING + Vector2(0.0, line_height * i + font.get_ascent(px)),
				_helper_lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, S.ink)
