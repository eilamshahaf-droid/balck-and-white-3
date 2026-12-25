class_name LawnVisit
extends Button
## The camera's visit to a lawn (PlotPapers): it comes near and round to where nothing hides the grass, and this button,
## there until the player leaves the lawn by themselves, takes it back to where it was.

var s: PlotSettings
var rig: GodCamera

var _from := Vector3.INF      # how the city was seen before the lawn: turned, from above, how far away
var _from_at := Vector3.ZERO
var _seen_at := Vector3.INF   # where the camera stands before the lawn, once it is there


func _ready() -> void:
	theme_type_variation = &"TapeButton"
	text = "Back"
	focus_mode = Control.FOCUS_NONE
	visible = false
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, s.back_margin)


## The city is seen as before.
func go_back() -> void:
	if _from.is_finite():
		rig.turn_to(Vector2(_from.x, _from.y))
		rig.fly_to(_from_at, false, _from.z)
		_from = Vector3.INF


## "Back" is there until the player leaves the lawn by themselves.
func look() -> void:
	if not _from.is_finite() or rig.is_flying():
		_seen_at = Vector3.INF
	elif not _seen_at.is_finite():
		_seen_at = rig.target_pivot
	elif _seen_at.distance_to(rig.target_pivot) > s.back_until:
		_from = Vector3.INF
	visible = _from.is_finite()


## The camera comes near and round to where nothing hides `lawn`, which comes to lie over the cards.
func go_to(lawn: PlotLawn) -> void:
	if not _from.is_finite():
		_from = Vector3(rig.target_yaw, rig.target_pitch, rig.target_distance)
		_from_at = rig.target_pivot
	var spots: Array[Vector3] = [lawn.global_position + Vector3.UP * 0.5]
	for corner in lawn.corners():   # and what is round it, so the camera stands in the open
		spots.append(corner + Vector3.UP * 0.5)
		spots.append(lawn.global_position.lerp(corner, s.look_round) + Vector3.UP * 0.5)
	var yaws: Array[float] = []
	for turn in s.look_turns:
		yaws.append(rig.target_yaw + deg_to_rad(turn))
	var pitches: Array[float] = []
	for pitch in s.look_pitches:
		pitches.append(deg_to_rad(pitch))
	var view: Vector2 = rig.best_view(spots, lawn.global_position, s.look_from, yaws, pitches, s.look_room)
	rig.turn_to(view)
	rig.fly_to(lawn.global_position + Vector3(sin(view.x), 0.0, cos(view.x)) * s.look_from * s.look_down,
			false, s.look_from)
