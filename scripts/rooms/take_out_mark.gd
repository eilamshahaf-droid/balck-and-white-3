class_name TakeOutMark
extends RefCounted
## The small x at the corner of a room in the dollhouse once the empty hand has rested there a
## moment: a click on it takes the room out. A tenant's room and a pencilled one have none.

const U: UiSettings = preload("res://data/ui.tres")

var settings: DollhouseSettings
## The room it is on, or null, and whether the hand is on the x itself.
var piece: BuildingLayout.Piece
var hot := false

var _on: Control
var _place: Callable   # a place -> where its picture is
var _shown := 0.0      # 0 to 1
var _coming: Tween


func _init(on: Control, place: Callable) -> void:
	_on = on
	_place = place


## The hand is at `at`, on `now` or on no room it could take out; true when that changes what is shown.
func point_to(now: BuildingLayout.Piece, at: Vector2) -> bool:
	var before := hot
	var was := piece
	if now != piece:
		piece = now
		_shown = 0.0
		if _coming:
			_coming.kill()
		if piece:
			_coming = _on.create_tween()
			_coming.tween_interval(settings.take_out_after)
			_coming.tween_method(_come, 0.0, 1.0, settings.take_out_seconds)
	hot = piece != null and _reach().has_point(at)
	return hot != before or piece != was


func _come(far: float) -> void:
	_shown = far
	_on.queue_redraw()


func draw() -> void:
	if piece == null or _shown == 0.0 and not hot:
		return
	var r := rect()
	Ink.button(_on, r, U.yellow if hot else U.help_paper, hot)
	var arm := r.size * settings.take_out_arm
	var middle := r.get_center()
	for side: float in [-1.0, 1.0]:
		_on.draw_line(middle + Vector2(-arm.x, -arm.y * side), middle + Vector2(arm.x, arm.y * side), U.ink, 3.0, true)


## It sits in the upper right corner of the room.
func rect() -> Rect2:
	var corner: Rect2 = _place.call(piece.origin + DraftPainter.top_places(piece.kind)[1])
	return Rect2(Vector2(corner.end.x - settings.take_out_wide - settings.eraser_inset.x, corner.position.y + settings.eraser_inset.y),
			Vector2.ONE * settings.take_out_wide)


func _reach() -> Rect2:
	return rect().grow((settings.eraser_reach - settings.take_out_wide) / 2.0)
