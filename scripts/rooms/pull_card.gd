class_name PullCard
extends Control
## The pull of all your homes, on its own card in the room editor: this is what ties the
## house to the block across the street. A bar with a mark for each building of the block
## being won, hatched for what the room in the hand would add, and what that would do.

const U: UiSettings = preload("res://data/ui.tres")

var settings: DollhouseSettings
var economy: Economy
var districts: Districts
var pull: Pull
var inspectors: Inspectors

var _more := 0.0   # points the room in the hand would add (or take)

@onready var _head: Font = get_theme_font(&"font", &"FormHeader")
@onready var _number: Font = get_theme_font(&"font", &"Number")
@onready var _body: Font = get_theme_font(&"font", &"Label")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = settings.pull_size


## Write it again, with `more` points for the room in the hand.
func refresh(more: float) -> void:
	_more = more
	queue_redraw()


func _draw() -> void:
	Ink.paper(self, Rect2(Vector2.ZERO, size), settings.pull_paper, settings.paper_edge)
	var left := settings.card_left
	var target := pull.target
	var title := settings.pull_none if target < 0 else settings.pull_title % districts.block_name(target)
	draw_string(_head, Vector2(left, 32.0), title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT,
			size.x - left * 2.0, 16, U.ink)
	var now := economy.points
	var sum := str(roundi(now)) if is_zero_approx(_more) else "%d → %d" % [roundi(now), roundi(now + _more)]
	draw_string(_number, Vector2(left, 62.0), sum, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, U.ink)
	if target < 0:
		return
	var marks := districts.block_members(target).size()
	var whole := pull.whole_price()
	var bar := Rect2(left, 76.0, size.x - left * 2.0, 20.0)
	Ink.bar(self, bar, now / whole, (now + _more) / whole, U.freedom)
	var joined := districts.joined_in(target)
	draw_string(_body, Vector2(left, 60.0), settings.pull_joined % [joined, marks], HORIZONTAL_ALIGNMENT_RIGHT,
			size.x - left * 2.0, 16, U.ink)
	for k in joined:   # a tick in the part of every building that has come over
		var mid := Vector2(bar.position.x + bar.size.x * (k + 0.5) / marks, bar.get_center().y)
		draw_polyline(PackedVector2Array([mid + Vector2(-6.0, 0.0), mid + Vector2(-2.0, 5.0),
				mid + Vector2(7.0, -6.0)]), U.ink, 2.5, true)
	for k in range(1, marks):
		var x := bar.position.x + bar.size.x * k / marks
		draw_line(Vector2(x, bar.position.y), Vector2(x, bar.end.y), U.ink, 1.5)
	draw_string(_body, Vector2(left, 122.0), _said(target), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, U.ink)


func _said(target: int) -> String:
	var short := pull.needed_for(target) - economy.points - _more
	if short > 0.0:
		return settings.pull_more % ceili(short)
	return settings.pull_watched if inspectors.is_watching() else settings.pull_joins
