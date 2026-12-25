class_name RoomTotals
extends Control
## The index card in the room editor: who lives and works in this building and what it brings
## a second; under the line what the Committee has. With a room in the hand, or one about to
## be taken out, each number shows what it would become. A line is there once it has something to
## say. At the foot, what the player saves up for in another house (SavingBar).

## Show the house `index`, where the room that is saved for is.
signal asked(index: int)

const U: UiSettings = preload("res://data/ui.tres")

## What the hand would do now: a room more (or null), the rooms that go, and what is paid or
## paid back.
class Change:
	var adding: RoomKind
	var leaving: Array[BuildingLayout.Piece] = []
	var money := 0.0
	var paperwork := 0.0


var settings: DollhouseSettings
var rooms: Rooms
var economy: Economy
var treasury: Treasury
var faith: Faith
var pencil: Pencil

var _lines: Array[String] = []
var _paper := ""       # the sheets there are, at the end of the last line
var _saving := SavingBar.new()
var _seen := ""         # what tearing the seal has just done to the exposure
var _is_red := false   # City Hall has just taken some

@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_saving.pencil = pencil
	_saving.asked.connect(asked.emit)
	add_child(_saving)


func _own_height() -> float:
	return settings.card_top + _lines.size() * settings.line_height + settings.card_foot


## Write the card for building `index`, with `change` (or null) under the hand.
func refresh(index: int, change: Change) -> void:
	var sum := economy.sum_of(index)
	var now := economy.plan(index)
	var then := now
	if change:
		then = economy.plan(index, change.adding, change.leaving)
	var before := _lines.duplicate()
	var people := "{person} %s" % (_to(now.residents - now.skilled, then.residents - then.skilled)
			if change or sum.residents == now.residents
			else "%d of %d" % [sum.residents - sum.skilled, now.residents - now.skilled])
	if now.skilled + then.skilled > 0:
		people += "   {skilled} %s" % _to(now.skilled, then.skilled)
	# Who is still on the way isn't at work yet.
	var working := _to(now.working, then.working) if change or sum.working == now.working \
			else "%d of %d" % [sum.working, now.working]
	_lines = []
	if _seen != "":
		_lines.append(_seen)
	if now.residents + then.residents > 0:
		_lines.append(people)
	var is_shut := economy.districts.is_unlicensed(index)
	if now.working + then.working > 0 and not is_shut:
		_lines.append(settings.card_working % working)
	if is_shut and now.working + then.working > 0:
		_lines.append("{coin} " + Economy.S.shut_words)
	elif sum.money + sum.upkeep + then.money + then.upkeep > 0.0:
		_lines.append("{coin} " + _rates(sum.money - sum.upkeep, then.money - then.upkeep, change, PayScrap.money_a_second))
	if sum.paperwork + sum.upkeep_paperwork + then.paperwork + then.upkeep_paperwork > 0.0:
		_lines.append("{paper} " + _rates(sum.paperwork - sum.upkeep_paperwork,
				then.paperwork - then.upkeep_paperwork, change, PayScrap.pages_a_second))
	var money := floori(treasury.money)
	var sheets := floori(faith.belief_pool)
	_lines.append("{coin} $%s     " % _to(money, money + roundi(change.money) if change else money))
	var paper := "{paper} %s" % _to(sheets, sheets + roundi(change.paperwork) if change else sheets)
	if _lines != before or paper != _paper:
		_paper = paper
		queue_redraw()
	_saving.refresh()
	_saving.visible = _saving.visible and pencil.saving_for.index != index   # here the room itself says it
	_saving.position = Vector2(settings.card_left - SavingBar.PAD, _own_height() - 10.0)
	custom_minimum_size.y = _own_height() + (_saving.size.y - 6.0 if _saving.visible else 0.0)


## City Hall took paper: its number is red for a moment.
func redden_paper() -> void:
	_is_red = true
	queue_redraw()
	create_tween().tween_callback(func() -> void:
		_is_red = false
		queue_redraw()).set_delay(U.taken_seconds)


## The paper was torn off a floor: what that did is the first line for a moment.
func show_exposure(before: float, after: float) -> void:
	_seen = "{eye} %d%% → %d%%" % [roundi(before * 100.0), roundi(after * 100.0)]
	create_tween().tween_callback(func() -> void: _seen = "").set_delay(settings.seen_seconds)


## `now`, and what it becomes.
func _to(now: int, then: int) -> String:
	return "%d → %d" % [now, then] if then != now else str(now)


func _rates(now: float, then: float, change: Change, said: Callable) -> String:
	var line: String = said.call(now)
	return "%s → %s" % [line, said.call(then)] if change and said.call(then) != line else line


func _draw() -> void:
	draw_rect(Rect2(Vector2(3, 5), size), settings.shadow)
	draw_rect(Rect2(Vector2.ZERO, size), settings.card)
	draw_rect(Rect2(Vector2.ZERO, size), settings.paper_edge, false, 1.0)
	for k in _lines.size():
		var y := settings.card_top + (k + 1) * settings.line_height
		var last := k == _lines.size() - 1
		if last and k > 0:   # what is in hand, under its own line
			draw_line(Vector2(0.0, y - settings.line_height + 6.0), Vector2(size.x, y - settings.line_height + 6.0),
					settings.rule_red, 1.5)
			y += 8.0
		IconText.draw(self, Vector2(settings.card_left, y - 6.0), _lines[k], _number, settings.card_font, U.red if _lines[k] == _seen else U.ink)
		if last:
			IconText.draw(self, Vector2(settings.card_left + IconText.width(_lines[k], _number, settings.card_font),
					y - 6.0), _paper, _number, settings.card_font, U.red if _is_red else U.ink)
