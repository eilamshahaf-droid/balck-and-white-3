class_name TakeOutMark
extends RefCounted
## The tag "× $90 back" at the corner of a room in the dollhouse once the empty hand has rested there a
## moment: a click on it takes the room out. A tenant's room and a pencilled one have none.

const U: UiSettings = preload("res://data/ui.tres")

var settings: DollhouseSettings
## What it says: a room -> what comes back for it.
var words: Callable
## The room it is on, or null, and whether the hand is on the tag itself.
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
	hot = piece != null and rect().grow(settings.take_out_near).has_point(at)
	return hot != before or piece != was


func _come(far: float) -> void:
	_shown = far
	_on.queue_redraw()


func draw() -> void:
	if piece == null or _shown == 0.0 and not hot:
		return
	var r := rect()
	r = Ink.button(_on, r, U.yellow if hot else U.help_kraft, hot)
	var arm := settings.take_out_arm
	var middle := Vector2(r.position.x + settings.take_out_pad + arm, r.get_center().y)
	for side: float in [-1.0, 1.0]:
		_on.draw_line(middle + Vector2(-arm, -arm * side), middle + Vector2(arm, arm * side), U.ink, 2.5, true)
	IconText.draw(_on, Vector2(middle.x + arm + settings.take_out_pad, middle.y + 6.0), _says(), _font(), 16, U.ink)


## It hangs in the upper right corner of the room.
func rect() -> Rect2:
	var corner: Rect2 = _place.call(piece.origin + DraftPainter.top_places(piece.kind)[1])
	var wide := IconText.width(_says(), _font(), 16) + settings.take_out_pad * 3.0 + settings.take_out_arm * 2.0
	return Rect2(Vector2(corner.end.x - wide - settings.eraser_inset.x, corner.position.y + settings.eraser_inset.y),
			Vector2(wide, settings.take_out_high))


## On a room of one place there is only room for the sum.
func _says() -> String:
	var whole: String = words.call(piece)
	var far := DraftPainter.top_places(piece.kind)
	return whole if far[0] != far[1] else whole.trim_suffix(settings.take_out_back)


func _font() -> Font:
	return _on.get_theme_font(&"font", &"Number")
