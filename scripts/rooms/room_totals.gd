class_name RoomTotals
extends Control
## The index card in the room editor: what this building's rooms come to and what the
## Committee has and can keep. With a room in the hand, or one about to be taken out,
## each number shows what it would become. It writes each line on the card's ruled lines.

const U: UiSettings = preload("res://data/ui.tres")

## What the hand would do now: a room more or a room less, and what is paid or paid back.
class Change:
	var kind: RoomKind
	## The piece of it to take out; null to fit a new one.
	var piece: BuildingLayout.Piece
	var money := 0.0
	var paperwork := 0.0


var settings: DollhouseSettings
var rooms: Rooms
var economy: Economy
var treasury: Treasury
var faith: Faith

var _lines: Array[String] = []
var _heads: Array[int] = []    # lines that are headings

@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _body_size: int = get_theme_font_size(&"font_size", &"SlipText")
@onready var _head: Font = get_theme_font(&"font", &"FormHeader")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Write the card for building `index`, with `change` (or null) under the hand.
func refresh(index: int, change: Change) -> void:
	var sum := economy.sum_of(index)
	var now := economy.plan(index)
	var then := now
	if change:
		then = economy.plan(index, change.kind if change.piece == null else null, change.piece)
	var before := _lines.duplicate()
	_lines.clear()
	_heads.clear()
	_title("This building")
	var residents := str(now.residents) if sum.residents == now.residents \
			else "%d of %d" % [sum.residents, now.residents]
	_lines.append("Residents  %s" % (residents if change == null else _to(now.residents, then.residents)))
	_lines.append("Working  %s" % _to(now.working, then.working))
	if now.homes_lacking + then.homes_lacking > 0:
		_lines.append("Homes missing something  %s" % _to(now.homes_lacking, then.homes_lacking))
	if now.jobs - now.working + then.jobs - then.working > 0:
		_lines.append("Workers missing  %s" % _to(now.jobs - now.working, then.jobs - then.working))
	_lines.append(PayScrap.money_a_second(sum.money - sum.upkeep))
	_lines.append(PayScrap.paperwork_a_second(sum.paperwork - sum.upkeep_paperwork))
	_lines.append("")
	_title("The Committee")
	var money := floori(treasury.money)
	var sheets := floori(faith.belief_pool)
	_lines.append("Money  %s of %d" % [_to(money, money + roundi(change.money) if change else money),
			roundi(Economy.S.money_cap)])
	_lines.append("  " + PayScrap.money_a_second(economy.money_rate))
	_lines.append("Paperwork  %s of %d" % [_to(sheets, sheets + roundi(change.paperwork) if change else sheets),
			roundi(Economy.S.paperwork_cap)])
	_lines.append("  " + PayScrap.paperwork_a_second(economy.paperwork_rate))
	if _lines != before:
		custom_minimum_size.y = settings.card_top + _lines.size() * settings.line_height + settings.card_foot
		queue_redraw()


## `now`, and what it becomes.
func _to(now: int, then: int) -> String:
	return "%d → %d" % [now, then] if then != now else str(now)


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
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, _body_size, U.ink)
