class_name Ink
extends RefCounted
## Small things drawn the same way all over the desk: a sheet of paper with its shadow,
## and a bar that is solid for what is done and hatched for what would be added.

const S: UiSettings = preload("res://data/ui.tres")
const HATCH := 6.0   # pixels between two hatching lines


static func paper(on: CanvasItem, r: Rect2, color: Color, edge := Color.TRANSPARENT) -> void:
	on.draw_rect(Rect2(r.position + Vector2(2, 4), r.size), S.paper_shadow)
	on.draw_rect(r, color)
	if edge.a > 0.0:
		on.draw_rect(r, edge, false, 1.5)


## A string from a label down to a brass dot on the roof it is about.
static func tie(on: CanvasItem, from: Vector2, roof: Vector2) -> void:
	on.draw_line(from, roof, S.string_color, 2.0, true)
	on.draw_circle(roof, 6.0, S.ink)
	on.draw_circle(roof, 5.0, S.brass)


## A bar over `r`, `done` of it (0 to 1) solid and up to `would` hatched.
static func bar(on: CanvasItem, r: Rect2, done: float, would := 0.0, ink := S.ink) -> void:
	on.draw_rect(r, S.note_paper.lightened(0.5))
	var from := r.position.x + r.size.x * clampf(done, 0.0, 1.0)
	on.draw_rect(Rect2(r.position, Vector2(from - r.position.x, r.size.y)), ink)
	var to := r.position.x + r.size.x * clampf(would, 0.0, 1.0)
	var x := from
	while x < to:
		# Leaning strokes, cut off where the hatched part ends.
		var lean := minf(r.size.y * 0.6, to - x)
		on.draw_line(Vector2(x, r.end.y), Vector2(x + lean, r.end.y - lean / 0.6), ink, 2.0, true)
		x += HATCH
	on.draw_rect(r, S.ink, false, 2.0)
