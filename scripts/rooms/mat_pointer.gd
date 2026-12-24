class_name MatPointer
extends Control
## What stands in for the mouse pointer over the room editor: the game hides the system's, for
## the hand stands in for it, and here the hand is behind the mat. An arrow; a pencil while
## there isn't enough money for the room in the hand, which a click would pencil in; and for a
## moment the glove that wags its finger: no. While the hand has hold of City Hall's paper it is the glove.

const U: UiSettings = preload("res://data/ui.tres")
const ARROW: Array[Vector2] = [Vector2(0, 0), Vector2(0, 24), Vector2(6, 18), Vector2(11, 28),
		Vector2(15, 26), Vector2(10, 16), Vector2(18, 16)]
## Along the pencil, from its tip: how far the lead, the wood, the paint, the ring and the
## rubber go.
const PENCIL: Array[float] = [5.0, 14.0, 44.0, 49.0, 57.0]
const PENCIL_HALF := 7.0
const PENCIL_COLORS: Array[Color] = [Color("2b2622"), Color("ecd3a4"), Color("f0bd2f"), Color("a9adb0"), Color("e58f86")]

var settings: DollhouseSettings

var is_pencil := false:
	set(on):
		if on != is_pencil:
			is_pencil = on
			queue_redraw()

## The hand has hold of something.
var is_glove := false:
	set(on):
		is_glove = on
		queue_redraw()

var _wagging := 0.0   # runs down while the glove says no


func _init(s: DollhouseSettings) -> void:
	settings = s
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## No: a glove stands in for the pointer and wags its finger.
func wag() -> void:
	create_tween().tween_method(func(left: float) -> void:
		_wagging = left
		queue_redraw(), 1.0, 0.0, settings.price_jump_seconds)


func _draw() -> void:
	var glove := U.teach_size
	if is_glove:
		draw_texture_rect(U.glove_texture, Rect2(-glove * settings.glove_hold, glove), false)
	elif _wagging > 0.0:
		draw_set_transform(Vector2(0.0, glove.y), sin(_wagging * TAU * settings.wag_swings) * settings.wag_angle)
		draw_texture_rect(U.glove_texture, Rect2(Vector2(-glove.x * 0.45, -glove.y), glove), false)
	elif is_pencil:
		_draw_pencil()
	else:
		var arrow := PackedVector2Array(ARROW)
		draw_colored_polygon(arrow, Color.WHITE)
		arrow.append(arrow[0])
		draw_polyline(arrow, Color.BLACK, 2.0)


func _draw_pencil() -> void:
	draw_set_transform(Vector2.ZERO, deg_to_rad(settings.pencil_degrees))
	var from := 0.0
	for k in PENCIL.size():
		var to := PENCIL[k]
		var a := PENCIL_HALF * minf(from / PENCIL[1], 1.0)
		var b := PENCIL_HALF * minf(to / PENCIL[1], 1.0)
		var part := PackedVector2Array([Vector2(from, -a), Vector2(to, -b), Vector2(to, b), Vector2(from, a)])
		if a <= 0.0:
			part.remove_at(3)
		draw_colored_polygon(part, PENCIL_COLORS[k])
		from = to
	draw_polyline(PackedVector2Array([Vector2.ZERO, Vector2(PENCIL[1], -PENCIL_HALF), Vector2(from, -PENCIL_HALF),
			Vector2(from, PENCIL_HALF), Vector2(PENCIL[1], PENCIL_HALF), Vector2.ZERO]), Color.BLACK, 1.5, true)
	draw_set_transform(Vector2.ZERO)
