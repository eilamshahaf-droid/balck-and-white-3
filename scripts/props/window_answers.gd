class_name WindowAnswers
extends Node
## What is seen and heard of an answered knock (Knocks): a window goes up (WindowAnswer) and somebody calls
## down. The raps are the glove's (GodHand.rap). While one is calling nobody else does.

const Sfx := preload("res://scripts/sfx.gd")
const S := Knocks.S

@export var knocks: Knocks

var _heard_until := 0   # milliseconds


func _ready() -> void:
	knocks.answered.connect(_on_answered)


func _on_answered(building: Node3D, _spared: float) -> void:
	var now := Time.get_ticks_msec()
	var is_heard := now >= _heard_until
	if is_heard:
		_heard_until = now + roundi(S.one_at_a_time * 1000.0)
	await get_tree().create_timer(S.opens_after, false).timeout
	var window := WindowAnswer.open(building) if is_instance_valid(building) else null
	if window == null or not is_heard:
		return
	Sfx.ui(get_tree(), &"window_up")
	await get_tree().create_timer(S.calls_after - S.opens_after, false).timeout
	if is_instance_valid(window):
		var line := Voice.one_of(S.lines)
		Sfx.ui(get_tree(), StringName("called_by_%d" % (S.lines.find(line) + 1)))   # a voice that fits the words
		Voice.say(window, line, Voice.When.NOW)
