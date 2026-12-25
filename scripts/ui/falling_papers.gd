class_name FallingPapers
extends RefCounted
## What falls off City Hall's signs (InspectorSigns), down the screen: a hat, a head, or a whole sign round the foot of
## its stick.

const S: UiSettings = preload("res://data/ui.tres")

class Thing:
	var texture: Texture2D
	var at: Vector2
	var size: Vector2
	var speed: Vector2
	var turns := 0.0   # radians a second
	var age := 0.0


var _all: Array[Thing] = []


func is_empty() -> bool:
	return _all.is_empty()


## It flies off to a side, from `at` on, and turns round its middle.
func throw(texture: Texture2D, at: Vector2, size: Vector2) -> void:
	var thing := _drop(texture, at, size)
	thing.speed = Vector2(S.hat_off_speed.x * (1.0 if randf() < 0.5 else -1.0), S.hat_off_speed.y)
	thing.turns = S.hat_off_turns


## It falls over, round its foot `at`.
func topple(texture: Texture2D, at: Vector2, size: Vector2) -> void:
	_drop(texture, at, size).turns = S.sign_falls


func go_on(delta: float) -> void:
	for k in range(_all.size() - 1, -1, -1):
		var thing := _all[k]
		thing.age += delta
		thing.speed.y += S.fall_speed_up * delta
		thing.at += thing.speed * delta
		if thing.age > S.fall_seconds:
			_all.remove_at(k)


func draw(on: CanvasItem) -> void:
	for thing in _all:
		on.draw_set_transform(thing.at, thing.turns * thing.age, Vector2.ONE)
		# A sign turns round its foot, a hat round its middle.
		var from := Vector2(-thing.size.x / 2.0, -thing.size.y * (0.5 if thing.turns == S.hat_off_turns else 1.0))
		on.draw_texture_rect(thing.texture, Rect2(from, thing.size), false,
				Color(1, 1, 1, clampf((1.0 - thing.age / S.fall_seconds) * 3.0, 0.0, 1.0)))
	on.draw_set_transform(Vector2.ZERO)


func _drop(texture: Texture2D, at: Vector2, size: Vector2) -> Thing:
	var thing := Thing.new()
	thing.texture = texture
	thing.at = at
	thing.size = size
	_all.append(thing)
	return thing
