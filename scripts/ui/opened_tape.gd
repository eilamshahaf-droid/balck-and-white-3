class_name OpenedTape
extends Control
## The Fixer has opened an office: City Hall's red tape across its front snaps in the middle,
## and the two halves swing down from its corners and fall.

const S: UiSettings = preload("res://data/ui.tres")

@export var breaches: Breaches
@export var held: HeldCards

var _building: Node3D
var _since := 0.0

@onready var _print: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	breaches.opened.connect(_on_opened)
	set_process(false)


func _on_opened(building: Node3D) -> void:
	if FloatingNote.quiet:
		return
	_building = building
	_since = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_since += delta
	if _since > S.opened_snap + S.opened_fall:
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if not is_processing():
		return
	var edge := held.edge_of(_building, BuildingBox.size_of(_building).y * S.opened_down)
	if edge.is_empty() or absf(edge[2].x - edge[1].x) < S.held_least:
		return
	var left := edge[1] if edge[1].x < edge[2].x else edge[2]
	var right := edge[2] if edge[1].x < edge[2].x else edge[1]
	var fallen := (_since - S.opened_snap) / S.opened_fall
	if fallen <= 0.0:
		_draw_strip(left, left.angle_to_point(right), left.distance_to(right), S.held_tape_words, 1.0)
		return
	var half := left.distance_to(right) / 2.0
	var lean := left.angle_to_point(right)
	# It swings on its corner first, and then that comes off too.
	var swing := deg_to_rad(S.opened_swing) * ease(minf(fallen * 2.0, 1.0), 0.4)
	var drop := Vector2(0.0, S.opened_drop * maxf(fallen - 0.35, 0.0) ** 2.0)
	var clear := 1.0 - smoothstep(0.75, 1.0, fallen)
	var torn := S.held_tape_words.split(" ", true, 1)   # each has its half of the words
	_draw_strip(left + drop, lean + swing, half, torn[0], clear)
	_draw_strip(right + drop * 1.3, lean + PI - swing * 0.8, half, torn[1], clear)
	if fallen < 0.4:
		for k in 3:
			var way := Vector2.from_angle(deg_to_rad(-140.0 + 50.0 * k))
			var from := left.lerp(right, 0.5) + way * S.opened_dash * (1.0 + fallen * 2.0)
			draw_line(from, from + way * S.opened_dash, S.ink, 4.0, true)


## A piece of the tape from `at` on, `long` pixels in the direction `angle`, with `words` on it
## that are never upside down.
func _draw_strip(at: Vector2, angle: float, long: float, words: String, clear: float) -> void:
	var back := cos(angle) < 0.0
	draw_set_transform(at, angle + (PI if back else 0.0))
	var r := Rect2(-long if back else 0.0, -S.opened_tape / 2.0, long, S.opened_tape)
	draw_rect(Rect2(r.position + Vector2(1.0, 3.0), r.size), Color(S.paper_shadow, S.paper_shadow.a * clear))
	draw_rect(r, Color(S.red, clear))
	var px := S.held_tape_font
	var wide := _print.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
	if wide < long:
		draw_string(_print, Vector2(r.get_center().x - wide / 2.0, px * 0.34), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px,
				Color(S.note_paper, clear))
	draw_set_transform(Vector2.ZERO)
