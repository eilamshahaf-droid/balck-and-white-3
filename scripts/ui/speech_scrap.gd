class_name SpeechScrap
extends Label
## What somebody in the street says, on a small scrap over their head that goes with
## them. Where another scrap already hangs nobody speaks, so a crowd's lines stay readable. While
## a paper is open on the desk (`hushed`, DeskFrame) none of it shows.

const S: UiSettings = preload("res://data/ui.tres")

static var hushed := false

var _speaker: Node3D
var _left := 0.0


## Let `speaker` say `line` for `seconds`; returns the scrap, null for none.
static func say(speaker: Node3D, line: String, seconds: float) -> SpeechScrap:
	var layer := speaker.get_tree().get_first_node_in_group(FloatingNote.LAYER)
	if layer == null:
		return null
	var scrap := SpeechScrap.new()
	scrap.text = line
	scrap._speaker = speaker
	scrap._left = seconds
	layer.add_child(scrap)
	return scrap


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"NoteScrap"
	reset_size()
	_follow()
	for other in get_parent().get_children():
		if other != self and other is SpeechScrap and get_rect().intersects((other as Control).get_rect()):
			queue_free()
			return


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(_speaker):
		queue_free()
		return
	modulate.a = minf(_left / S.float_fade, 1.0)
	_follow()


func _follow() -> void:
	var camera := get_viewport().get_camera_3d()
	var head := _speaker.global_position + Vector3.UP * S.speech_lift
	visible = camera != null and not hushed and not camera.is_position_behind(head)
	if visible:
		position = camera.unproject_position(head) - Vector2(size.x / 2.0, size.y + S.speech_gap)
