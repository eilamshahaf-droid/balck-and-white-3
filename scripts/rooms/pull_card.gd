class_name PullCard
extends Control
## The pull of all your homes, on its own card in the room editor: this is what ties the
## house to the block across the street. A bar with a mark for each building of the block
## being won, hatched for what the people still moving in and the room in the hand would add,
## and what that would do.

const U: UiSettings = preload("res://data/ui.tres")

var settings: DollhouseSettings
var economy: Economy
var districts: Districts
var pull: Pull
var inspectors: Inspectors
var cards: WishCards   # the picture and the price of what a block waits for

var _more := 0.0   # points the room in the hand would add (or take)
var _is_change := false   # is there one, or one the hand would take out

@onready var _head: Font = get_theme_font(&"font", &"FormHeader")
@onready var _number: Font = get_theme_font(&"font", &"Number")
@onready var _body: Font = get_theme_font(&"font", &"Label")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = settings.pull_size


## Write it again, with `more` points for the room in the hand: with a `change` under way an arrow says what
## that does, without one who is still moving in.
func refresh(more: float, change: bool) -> void:
	_more = more
	_is_change = change
	queue_redraw()


func _draw() -> void:
	Ink.paper(self, Rect2(Vector2.ZERO, size), settings.pull_paper, settings.paper_edge)
	var left := settings.card_left
	var target := pull.target
	var both := pull.targets.size() > 1
	var title := settings.pull_none if districts.has_closed() else settings.pull_all
	if target >= 0:
		title = settings.pull_both if both else settings.pull_title % districts.block_name(target)
	draw_string(_head, Vector2(left, 32.0), title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT,
			size.x - left * 2.0, 16, U.ink)
	var now := economy.points_to_be if _is_change else economy.points
	var will := economy.points_to_be + _more
	var sum := str(roundi(now)) if roundi(will) == roundi(now) else "%d → %d" % [roundi(now), roundi(will)]
	IconText.draw(self, Vector2(left, 62.0), "{pull} " + sum, _number, 24, U.ink)
	if target < 0:
		return
	if both:
		var wide := (size.x - left * 2.0 - settings.pull_gap) / 2.0
		for k in 2:
			_draw_half(pull.targets[k], Rect2(left + k * (wide + settings.pull_gap), 76.0, wide, 20.0), will)
		return
	var marks := districts.block_members(target).size()
	var whole := pull.whole_price()
	var bar := Rect2(left, 76.0, size.x - left * 2.0, 20.0)
	Ink.bar(self, bar, now / whole, will / whole, U.freedom)
	draw_string(_body, Vector2(left, 60.0), settings.pull_joined % [districts.joined_in(target), marks],
			HORIZONTAL_ALIGNMENT_RIGHT, size.x - left * 2.0, 16, U.ink)
	_mark(bar, target)
	IconText.draw(self, Vector2(left, 122.0), _said(target), _body, 16, U.ink)


## One of two blocks: what it has of the pull and would have, and its name.
func _draw_half(block: int, bar: Rect2, will: float) -> void:
	var whole := pull.whole_price(block)
	Ink.bar(self, bar, pull.share_of(block) / whole, pull.share_of(block, will) / whole, U.freedom)
	_mark(bar, block)
	draw_string(_body, Vector2(bar.position.x, 116.0), districts.block_name(block), HORIZONTAL_ALIGNMENT_LEFT,
			bar.size.x, 16, U.ink)
	if pull.wishes.holds_back(block):
		var picture := Rect2(Vector2(bar.position.x, 121.0), settings.pull_wish)
		cards.draw_picture(self, picture, pull.wishes.of(block).kind)
		draw_rect(picture, U.ink, false, 1.0)
		IconText.draw(self, Vector2(picture.end.x + 6.0, 136.0), cards.help.price(block), _body, 16, U.ink)
	else:
		IconText.draw(self, Vector2(bar.position.x, 136.0), "{pull}" + pull.words(block), _body, 16, U.ink)


## A part of `bar` for every building of `block`, with a tick where it has come over.
func _mark(bar: Rect2, block: int) -> void:
	var marks := districts.block_members(block).size()
	for k in districts.joined_in(block):
		var mid := Vector2(bar.position.x + bar.size.x * (k + 0.5) / marks, bar.get_center().y)
		draw_polyline(PackedVector2Array([mid + Vector2(-6.0, 0.0), mid + Vector2(-2.0, 5.0),
				mid + Vector2(7.0, -6.0)]), U.ink, 2.5, true)
	for k in range(1, marks):
		var x := bar.position.x + bar.size.x * k / marks
		draw_line(Vector2(x, bar.position.y), Vector2(x, bar.end.y), U.ink, 1.5)


func _said(target: int) -> String:
	if pull.wishes.holds_back(target):
		return pull.words(target)
	var needed := pull.needed_for(target)
	var short := needed - economy.points_to_be - _more
	if short > 0.0:
		return settings.pull_more % ceili(short)
	if economy.points < needed:
		return settings.pull_moving
	return settings.pull_watched if inspectors.is_watching() else settings.pull_joins
