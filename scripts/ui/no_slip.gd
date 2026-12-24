class_name NoSlip
extends PinkSlip
## City Hall's card about the house it wanted back, once the neighbours there have said no and the player can't see
## that house: it turns over and is a photograph of it for two seconds. A click on it goes there.

const A: AppealSettings = preload("res://data/appeals.tres")
const D: DollhouseSettings = preload("res://data/dollhouse.tres")

var _house: Node3D
var _rig: GodCamera
var _number := 0
var _photo: HousePhoto
var _clock := 0.0
var _is_turned := false

@onready var _pen: Font = get_theme_font(&"font", &"Handwriting")


func _init(house: Node3D, number: int, rig: GodCamera) -> void:
	super(true)
	_house = house
	_number = number
	_rig = rig


func _ready() -> void:
	super()
	_plate.number = _number
	_face.texture = S.head_of(Inspector.Wear.HAT)
	_write(A.no_title, A.no_line)
	_photo = HousePhoto.new(_picture().size)
	add_child(_photo)
	_photo.aim(_house, _rig)
	_photo.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


func _process(delta: float) -> void:
	_clock += delta
	var turn := clampf((_clock - A.no_waits) / A.no_turns, 0.0, 1.0)
	pivot_offset = size / 2.0
	scale.x = maxf(absf(cos(turn * PI)), 0.02)
	if turn >= 0.5 and not _is_turned:
		_turn_over()
	if _clock > A.no_waits + A.no_turns + A.no_stays and not _is_hot:
		leaving = true
	queue_redraw()


func _turn_over() -> void:
	_is_turned = true
	for part: Control in find_children("*", "Control", false, false):
		part.visible = false
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	custom_minimum_size = Vector2(S.form_size.x, A.no_tall)
	reset_size()


func _picture() -> Rect2:
	var edge := D.last_edge
	return Rect2(edge, edge, S.form_size.x - edge * 2.0, A.no_tall - edge * 2.0 - A.no_foot)


func _draw() -> void:
	if not _is_turned:
		super()
		return
	var hot := _is_hot and not leaving
	var r := Ink.button(self, Rect2(Vector2.ZERO, size), S.yellow if hot else S.picket_paper, hot)
	var picture := _picture()
	picture.position += r.position
	if is_instance_valid(_house):
		_photo.draw_on(self, picture, _house, 1.0)
	draw_string(_pen, Vector2(picture.position.x, r.end.y - 14.0), D.last_no, HORIZONTAL_ALIGNMENT_LEFT, -1.0, D.last_font, S.blue)
	draw_string(get_theme_font(&"font", &"Label"), Vector2(picture.position.x, r.end.y - 14.0), D.last_look,
			HORIZONTAL_ALIGNMENT_RIGHT, picture.size.x, 16, S.ink)
