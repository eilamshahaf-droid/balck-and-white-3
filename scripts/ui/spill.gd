class_name Spill
extends Control
## What there is no room for falls off the number strip: a sheet, or a button, every now and
## then as long as that number is full (Hud). It sleeps when nothing falls.

const S: UiSettings = preload("res://data/ui.tres")

class Thing:
	var kind: UiIcon.Kind
	var at: Vector2
	var speed: Vector2
	var turn := 0.0
	var spin := 0.0
	var age := 0.0


var _things: Array[Thing] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_level = true
	show_behind_parent = true
	set_process(false)


## One of `kind` slips off the strip at screen point `at`.
func drop(kind: UiIcon.Kind, at: Vector2) -> void:
	var thing := Thing.new()
	thing.kind = kind
	thing.at = at
	thing.speed = Vector2(randf_range(-1.0, 1.0) * S.spill_aside, 0.0)
	thing.spin = randf_range(-1.0, 1.0) * S.spill_spin
	_things.append(thing)
	set_process(true)


func _process(delta: float) -> void:
	for i in range(_things.size() - 1, -1, -1):
		var thing := _things[i]
		thing.age += delta
		thing.speed.y += S.spill_speed_up * delta
		thing.at += thing.speed * delta
		thing.turn += thing.spin * delta
		if thing.age > S.spill_seconds:
			_things.remove_at(i)
	queue_redraw()
	set_process(not _things.is_empty())


func _draw() -> void:
	for thing in _things:
		draw_set_transform(thing.at, thing.turn)
		var seen := 1.0 - smoothstep(0.6, 1.0, thing.age / S.spill_seconds)
		var picture := S.icon(thing.kind)
		draw_texture_rect(picture, Rect2(-S.spill_size / 2.0, S.spill_size), false, Color(1.0, 1.0, 1.0, seen))
	draw_set_transform(Vector2.ZERO)
