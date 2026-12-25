class_name PinName
extends Control
## Whose pin the hand is on: that office's house gets the yellow line, and where its paper doesn't open (another one is open,
## or it is seen from high up) its name stands beside the pin, so that the player knows it before the click.

const S: UiSettings = preload("res://data/ui.tres")
const TEXT := 18
const PAD := Vector2(12.0, 7.0)

@export var frame: DeskFrame
@export var marks: WorldMarks
@export var districts: Districts

var _pin := Rect2()

@onready var _type: Font = get_theme_font(&"font", &"Label")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	var house := _pinned()
	var pin := frame.posts.pin_of(house) if house and not frame.open.is_at(house) else Rect2()
	if house != marks.pinned or pin != _pin:
		marks.pinned = house
		_pin = pin
		queue_redraw()


## The office whose pin is under the hand, or was before its paper opened.
func _pinned() -> Node3D:
	if marks.hand.held:
		return null
	var open := frame.open.building
	if frame.open.by_hand and frame.open.is_at(open) and marks.hand.pointed_part != open and districts.is_key(districts.index_of(open)):
		return open
	var mouse := get_local_mouse_position()
	var house := frame.posts.office_at(mouse)
	return house if house and not frame.is_on_paper(Rect2(mouse, Vector2.ONE)) and marks.hand.paper_at(mouse) == house else null


func _draw() -> void:
	if marks.pinned == null or not _pin.has_area():
		return
	var words := districts.name_of(districts.index_of(marks.pinned))
	var room := Vector2(_type.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT).x, TEXT) + PAD * 2.0
	var r := Rect2(Vector2(_pin.end.x + S.frame_gap, _pin.position.y), room)
	if r.end.x > size.x - S.frame_edge:
		r.position.x = _pin.position.x - S.frame_gap - room.x
	Ink.paper(self, r, S.tape_color, S.ink)
	draw_string(_type, Vector2(r.position.x + PAD.x, r.get_center().y + TEXT * 0.34), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, S.ink)
