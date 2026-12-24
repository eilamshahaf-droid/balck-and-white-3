class_name EarlyClick
extends Node
## A click on a price a moment before there is enough for it: the price shakes its head, and
## when the rest comes within a second the click counts after all. A child of the paper with the
## price, which draws it `shift()` pixels to the side.

const S: UiSettings = preload("res://data/ui.tres")

var _left := 0.0   # seconds the click still waits
var _can: Callable
var _act: Callable


func _ready() -> void:
	set_process(false)


## The click can't be had now: do `act` as soon as `can` says so.
func press(can: Callable, act: Callable) -> void:
	_can = can
	_act = act
	_left = S.early_seconds
	set_process(true)


func shift() -> float:
	return shake(S.early_seconds - _left) if is_processing() else 0.0


## How far to the side a price is `since` seconds after the click.
static func shake(since: float) -> float:
	var calm := 1.0 - clampf(since / S.early_shakes, 0.0, 1.0)
	return sin(since * TAU * S.early_speed) * S.early_px * calm


func _process(delta: float) -> void:
	var paper := get_parent() as CanvasItem
	_left -= delta
	if _left <= 0.0 or not paper.is_visible_in_tree():
		set_process(false)
	elif _can.call():
		set_process(false)
		_act.call()
	paper.queue_redraw()
