class_name StripSlot
extends Container
## The place of one thing on the number strip. It is empty until that thing means something
## to the player; then it drops onto the strip with a small swing and one yellow flash, so
## that it is connected with what he has just done.

const S: UiSettings = preload("res://data/ui.tres")

## What lies under the thing, for one that isn't like the others.
var field := Color.TRANSPARENT
var field_edge := Color.TRANSPARENT

var _flash := 0.0
var _up := 0.0      # how far over its place it still is, 1 to 0
var _tilt := 0.0    # and how far it still leans


func _init(content: Control) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	content.minimum_size_changed.connect(update_minimum_size)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		var content := get_child(0) as Control
		fit_child_in_rect(content, Rect2(Vector2(0.0, -_up * S.slot_drop), size))
		content.pivot_offset = Vector2(size.x / 2.0, 0.0)
		content.rotation = deg_to_rad(_tilt * S.slot_swing)


func _get_minimum_size() -> Vector2:
	return (get_child(0) as Control).get_combined_minimum_size()


func _draw() -> void:
	if field.a > 0.0:
		var paper := Rect2(Vector2(0.0, -_up * S.slot_drop), size).grow_individual(S.slot_field, 1.0, S.slot_field, 1.0)
		draw_rect(paper, field)
		draw_rect(paper, field_edge, false, 1.5)
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size).grow_individual(8.0, 2.0, 8.0, 2.0), Color(S.yellow, _flash))


## Show it from now on; at once, or `falling` into its place.
func put_out(falling: bool) -> void:
	if visible:
		return
	visible = true
	if not falling:
		return
	var step := create_tween()
	step.tween_method(_hang, 1.0, 0.0, S.slot_seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	step.parallel().tween_method(_lean, 1.0, 0.0, S.slot_seconds * 1.6).set_trans(Tween.TRANS_ELASTIC) \
			.set_ease(Tween.EASE_OUT)
	step.parallel().tween_method(_light, 1.0, 0.0, S.slot_flash).set_delay(S.slot_seconds * 0.6)


## It shakes on its nail: there is too little of that.
func nod() -> void:
	create_tween().tween_method(_lean, 1.0, 0.0, S.slot_seconds * 1.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _hang(up: float) -> void:
	_up = up
	queue_sort()
	queue_redraw()


func _lean(tilt: float) -> void:
	_tilt = tilt
	queue_sort()


func _light(left: float) -> void:
	_flash = left
	queue_redraw()
