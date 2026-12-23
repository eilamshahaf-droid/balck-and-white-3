class_name Ink
extends RefCounted
## Small things drawn the same way all over the desk: a sheet of paper with its shadow,
## and a bar that is solid for what is done and hatched for what would be added.

const S: UiSettings = preload("res://data/ui.tres")
const EDGE := 6.0    # pixels a label keeps from the screen's edge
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


## Label `r` slid sideways until it is whole: inside `screen`, and clear of `beside` (which may
## be empty) on the side where it already shows more.
static func whole(r: Rect2, screen: Rect2, beside: Rect2) -> Rect2:
	if beside.has_area() and r.intersects(beside):
		r.position.x = beside.end.x + EDGE if r.get_center().x > beside.get_center().x \
				else beside.position.x - EDGE - r.size.x
	r.position.x = clampf(r.position.x, screen.position.x + EDGE,
			maxf(screen.end.x - EDGE - r.size.x, screen.position.x + EDGE))
	return r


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


## The dashed outline of a clothes-peg person who isn't there, standing at `foot`.
static func missing_peg(on: CanvasItem, foot: Vector2, tall: float, color := S.ink, dash := 3.0) -> void:
	var wide := tall * 0.36
	var body := Rect2(foot - Vector2(wide / 2.0, tall * 0.62), Vector2(wide, tall * 0.62))
	var corners := PackedVector2Array([body.position, Vector2(body.end.x, body.position.y),
			body.end, Vector2(body.position.x, body.end.y)])
	for k in 4:
		on.draw_dashed_line(corners[k], corners[(k + 1) % 4], color, 1.5, dash)
	var head := foot - Vector2(0.0, tall * 0.82)
	for k in 6:
		var from := TAU * k / 6.0
		on.draw_arc(head, wide * 0.52, from, from + TAU / 10.0, 4, color, 1.5, true)
