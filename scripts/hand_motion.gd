class_name HandMotion
extends RefCounted
## How fast the god's hand moves, over its last tenth of a second: what it holds swings after that, and is
## thrown with it. It counts the hand's own time, tick by tick: where frames are long several ticks
## come at once, and by the clock on the wall the hand would seem to jump.

const S: HandSettings = preload("res://data/hand_settings.tres")
## Samples kept: half a second at up to 120 physics ticks.
const SIZE := 64
const KEPT_SECONDS := 0.5

# Oldest first.
var _time := PackedFloat64Array()
var _place := PackedVector3Array()
var _mouse := PackedVector2Array()
var _now := 0.0


## One tick of `delta` seconds later the hand is at `place`, and the mouse at `mouse`.
func record(delta: float, place: Vector3, mouse: Vector2) -> void:
	_now += delta
	if _time.size() >= SIZE:
		_drop_oldest()
	_time.append(_now)
	_place.append(place)
	_mouse.append(mouse)
	while _time.size() > 2 and _now - _time[0] > KEPT_SECONDS:
		_drop_oldest()


func velocity() -> Vector3:
	var oldest := _window_start()
	if oldest < 0:
		return Vector3.ZERO
	var last := _time.size() - 1
	return (_place[last] - _place[oldest]) / (_time[last] - _time[oldest])


## The speed of whatever the hand lets go of now.
func throw() -> Vector3:
	var v := velocity() * S.throw_multiplier
	# The hand hops up onto every roof it passes: that is no part of the throw.
	var along := Vector2(v.x, v.z).length()
	v.y = clampf(v.y, -along, along * S.throw_lob)
	return v.limit_length(S.throw_max_speed)


## In pixels a second.
func mouse_speed() -> float:
	var oldest := _window_start()
	if oldest < 0:
		return 0.0
	var last := _time.size() - 1
	return _mouse[last].distance_to(_mouse[oldest]) / (_time[last] - _time[oldest])


func _drop_oldest() -> void:
	_time.remove_at(0)
	_place.remove_at(0)
	_mouse.remove_at(0)


## Index of the sample one throw window before the newest, or -1 if there is
## no time span to measure over.
func _window_start() -> int:
	var last := _time.size() - 1
	if last < 1:
		return -1
	var i := last - 1
	while i > 0 and _time[last] - _time[i] < S.throw_window:
		i -= 1
	return i if _time[last] > _time[i] else -1
