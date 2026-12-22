class_name TrainingTicket
extends Control
## A paper ticket on a string over the Office while anyone trains there: who, how far
## and how many seconds still, one part for each of them.

const S: UiSettings = preload("res://data/ui.tres")
const U: UnitSettings = preload("res://data/units.tres")

@export var population: Population
@export var districts: Districts
@export var camera: Camera3D

var _training: Array[Resident] = []
var _timer := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = S.refresh
		var had := not _training.is_empty()
		_training.clear()
		for r in population.residents:
			if r.job == Resident.Job.TRAIN:
				_training.append(r)
		if had and _training.is_empty():
			queue_redraw()
	if not _training.is_empty():
		queue_redraw()


func _draw() -> void:
	var office := districts.start_building()
	if _training.is_empty() or office == null:
		return
	var top := office.global_position + Vector3.UP * BuildingBox.size_of(office).y / 2.0
	if camera.is_position_behind(top):
		return
	var roof := camera.unproject_position(top)
	var part := S.ticket_size.y
	var card := Rect2(roof - Vector2(S.ticket_size.x / 2.0, S.strip_string + part * _training.size()),
			Vector2(S.ticket_size.x, part * _training.size()))
	draw_line(Vector2(roof.x, card.end.y), roof, S.string_color, 2.0, true)
	draw_circle(roof, 6.0, S.ink)
	draw_circle(roof, 5.0, S.brass)
	draw_rect(Rect2(card.position + Vector2(2, 4), card.size), S.paper_shadow)
	draw_rect(card, S.dial_face)
	draw_rect(card, S.ink.lightened(0.4), false, 1.0)
	for k in _training.size():
		_draw_part(_training[k], Rect2(card.position + Vector2(0.0, k * part), S.ticket_size))
		if k > 0:
			draw_dashed_line(card.position + Vector2(0.0, k * part),
					Vector2(card.end.x, card.position.y + k * part), S.muted, 1.5, 5.0)


func _draw_part(r: Resident, at: Rect2) -> void:
	var share := clampf(1.0 - r.training_left / U.time_of(r.training_for), 0.0, 1.0)
	var inner := at.grow_individual(-14.0, -10.0, -14.0, -10.0)
	draw_string(get_theme_font(&"font", &"Heading"), inner.position + Vector2(0.0, 17.0),
			S.ticket_title % U.title(r.training_for), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 19, S.ink)
	var bar := Rect2(inner.position + Vector2(0.0, 28.0), Vector2(inner.size.x, 13.0))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), S.ink)
	draw_rect(bar, S.ink, false, 1.5)
	draw_string(get_theme_font(&"font", &"Number"), inner.position + Vector2(0.0, 60.0),
			S.ticket_line % [roundi(share * 100.0), ceili(r.training_left)],
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, S.ink)
