class_name TrainingTicket
extends Control
## A small ring over an office while a training room there runs its course, one for each: who is
## in it, and it closes as the course goes on. How long still, it says under the hand.

const S: UiSettings = preload("res://data/ui.tres")
const U: UnitSettings = preload("res://data/units.tres")
const ARC := 40   # sides of the ring

@export var training: Training
@export var districts: Districts
@export var camera: Camera3D
@export var hand: GodHand
@export var frame: DeskFrame

var _shown := false
var _note := Label.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_note.theme_type_variation = &"YellowNote"
	_note.visible = false
	add_child(_note)


func _process(_delta: float) -> void:
	if _shown or not training.courses.is_empty():
		_shown = not training.courses.is_empty()
		_note.visible = false
		queue_redraw()


func _draw() -> void:
	frame.posts.begin(RoofPosts.Rank.RING)
	var before := {}   # building index -> its rings drawn so far
	for course in training.courses:
		var k: int = before.get(course.index, 0)
		before[course.index] = k + 1
		_draw_ring(course, k)


## Ring number `k` over that building.
func _draw_ring(course: Training.Course, k: int) -> void:
	var office := districts.buildings[course.index]
	var top := office.global_position + Vector3.UP * BuildingBox.size_of(office).y / 2.0
	if camera.is_position_behind(top):
		return
	var roof := camera.unproject_position(top)
	if not get_rect().has_point(roof):
		return
	var across := S.ring_radius * 2.0
	var all := training.courses.filter(func(c: Training.Course) -> bool: return c.index == course.index).size()
	var room := Vector2(across * all + S.ring_gap * (all - 1), across)
	var board := frame.posts.at(office, RoofPosts.Rank.RING, frame.inside(Rect2(roof - Vector2(S.ring_radius, S.ring_string + across), room), roof), roof)
	var r := Rect2(board.position + Vector2(k * (across + S.ring_gap), 0.0), Vector2.ONE * across)
	if frame.is_covered(r, office):
		return
	frame.posts.hang(office, RoofPosts.Rank.RING, board)
	if k == 0:
		DeskFrame.tie(self, r, roof)
	var middle := r.get_center()
	draw_circle(middle + Vector2(1, 3), S.ring_radius, S.paper_shadow, true, -1.0, true)
	draw_circle(middle, S.ring_radius, S.dial_face, true, -1.0, true)
	var line := S.ring_radius - S.ring_width / 2.0
	draw_arc(middle, line, 0.0, TAU, ARC, Color(S.ink, 0.2), S.ring_width, true)
	draw_arc(middle, line, -PI / 2.0, -PI / 2.0 + TAU * clampf(course.progress(), 0.01, 1.0), ARC, S.ink, S.ring_width, true)
	UiIcon.draw_on(self, UiIcon.Kind.FIXER if course.rank() == Resident.Rank.AGENT else UiIcon.Kind.REP,
			r.grow(-S.ring_width - 5.0))
	if hand.pointed_part == office or r.has_point(get_local_mouse_position()):
		_say.call_deferred(S.ring_words % [U.title(course.rank()), ceili(course.left())], r)


func _say(words: String, r: Rect2) -> void:
	_note.text = words
	_note.reset_size()
	_note.position = Vector2(r.get_center().x - _note.size.x / 2.0, r.position.y - _note.size.y - 4.0)
	_note.visible = true
