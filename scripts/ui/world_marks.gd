class_name WorldMarks
extends Control
## What a message on the desk points at in the city (the UI brief): the house of yours under
## the hand in a yellow line, or the one the Rep or Fixer in the hand would go to, the refused building
## in a red dashed outline, and for every inspector out a sign over his head, a white ring on
## the ground round him and a named brass tack on the roof he is after (red push pins are Reps
## only; his way there is InspectorTrails). The sign is a handle: the hand on it lifts him. The
## clerk who appeals has one too, with his own hat and suitcase. One who passes for a neighbour has nothing of all that
## until he stands at the door: only, under the hand, his name, and that is typed.
## One Control draws them all over the city and under the paper, and draws again only
## while something moves.

const S: UiSettings = preload("res://data/ui.tres")
const HEAD := Vector3(0.0, 2.2, 0.0)

@export var inspectors: Inspectors
@export var districts: Districts
@export var camera: Camera3D
@export var hand: GodHand
@export var population: Population
@export var frame: DeskFrame
@export var appeals: Appeals

var _refused: Node3D
var _under: Node3D           # the house of yours under the hand, or where who is in it would go
var _timer := 0.0
var _seen := Transform3D()   # the camera when this was last drawn
var _blank := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.handle_at = _inspector_at
	hand.papers.append(_far_inspector_at)


## Outline `building` as refused.
func show_refused(building: Node3D) -> void:
	_refused = building
	queue_redraw()


func clear_refused() -> void:
	_refused = null
	queue_redraw()


func _process(delta: float) -> void:
	_timer -= delta
	var held := hand.held as Citizen
	var under := _under
	if held == null or held.resident == null:
		under = hand.pointed_part if hand.pointed_part and districts.plans(districts.index_of(hand.pointed_part)) else null
	elif _timer <= 0.0:
		_timer = S.refresh
		under = population.work_near(held.resident, held.global_position)
	if under != _under:
		_under = under
		queue_redraw()
	var busy := not inspectors.out.is_empty() or appeals.clerk != null
	if busy or not _blank and camera.global_transform != _seen or not busy and _refused == null \
			and _under == null and not _blank:
		queue_redraw()


func _draw() -> void:
	_seen = camera.global_transform
	_blank = inspectors.out.is_empty() and appeals.clerk == null and _refused == null and _under == null
	if is_instance_valid(_under) and _under != _refused:
		var hull := _silhouette(_under)
		if not hull.is_empty():
			draw_polyline(hull, S.ink, S.mark_width + 4.0, true)
			draw_polyline(hull, S.yellow, S.mark_width, true)
	for inspector in inspectors.out:
		if is_instance_valid(inspector.building) and not inspector.is_hiding():
			_draw_tack(inspector.building)
	if is_instance_valid(_refused):
		_outline(_refused)
	for inspector in inspectors.out:
		if not inspector.is_hiding():
			_draw_alert(inspector)
		elif hand.hovered == inspector and inspector.is_walking():
			_draw_name(inspector)
	if appeals.clerk and _sign_of(appeals.clerk).has_area():   # out of sight the label on the ribbon says where
		_draw_alert(appeals.clerk)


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
	if not get_rect().has_point(at):
		return
	draw_texture_rect(S.target_texture,
			Rect2(at - Vector2(S.target_size.x / 2.0, S.target_size.y), S.target_size), false)
	if frame.has_label(building):
		return
	var body := get_theme_font(&"font", &"Label")
	var wide := body.get_string_size(S.target_note, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 16.0
	var scrap := frame.inside(Rect2(at + Vector2(S.target_size.x / 2.0, -S.target_size.y),
			Vector2(wide, S.scrap_height)), at)
	draw_rect(scrap, S.tape_color)
	draw_string(body, scrap.position + Vector2(8.0, 17.0), S.target_note, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)


## The inspector whose sign is at `at` on screen, or null.
func _inspector_at(at: Vector2) -> Node3D:
	for inspector in inspectors.out:
		if not inspector.is_hiding() and _has_sign_at(inspector, at):
			return inspector
	return appeals.clerk if appeals.clerk and _has_sign_at(appeals.clerk, at) else null


func _has_sign_at(inspector: Inspector, at: Vector2) -> bool:
	var r := _sign_of(inspector)
	return r.has_area() and Rect2(r.position, S.alert_grab).has_point(at)


## The inspector out of sight whose sign at the edge of the screen is at `at`, or null.
func _far_inspector_at(at: Vector2) -> Node3D:
	for inspector in inspectors.out:
		if not inspector.is_hiding() and not _sign_of(inspector).has_area() and _edge_sign_of(inspector).has_point(at):
			return inspector
	return null


## Where the sign of an inspector out of sight is: at the edge, on his side.
func _edge_sign_of(inspector: Inspector) -> Rect2:
	var head := inspector.global_position + HEAD
	var at := camera.unproject_position(head)
	if camera.is_position_behind(head):
		at = Vector2(size.x - at.x, size.y)
	var edge := S.alert_size / 2.0 + Vector2.ONE * S.alert_edge
	return Rect2(at.clamp(edge, size - edge) - S.alert_size / 2.0, S.alert_size)


## Where the sign over `inspector` stands on screen; empty when he is off it.
func _sign_of(inspector: Inspector) -> Rect2:
	var head := inspector.global_position + HEAD
	if camera.is_position_behind(head):
		return Rect2()
	var foot := camera.unproject_position(head) - Vector2(0.0, S.alert_above)
	return Rect2(foot - Vector2(S.alert_size.x / 2.0, S.alert_size.y), S.alert_size) \
			if get_rect().has_point(foot) else Rect2()


## On tape over his head, in type.
func _draw_name(inspector: Inspector) -> void:
	var font := get_theme_font(&"font", &"Number")
	var wide := font.get_string_size(inspector.I.disguise_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 20.0
	var head := camera.unproject_position(inspector.global_position + HEAD)
	var tape := Rect2(head - Vector2(wide / 2.0, S.alert_above + S.scrap_height), Vector2(wide, S.scrap_height + 4.0))
	draw_line(Vector2(head.x, tape.end.y), head, Color.WHITE, 3.0)
	Ink.paper(self, tape, S.tape_color, S.ink)
	draw_string(font, tape.position + Vector2(10.0, 19.0), inspector.I.disguise_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)


## The sign over the inspector and the ring round him; when he is off the screen only the
## sign, at its edge. In the hand he needs none.
func _draw_alert(inspector: Inspector) -> void:
	if hand.held == inspector:
		return
	var r := _sign_of(inspector)
	if r.has_area():
		var feet := camera.unproject_position(inspector.global_position)
		draw_set_transform(feet, 0.0, Vector2(1.0, maxf(absf(camera.global_basis.z.y), 0.2)))
		draw_arc(Vector2.ZERO, S.alert_ring, 0.0, TAU, 40, Color(S.ink, 0.45), S.alert_ring_width + 2.0, true)
		draw_arc(Vector2.ZERO, S.alert_ring, 0.0, TAU, 40, Color.WHITE, S.alert_ring_width, true)
		draw_set_transform(Vector2.ZERO)
	else:
		r = _edge_sign_of(inspector)
	if hand.hovered == inspector or _far_inspector_at(get_local_mouse_position()) == inspector:
		draw_rect(Rect2(r.position, S.alert_grab).grow(4.0), S.yellow)
	draw_texture_rect(S.clerk_texture if inspector == appeals.clerk else S.alert_texture, r, false)
