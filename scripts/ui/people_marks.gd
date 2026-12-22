class_name PeopleMarks
extends Control
## Marks over the people who matter out in the street: a red push pin over every Rep (it
## never means anything else), a scrap of tape with a name over the Fixer and the
## Secretary.

const S: UiSettings = preload("res://data/ui.tres")
const U: UnitSettings = preload("res://data/units.tres")

@export var population: Population
@export var camera: Camera3D

var _marked: Array[Resident] = []
var _timer := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = S.refresh
		_marked.clear()
		for r in population.residents:
			if r.rank > Resident.Rank.BELIEVER and is_instance_valid(r.body):
				_marked.append(r)
	# They walk, and the camera moves under them.
	queue_redraw()


func _draw() -> void:
	var pin := S.pin_texture.get_size() * (S.head_pin / S.pin_texture.get_width())
	for r in _marked:
		if not is_instance_valid(r.body):
			continue
		var head := r.body.global_position + Vector3.UP * U.mark_lift
		if camera.is_position_behind(head):
			continue
		var at := camera.unproject_position(head)
		if not get_rect().has_point(at):
			continue
		if r.rank == Resident.Rank.MISSIONARY:
			draw_texture_rect(S.pin_texture, Rect2(at - Vector2(pin.x / 2.0, pin.y), pin), false)
		elif r.rank == Resident.Rank.AGENT or r.rank == Resident.Rank.HIGH_PRIEST:
			_draw_scrap(at, U.title(r.rank))


func _draw_scrap(at: Vector2, line: String) -> void:
	var font := get_theme_font(&"font", &"Label")
	var wide := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 18.0
	var scrap := Rect2(at - Vector2(wide / 2.0, S.scrap_height + 4.0), Vector2(wide, S.scrap_height))
	draw_rect(Rect2(scrap.position + Vector2(1, 3), scrap.size), S.paper_shadow)
	draw_rect(scrap, S.tape_color)
	draw_string(font, scrap.position + Vector2(9.0, 17.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)
