class_name OfficePhoto
extends Control
## A photograph of one of City Hall's offices, sign and all, on the Secretary's slip (MissionCard), for whoever has
## never clicked one. It is the nearest that can be chosen, and a click on it goes there.

signal asked

const UI: UiSettings = preload("res://data/ui.tres")

var _photo: HousePhoto
var _office: Node3D
var _is_hot := false


func _init(room: Vector2) -> void:
	custom_minimum_size = room
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	visible = false
	_photo = HousePhoto.new(room)
	add_child(_photo)
	mouse_filter = Control.MOUSE_FILTER_PASS   # the slip opens under the hand
	mouse_entered.connect(_light.bind(true))
	mouse_exited.connect(_light.bind(false))


## Show `office`, taken once from where the player looks through `rig`; null: nothing.
func show_office(office: Node3D, rig: GodCamera) -> void:
	visible = office != null
	if office == _office or office == null:
		return
	_office = office
	_photo.aim(office, rig, true)
	_photo.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _light(on: bool) -> void:
	_is_hot = on
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		asked.emit()


func _draw() -> void:
	var r := Ink.button(self, Rect2(Vector2.ZERO, size), UI.yellow if _is_hot else UI.picket_paper, _is_hot)
	draw_texture_rect(_photo.get_texture(), r.grow(-6.0), false)
