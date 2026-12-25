class_name PlanEdge
extends Control
## "PLAN US" at the edge of the screen: the house to plan next, once it has waited out of sight for a
## while. A click flies there. City Hall's appeal and the Fixer's pins come first (EdgeLabel).

const S: UiSettings = preload("res://data/ui.tres")

@export var districts: Districts
@export var economy: Economy
@export var camera: Camera3D
@export var hand: GodHand
@export var frame: DeskFrame
@export var appeal: AppealLabel
@export var cases: KeyCases

var _timer := 0.0
var _house := -1   # the one to plan next, while it is out of sight
var _out_for := 0.0
var _seen := Transform3D()
var _lit := false

@onready var _font: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	hand.papers.append(func(at: Vector2) -> Node3D:
		return districts.buildings[_house] if is_up() and _rect().has_point(at) else null)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = S.home_refresh
		_look(S.home_refresh)
	if not visible:
		return
	var lit := _rect().has_point(get_local_mouse_position())
	if lit != _lit or camera.global_transform != _seen:
		_lit = lit
		queue_redraw()


## Does the sign stand there now.
func is_up() -> bool:
	return visible and _house >= 0


func _look(passed: float) -> void:
	var next := economy.next_to_plan() if economy.in_city else -1
	var out := next >= 0 and not cases.is_in_sight(districts.buildings[next]) \
			and not frame.flags.is_seen(districts.buildings[next])
	if not out or next != _house:
		_out_for = 0.0
	_house = next if out else -1
	_out_for += passed
	visible = out and _out_for >= S.plan_edge_after and hand.held == null and not frame.is_open() \
			and not appeal.is_far() and not cases.has_edges() and not frame.is_quiet(districts.buildings[next])
	queue_redraw()


func _rect() -> Rect2:
	return EdgeLabel.place(camera, frame, S.plan_edge_size, districts.buildings[_house].global_position)


func _draw() -> void:
	if not is_up():
		return
	_seen = camera.global_transform
	var r := Ink.button(self, _rect(), S.yellow if _lit else S.picket_paper, _lit)
	var middle := r.get_center().y
	HousePlate.draw_on(self, Rect2(Vector2(r.position.x + S.frame_gap, middle - S.plate_size.y / 2.0), S.plate_size),
			str(districts.number_of(_house)))
	draw_string(_font, Vector2(r.position.x + S.plate_size.x + S.frame_gap * 2.0, middle + 6.0), S.picket_empty,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.picket_font, S.ink)
	EdgeLabel.draw_arrow(self, camera, Vector2(r.end.x - S.edge_arrow * 2.0, middle), districts.buildings[_house].global_position, S.ink)
