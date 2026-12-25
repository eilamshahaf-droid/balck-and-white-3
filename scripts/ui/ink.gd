class_name Ink
extends RefCounted
## Small things drawn the same way all over the desk: a sheet of paper to read, which lies flat, a torn scrap
## with news, one to press, which has a thick lower edge, and a bar that is solid for what is done and hatched for what would be added.

const S: UiSettings = preload("res://data/ui.tres")
const HATCH := 6.0   # pixels between two hatching lines


static func paper(on: CanvasItem, r: Rect2, color: Color, edge := Color.TRANSPARENT) -> void:
	on.draw_rect(r, color)
	on.draw_rect(r, edge if edge.a > 0.0 else Color(S.ink, S.paper_edge * color.a), false, 1.5 if edge.a > 0.0 else 1.0)


## A torn scrap with something to read on it: no straight end, no outline. Nothing happens when it is pressed.
static func torn(on: CanvasItem, r: Rect2, color: Color) -> void:
	var rag := S.torn_edge
	on.draw_colored_polygon(PackedVector2Array([r.position + Vector2(-rag * 0.4, r.size.y * 0.1), r.position + Vector2(rag, 0.0),
			Vector2(r.end.x - rag * 0.6, r.position.y + rag * 0.25), Vector2(r.end.x + rag, r.position.y + r.size.y * 0.3),
			Vector2(r.end.x - rag * 0.2, r.position.y + r.size.y * 0.55), Vector2(r.end.x + rag * 0.5, r.end.y - rag * 0.2),
			Vector2(r.position.x + rag * 0.5, r.end.y), Vector2(r.position.x - rag, r.position.y + r.size.y * 0.62)]), color)


## What a click does something with: it stands on a thick darker edge and sinks into it while it is pressed,
## `hot` under the hand. Returns where its face lies now.
static func button(on: CanvasItem, r: Rect2, color: Color, hot := false, edge := S.ink) -> Rect2:
	var down := S.button_sinks if hot and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else 0.0
	var whole := Rect2(r.position + Vector2(0.0, down), r.size + Vector2(0.0, S.button_edge - down))
	var face := Rect2(whole.position, r.size)
	on.draw_rect(whole, color.darkened(S.button_dark))
	on.draw_rect(face, color)
	on.draw_rect(whole, edge, false, 1.5)
	return face


## A string from a label down to a brass dot on the roof it is about.
static func tie(on: CanvasItem, from: Vector2, roof: Vector2) -> void:
	on.draw_line(from, roof, S.string_color, 2.5, true)
	on.draw_circle(roof, 5.0, S.ink, true, -1.0, true)
	on.draw_circle(roof, 3.5, S.string_color, true, -1.0, true)


## The thread something hangs by, from the edge `down` pixels over it to `at`.
static func hang(on: CanvasItem, at: Vector2, down: float) -> void:
	on.draw_line(at - Vector2(0.0, down), at, S.string_color, 2.0, true)


## The same under all paper, for `desk`, which is drawing.
static func tie_under(desk: Control, from: Vector2, roof: Vector2) -> void:
	UnderPaper.add(desk, func(low: CanvasItem) -> void: tie(low, from, roof))


## The wooden stick of a sign, from the roof at `foot` to its `head`, under all paper.
static func picket(desk: Control, foot: Vector2, head: Vector2, wide := 5.0) -> void:
	UnderPaper.add(desk, func(low: CanvasItem) -> void:
		low.draw_line(foot, head, S.kraft_edge, wide + 2.0, true)
		low.draw_line(foot, head, S.picket_wood, wide, true))


## The stick a pin stands on, from `r` to the `roof` under it or beside it.
static func stick(on: Control, r: Rect2, roof: Vector2) -> void:
	tie_under(on, Vector2(clampf(roof.x, r.position.x + 6.0, r.end.x - 6.0), r.end.y - 2.0 if roof.y > r.end.y else r.get_center().y), roof)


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


## A dashed line round `r`: something that isn't there yet, or can't be had now.
static func dashed(on: CanvasItem, r: Rect2, color: Color, wide := 2.0, dash := 7.0) -> void:
	var corners := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	for k in 4:
		on.draw_dashed_line(corners[k], corners[(k + 1) % 4], color, wide, dash)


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
