class_name PieceMarks
extends Control
## The line round the picked piece in the room designer, drawn over the picture of the
## room: yellow with a thin dark one outside, red where the piece can't stand. The piece
## itself keeps its colours.

const LINE := 5.0
const DARK := 9.0

var _hull := PackedVector2Array()
var _bad := false
var _forbidden := PackedVector2Array()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Draw round `points`, the corners of a piece as they are seen; none for no piece.
func surround(points: PackedVector2Array, bad: bool) -> void:
	_hull = Geometry2D.convex_hull(points) if points.size() > 2 else PackedVector2Array()
	_bad = bad
	queue_redraw()


## Draw round squares of the floor that can't be had, `points` their corners in order.
func forbid(points: PackedVector2Array) -> void:
	_forbidden = points
	queue_redraw()


## Where the line runs on the screen.
func bounds() -> Rect2:
	if _hull.is_empty():
		return Rect2()
	var r := Rect2(_hull[0], Vector2.ZERO)
	for p in _hull:
		r = r.expand(p)
	return r


func _draw() -> void:
	var u: UiSettings = Ink.S
	if _hull.size() > 2:
		_ring(_hull, u.ink, DARK)
		_ring(_hull, u.red if _bad else u.yellow, LINE)
	if _forbidden.size() > 2:
		_ring(_forbidden + PackedVector2Array([_forbidden[0]]), u.red, LINE)


## A closed line through `points`, the last of them the first again.
func _ring(points: PackedVector2Array, color: Color, wide: float) -> void:
	draw_polyline(points, color, wide, true)
	draw_circle(points[0], wide / 2.0, color)   # the corner where it closes
