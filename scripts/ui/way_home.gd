class_name WayHome
extends Control
## The way back to town: when no building of it is on the screen a kraft tag at the edge says
## where the headquarters is, and a click on it flies there. The house that waits to be planned (PlanEdge) comes first.

const S: UiSettings = preload("res://data/ui.tres")

@export var districts: Districts
@export var camera: Camera3D
@export var hand: GodHand
@export var frame: DeskFrame
@export var appeal: AppealLabel
@export var plan: PlanEdge

var _timer := 0.0
var _seen := Transform3D()

@onready var _face: Font = get_theme_font(&"font", &"Label")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	hand.papers.append(func(at: Vector2) -> Node3D:
		return _home() if visible and _rect().has_point(at) else null)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = S.home_refresh
		visible = not districts.buildings.is_empty() and not appeal.is_far() and not plan.is_up() and districts.buildings.all(_is_out) \
				and not frame.is_on_man(_rect())
		queue_redraw()
	elif visible and camera.global_transform != _seen:
		queue_redraw()


func _is_out(building: Node3D) -> bool:
	return EdgeLabel.is_out(camera, building.global_position)


func _home() -> Node3D:
	return districts.buildings[districts.headquarters]


func _words() -> String:
	return districts.numbered_name(districts.headquarters)


func _rect() -> Rect2:
	var wide := _face.get_string_size(_words(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x
	return EdgeLabel.place(camera, frame, Vector2(wide + S.home_room, S.cuff_height), _home().global_position)


func _draw() -> void:
	_seen = camera.global_transform
	var r := _rect()
	var under := r.has_point(get_local_mouse_position())
	draw_style_box(get_theme_stylebox(&"normal", &"TagLabel"), r)
	if under:
		draw_rect(r.grow(3.0), S.yellow, false, 4.0)
	var hole := Vector2(r.position.x + S.cuff_hole_inset, r.get_center().y)
	draw_circle(hole, S.cuff_eyelet, S.kraft_edge.lightened(0.35), true, -1.0, true)
	draw_circle(hole, S.cuff_eyelet * 0.45, S.ink, true, -1.0, true)
	draw_string(_face, Vector2(hole.x + 22.0, r.get_center().y + 6.0), _words(), HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, 18, S.ink)
	EdgeLabel.draw_arrow(self, camera, Vector2(r.end.x - 28.0, r.get_center().y), _home().global_position, S.ink)
