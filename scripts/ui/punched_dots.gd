class_name PunchedDots
extends Control
## The round paper bits out of a hole punch, thrown over the desk once: they flutter
## down to where each comes to rest and stay there.

const S: UiSettings = preload("res://data/ui.tres")
const SWAY := 26.0

## Nothing comes to rest here (what is read or clicked).
var clear_of := Rect2()

var _rest := PackedVector2Array()
var _colors := PackedColorArray()
var _age := INF


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func throw() -> void:
	_rest.clear()
	_colors.clear()
	for i in S.won_dots:
		var spot := Vector2(randf() * size.x, randf_range(0.03, 0.98) * size.y)
		if clear_of.has_point(spot):   # to the nearer side of it
			spot.x = clear_of.end.x if spot.x > clear_of.get_center().x else clear_of.position.x
			spot.x += randf_range(-40.0, 40.0) + (60.0 if spot.x > clear_of.get_center().x else -60.0)
		_rest.append(spot)
		_colors.append([S.string_color, S.string_color, S.red, S.gold][randi() % 4])
	_age = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_age += delta
	if _age > S.won_dot_seconds * 2.0:
		set_process(false)
	queue_redraw()


func _draw() -> void:
	for i in _rest.size():
		# Each starts a little later than the one before it, and slows down as it lands.
		var part := clampf(_age / S.won_dot_seconds - float(i) / _rest.size(), 0.0, 1.0)
		var left := (1.0 - part) * (1.0 - part)
		var at := _rest[i] - Vector2(sin(left * 9.0 + i) * SWAY * left, left * (_rest[i].y + 40.0))
		draw_circle(at + Vector2(1.0, 2.0), S.won_dot_size, S.paper_shadow)
		draw_circle(at, S.won_dot_size, _colors[i])
