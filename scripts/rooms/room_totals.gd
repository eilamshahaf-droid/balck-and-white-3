class_name RoomTotals
extends Control
## The index card in the room editor: what this building's rooms come to and what the
## Committee has and can keep. With a room in the hand, or one about to be taken out,
## each number shows what it would become. It writes each line on the card's ruled lines.

const U: UiSettings = preload("res://data/ui.tres")

## What the hand would do now: a room more or a room less, and what is paid or paid back.
class Change:
	var kind: RoomKind
	## 1 to fit it, -1 to take it out.
	var way := 1
	var money := 0.0
	var paperwork := 0.0


var settings: DollhouseSettings
var rooms: Rooms
var followers: Followers
var treasury: Treasury
var faith: Faith
var population: Population

var _lines: Array[String] = []
var _heads: Array[int] = []    # lines that are headings
var _reds: Array[int] = []     # lines that say something is wrong

@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _body_size: int = get_theme_font_size(&"font_size", &"SlipText")
@onready var _head: Font = get_theme_font(&"font", &"FormHeader")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Write the card for building `index`, with `change` (or null) under the hand.
func refresh(index: int, change: Change) -> void:
	var t := rooms.totals_of(index)
	var plan := change.kind if change else RoomKind.new()
	var by := change.way if change else 1
	# A place with no room in it is a plain flat, so a room's own homes come on top of that.
	var housed := (plan.followers - plan.cells.size() * rooms.settings.followers_per_cell) * by \
			if change else 0
	var before := _lines.duplicate()
	_lines.clear()
	_heads.clear()
	_reds.clear()
	_title("This building")
	_lines.append("Followers  %d of %s" % [followers.count_of(index), _to(followers.room_of(index), housed)])
	if t.sellers + plan.sellers > 0:
		_lines.append("Sellers  %d of %s" % [followers.sellers_in(index), _to(t.sellers, plan.sellers * by)])
	if t.clerks + plan.clerks > 0:
		_lines.append("Clerks  %d of %s" % [followers.clerks_in(index), _to(t.clerks, plan.clerks * by)])
	if t.impression + plan.impression > 0.0:
		_lines.append("Impression nearby  +%s" % _to(roundi(t.impression), roundi(plan.impression) * by))
	if t.security + plan.security > 0:
		_lines.append("Security  %s" % _to(t.security, plan.security * by))
	if t.upkeep + plan.upkeep > 0.0:
		_lines.append("Upkeep  $%s / min" % _to(roundi(t.upkeep), roundi(plan.upkeep) * by))
	var short := maxi(t.clerks - followers.clerks_in(index), 0) \
			+ maxi(t.sellers - followers.sellers_possible(index), 0)
	if short > 0:
		_reds.append(_lines.size())
		_lines.append("%d more must live here to work" % short)
	_lines.append("")
	_title("The Committee")
	_lines.append("Money  $%s of $%s" % [
			_to(floori(treasury.money), roundi(change.money) if change else 0, "$"),
			_to(roundi(followers.money_cap()), roundi(plan.money_cap) * by, "$")])
	_lines.append("Paperwork  %s of %s" % [
			_to(floori(faith.belief_pool), roundi(change.paperwork) if change else 0),
			_to(roundi(followers.paperwork_cap()), roundi(plan.paperwork_cap) * by)])
	_lines.append("Reps out  %d of %s" % [population.reps_out, _to(followers.rep_cap(), plan.reps * by)])
	if _lines != before:
		custom_minimum_size.y = settings.card_top + _lines.size() * settings.line_height + settings.card_foot
		queue_redraw()


## `now`, and what it becomes with `more`.
func _to(now: int, more: int, coin := "") -> String:
	return "%d → %s%d" % [now, coin, now + more] if more != 0 else str(now)


func _title(text: String) -> void:
	_heads.append(_lines.size())
	_lines.append(text.to_upper())


func _draw() -> void:
	var card := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(Vector2(3, 5), size), settings.shadow)
	draw_rect(card, settings.card)
	draw_rect(card, settings.paper_edge, false, 1.0)
	for k in _lines.size():
		var y := settings.card_top + (k + 1) * settings.line_height
		var after_head := _heads.has(k)
		draw_line(Vector2(0.0, y), Vector2(size.x, y),
				settings.rule_red if after_head else settings.rule_blue, 1.5 if after_head else 1.0)
		draw_string(_head if after_head else _body, Vector2(settings.card_left, y - 5.0), _lines[k],
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, _body_size, U.red if _reds.has(k) else U.ink)
