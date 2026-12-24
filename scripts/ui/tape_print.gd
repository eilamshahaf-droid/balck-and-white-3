class_name TapePrint
extends RefCounted
## City Hall's red tape drawn on the screen: printed strips, straight or as a waving end.

const I: InspectorSettings = preload("res://data/inspectors.tres")
const S: UiSettings = preload("res://data/ui.tres")


## A printed strip `wide` pixels wide from `from` to `to`, `turn` radians and `at` further on.
static func strip(on: CanvasItem, from: Vector2, to: Vector2, wide: float, at := Vector2.ZERO, turn := 0.0) -> void:
	var along := to - from
	on.draw_set_transform_matrix(Transform2D(turn, at) * Transform2D(along.angle(), (from + to) / 2.0))
	var long := along.length()
	on.draw_rect(Rect2(-long / 2.0 + 2.0, -wide / 2.0 + 3.0, long, wide), S.paper_shadow)
	var picture := I.tape_print.get_size()
	var each := wide * picture.x / picture.y
	var n := maxi(roundi(long / each), 1)   # whole words only: a little wider or narrower
	for k in n:
		on.draw_texture_rect(I.tape_print, Rect2(-long / 2.0 + long / n * k, -wide / 2.0, long / n, wide), false)
	on.draw_set_transform(Vector2.ZERO)


## Two strips crossed over `r`, whole inside it.
static func cross(on: CanvasItem, r: Rect2, wide: float) -> void:
	var inner := r.grow(-wide * 0.5)
	strip(on, inner.position, inner.end, wide)
	strip(on, Vector2(inner.position.x, inner.end.y), Vector2(inner.end.x, inner.position.y), wide)


## A loose end along `points`, cut like a flag where it stops.
static func loose(on: CanvasItem, points: PackedVector2Array, wide: float) -> void:
	on.draw_set_transform(Vector2(2.0, 4.0))
	on.draw_polyline(points, S.paper_shadow, wide, true)
	on.draw_set_transform(Vector2.ZERO)
	on.draw_polyline(points, S.red_tape, wide, true)
	var last := points[-1]
	var way := (last - points[-2]).normalized()
	var side := way.orthogonal() * wide / 2.0
	for k: float in [-1.0, 1.0]:
		on.draw_colored_polygon(PackedVector2Array([last + side * k, last + side * k + way * wide * 0.7, last]), S.red_tape)
		var line := PackedVector2Array()
		for p in points.size():
			var to := points[mini(p + 1, points.size() - 1)] - points[maxi(p - 1, 0)]
			line.append(points[p] + to.normalized().orthogonal() * wide * 0.37 * k)
		on.draw_polyline(line, Color(S.note_paper, 0.8), maxf(wide * 0.06, 1.0), true)
