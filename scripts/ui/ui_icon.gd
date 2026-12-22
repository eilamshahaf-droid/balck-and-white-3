class_name UiIcon
extends Control
## A small icon on the tape strip: drawn in flat shapes so it stays sharp when small
## (paperwork, a follower, a building), or a picture from the settings (a sewing button
## for money, a push pin for Reps).

enum Kind { PAPERWORK, MONEY, FOLLOWER, REP, BUILDING }

const S: UiSettings = preload("res://data/ui.tres")

var kind := Kind.PAPERWORK


func _init(k: Kind = Kind.PAPERWORK) -> void:
	kind = k
	custom_minimum_size = Vector2.ONE * S.icon_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_on(self, kind, Rect2(Vector2.ZERO, Vector2.ONE * S.icon_size))


## Icon `k` drawn on any `canvas` in the square `r` (from its own _draw).
static func draw_on(canvas: CanvasItem, k: Kind, r: Rect2) -> void:
	var o := r.position
	var s := r.size.x
	match k:
		Kind.MONEY:
			canvas.draw_texture_rect(S.coin_texture, r, false)
		Kind.REP:
			var w := s * S.pin_texture.get_width() / S.pin_texture.get_height()
			canvas.draw_texture_rect(S.pin_texture, Rect2(o + Vector2((s - w) / 2.0, 0), Vector2(w, s)), false)
		Kind.PAPERWORK:
			var sheet := Rect2(o + Vector2(0.18, 0.08) * s, Vector2(0.64, 0.84) * s)
			canvas.draw_rect(sheet, Color.WHITE)
			canvas.draw_rect(sheet, S.ink, false, 1.5)
			for i in 4:
				var y := s * (0.3 + i * 0.15)
				canvas.draw_line(o + Vector2(s * 0.3, y), o + Vector2(s * 0.7, y), S.muted, 1.0)
		Kind.FOLLOWER:
			canvas.draw_circle(o + Vector2(0.5, 0.25) * s, s * 0.17, S.ink)
			canvas.draw_colored_polygon(PackedVector2Array([
					o + Vector2(0.28, 0.95) * s, o + Vector2(0.34, 0.48) * s,
					o + Vector2(0.66, 0.48) * s, o + Vector2(0.72, 0.95) * s]), S.ink)
		Kind.BUILDING:
			var front := Rect2(o + Vector2(0.15, 0.1) * s, Vector2(0.7, 0.85) * s)
			canvas.draw_rect(front, S.red.darkened(0.2))
			for y in 3:
				for x in 2:
					canvas.draw_rect(Rect2(o + Vector2(0.27 + x * 0.27, 0.2 + y * 0.24) * s, Vector2(0.18, 0.14) * s),
							Color(1.0, 0.9, 0.6))
