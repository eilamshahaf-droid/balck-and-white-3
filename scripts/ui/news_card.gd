class_name NewsCard
extends PanelContainer
## What the Secretary has to tell when nothing new is to be done: an index card of their own
## beside them, never the slip, so that the task stays there to be read.

const S: UiSettings = preload("res://data/ui.tres")
const LAYS_OUT := 3   # frames

var _speaker: Node3D
var _left := 0.0
var _waits := 0   # frames until it knows how high it is
var _line := Label.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"Slip"
	custom_minimum_size.x = S.news_width
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var head := Label.new()
	head.theme_type_variation = &"FormHeader"
	head.text = S.news_header
	box.add_child(head)
	_line.theme_type_variation = &"SlipText"
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.minimum_size_changed.connect(reset_size, CONNECT_DEFERRED)   # it wraps a frame late
	box.add_child(_line)
	visible = false
	set_process(false)


## `speaker` tells `line`.
func tell(speaker: Node3D, line: String) -> void:
	_speaker = speaker
	_line.text = "\"%s\"" % line
	_left = S.news_seconds
	_waits = LAYS_OUT
	modulate.a = 0.0
	visible = true
	set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(_speaker):
		visible = false
		set_process(false)
		return
	_waits -= 1
	modulate.a = 0.0 if _waits > 0 else minf(_left / S.float_fade, 1.0)
	var camera := get_viewport().get_camera_3d()
	var head := _speaker.global_position + Vector3.UP * S.speech_lift
	if camera.is_position_behind(head):
		modulate.a = 0.0
		return
	var at := camera.unproject_position(head) + Vector2(S.news_beside, -size.y)
	var screen := get_viewport_rect().size
	position = at.clamp(Vector2(S.frame_edge, S.frame_top), screen - size - Vector2.ONE * S.frame_edge)
