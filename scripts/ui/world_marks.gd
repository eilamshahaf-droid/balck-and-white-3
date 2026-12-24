class_name WorldMarks
extends Control
## What a message on the desk points at in the city (the UI brief): the house of yours under
## the hand in a yellow line, or the one that who hangs from it will walk to (WayAhead), the refused building
## in a red dashed outline, and a named brass tack on the roof every inspector is after (red push
## pins are Reps only; his way there is InspectorTrails, the sign over him InspectorSigns).
## One Control draws them all over the city and under the paper, and draws again only
## while something moves.

const S: UiSettings = preload("res://data/ui.tres")

@export var inspectors: Inspectors
@export var districts: Districts
@export var camera: Camera3D
@export var hand: GodHand
@export var way: WayAhead

## The house a paper on the desk is about while the hand is on it.
var shown: Node3D

var _refused: Node3D
var _under: Node3D           # the house of yours under the hand, or where who is in it would go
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
	var held := hand.held as Citizen
	var under := _under
	under = null
	if held == null or held.resident == null:
		under = hand.pointed_part if hand.pointed_part and districts.plans(districts.index_of(hand.pointed_part)) else null
	if shown:
		under = shown
	if way.to:
		under = way.to
	if under != _under:
		_under = under
		queue_redraw()
	var busy := not inspectors.out.is_empty()
	if busy or not _blank and camera.global_transform != _seen or not busy and _refused == null \
			and _under == null and not _blank:
		queue_redraw()


func _draw() -> void:
	_seen = camera.global_transform
	_blank = inspectors.out.is_empty() and _refused == null and _under == null
	if is_instance_valid(_under) and _under != _refused:
		var hull := outline_of(_under)
		if not hull.is_empty():
			draw_polyline(hull, S.ink, S.mark_width + 4.0, true)
			draw_polyline(hull, S.yellow, S.mark_width, true)
	for inspector in inspectors.out:
		if is_instance_valid(inspector.building) and not inspector.is_hiding():
			_draw_tack(inspector.building)
	if is_instance_valid(_refused):
		_outline(_refused)


## A dashed line round `building` as it is seen now.
func _outline(building: Node3D) -> void:
	var hull := outline_of(building)
	var shade := Color(S.note_paper, S.mark_under)   # so it shows on a red wall too
	for i in hull.size() - 1:
		draw_line(hull[i], hull[i + 1], shade, S.mark_width + 2.0, true)
	for i in hull.size() - 1:
		draw_dashed_line(hull[i], hull[i + 1], S.red, S.mark_width, S.mark_dash)


## Where the outline of `building` lies on screen; empty when it can't be seen.
func bounds_of(building: Node3D) -> Rect2:
	var hull := outline_of(building)
	if hull.is_empty():
		return Rect2()
	var box := Rect2(hull[0], Vector2.ZERO)
	for p in hull:
		box = box.expand(p)
	return box


## What the roof of `building` takes of the screen; empty when part of it is behind the camera.
func roof_of(building: Node3D) -> Rect2:
	var half := BuildingBox.size_of(building) / 2.0
	var box := Rect2()
	for corner: Vector3 in [Vector3(-half.x, half.y, -half.z), Vector3(half.x, half.y, -half.z), half, Vector3(-half.x, half.y, half.z)]:
		var there := building.global_transform * corner
		if camera.is_position_behind(there):
			return Rect2()
		var at := camera.unproject_position(there)
		box = Rect2(at, Vector2.ZERO) if box == Rect2() else box.expand(at)
	return box


## The outline of `building`'s box on screen, a little off its walls; the first point
## again at the end. Empty when part of it is behind the camera.
func outline_of(building: Node3D) -> PackedVector2Array:
	return outline_from(camera, building)


## The same in the picture of the camera `from`.
static func outline_from(from: Camera3D, building: Node3D) -> PackedVector2Array:
	var half := BuildingBox.size_of(building) / 2.0
	var corners := PackedVector2Array()
	for x: float in [-half.x, half.x]:
		for y: float in [-half.y, half.y]:
			for z: float in [-half.z, half.z]:
				var corner := building.global_transform * Vector3(x, y, z)
				if from.is_position_behind(corner):
					return PackedVector2Array()
				corners.append(from.unproject_position(corner))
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
	if not get_rect().has_point(at):
		return
	draw_texture_rect(S.target_texture,
			Rect2(at - Vector2(S.target_size.x / 2.0, S.target_size.y), S.target_size), false)
