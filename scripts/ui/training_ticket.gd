class_name TrainingTicket
extends Control
## A paper ticket on a string over an office while a training room there runs its course:
## who, how far and how many seconds still, one part for each course.

const S: UiSettings = preload("res://data/ui.tres")
const U: UnitSettings = preload("res://data/units.tres")

@export var training: Training
@export var districts: Districts
@export var camera: Camera3D
@export var petition: Petition

var _shown := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	if _shown or not training.courses.is_empty():
		_shown = not training.courses.is_empty()
		queue_redraw()


func _draw() -> void:
	var by_office := {}   # building index -> its courses
	for course in training.courses:
		if not by_office.has(course.index):
			by_office[course.index] = []
		by_office[course.index].append(course)
	for index: int in by_office:
		_draw_ticket(districts.buildings[index], by_office[index])


func _draw_ticket(office: Node3D, courses: Array) -> void:
	var top := office.global_position + Vector3.UP * BuildingBox.size_of(office).y / 2.0
	if camera.is_position_behind(top):
		return
	var roof := camera.unproject_position(top)
	if not get_rect().has_point(roof):
		return
	var part := S.ticket_size.y
	var tall := part * courses.size()
	var card := Ink.whole(Rect2(roof - Vector2(S.ticket_size.x / 2.0, S.strip_string + tall),
			Vector2(S.ticket_size.x, tall)), get_rect(), petition.get_rect() if petition.visible else Rect2())
	Ink.tie(self, Vector2(card.get_center().x, card.end.y), roof)
	draw_rect(Rect2(card.position + Vector2(2, 4), card.size), S.paper_shadow)
	draw_rect(card, S.dial_face)
	draw_rect(card, S.ink.lightened(0.4), false, 1.0)
	for k in courses.size():
		_draw_part(courses[k], Rect2(card.position + Vector2(0.0, k * part), S.ticket_size))
		if k > 0:
			draw_dashed_line(card.position + Vector2(0.0, k * part),
					Vector2(card.end.x, card.position.y + k * part), S.muted, 1.5, 5.0)


func _draw_part(course: Training.Course, at: Rect2) -> void:
	var share := clampf(course.progress(), 0.0, 1.0)
	var inner := at.grow_individual(-14.0, -10.0, -14.0, -10.0)
	draw_string(get_theme_font(&"font", &"Heading"), inner.position + Vector2(0.0, 17.0),
			S.ticket_title % U.title(course.rank()), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 19, S.ink)
	var bar := Rect2(inner.position + Vector2(0.0, 28.0), Vector2(inner.size.x, 13.0))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), S.ink)
	draw_rect(bar, S.ink, false, 1.5)
	draw_string(get_theme_font(&"font", &"Number"), inner.position + Vector2(0.0, 60.0),
			S.ticket_line % [roundi(share * 100.0), ceili(course.left())],
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, S.ink)
