class_name HousePicture
extends RefCounted
## A building as a small flat dollhouse: its rooms in the colours of their kinds, the stairs,
## and white where nothing is planned. On the tag of a house, on its sign and in the lists
## of plans, so that one house can be told from another.

const S: UiSettings = preload("res://data/ui.tres")


## Draw `layout` over `r`, roof and all.
static func draw(on: CanvasItem, r: Rect2, layout: BuildingLayout) -> void:
	var roof := S.house_roof
	on.draw_rect(Rect2(r.position - Vector2(3.0, 0.0), Vector2(r.size.x + 6.0, roof)), S.ink)
	var inside := Rect2(r.position + Vector2(0.0, roof), r.size - Vector2(0.0, roof))
	var cell := inside.size / Vector2(layout.columns, layout.rows)
	for y in layout.rows:
		for x in layout.columns:
			var at := Rect2(Vector2(inside.position.x + x * cell.x, inside.end.y - (y + 1) * cell.y), cell)
			var piece := layout.piece_at(Vector2i(x, y))
			var stairs := layout.is_stairs(Vector2i(x, y))
			on.draw_rect(at, piece.kind.color if piece else (S.house_stairs if stairs else S.house_empty))
			if stairs:
				var step := cell / 3.0
				on.draw_polyline(PackedVector2Array([Vector2(at.position.x, at.end.y), Vector2(at.position.x + step.x, at.end.y),
						Vector2(at.position.x + step.x, at.end.y - step.y), Vector2(at.end.x - step.x, at.end.y - step.y),
						Vector2(at.end.x - step.x, at.position.y + step.y), Vector2(at.end.x, at.position.y + step.y)]),
						S.house_step, 1.5)
	# A line wherever one room ends and another begins.
	for y in layout.rows:
		for x in layout.columns:
			var piece := layout.piece_at(Vector2i(x, y))
			var at := Vector2(inside.position.x + x * cell.x, inside.end.y - (y + 1) * cell.y)
			if x > 0 and (piece == null or piece != layout.piece_at(Vector2i(x - 1, y))):
				on.draw_line(at, at + Vector2(0.0, cell.y), S.ink, 1.0)
			if y + 1 < layout.rows and (piece == null or piece != layout.piece_at(Vector2i(x, y + 1))):
				on.draw_line(at, at + Vector2(cell.x, 0.0), S.ink, 1.0)
	on.draw_rect(inside, S.ink, false, 2.0)
