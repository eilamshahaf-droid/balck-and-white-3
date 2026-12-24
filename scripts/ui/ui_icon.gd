class_name UiIcon
extends Control
## A small picture that stands for one word everywhere on the desk (the UI brief for the whole
## district): a sheet for paperwork, a magnet for the pull, somebody with a hat for level 2,
## dashed for whoever is missing. On the tape strip it is a node; other papers draw it
## themselves (`draw_on`) or write it between their words (IconText).

enum Kind { PAPERWORK, MONEY, REP, PULL, PERSON, SKILLED, MISSING, MISSING_SKILLED, POST, LAUNDRY, ARROW,
		HOUSE, FIXER, PENCIL, TICK, HAND, EYE, LOCK, KEY, SHUT_EYE, CLOCK }

const S: UiSettings = preload("res://data/ui.tres")

var kind := Kind.PAPERWORK


func _init(k: Kind = Kind.PAPERWORK) -> void:
	kind = k
	custom_minimum_size = Vector2.ONE * S.icon_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_on(self, kind, Rect2(Vector2.ZERO, Vector2.ONE * S.icon_size))


## Icon `k` drawn on any `canvas` in the middle of `r` (from its own _draw), as large as fits.
static func draw_on(canvas: CanvasItem, k: Kind, r: Rect2) -> void:
	var picture := S.icon(k)
	var shape := picture.get_size()
	var fit := shape * minf(r.size.x / shape.x, r.size.y / shape.y)
	canvas.draw_texture_rect(picture, Rect2(r.get_center() - fit / 2.0, fit), false)


## Icon `k` crossed out: that is what is missing here.
static func draw_crossed(canvas: CanvasItem, k: Kind, r: Rect2, paper: Color) -> void:
	draw_on(canvas, k, r)
	var from := Vector2(r.position.x, r.end.y)
	var to := Vector2(r.end.x, r.position.y)
	canvas.draw_line(from, to, paper, 7.0, true)
	canvas.draw_line(from, to, S.ink, 3.0, true)
