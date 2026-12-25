class_name PayScrap
extends Control
## The headquarters' holiday pay, which City Hall pays by mistake, on a line of tape hanging under the
## money it is part of. It hangs there only when there is news: the first time who sends it and why, once a block is
## missed how long it goes on, then its last seconds, and at the end for a moment what is gone (`gone_left`; Hud
## shows it in the rate). In between it is part of what comes in, and the note under the hand names it (`extra`).

const S: UiSettings = preload("res://data/ui.tres")
const E: EconomySettings = preload("res://data/economy.tres")

var economy: Economy
## Seconds it still says that they noticed.
var gone_left := 0.0

var _open := S.pay_open_seconds   # seconds the whole sentence is still there
var _lines: Array[String] = []    # with what is a number between bars
var _loss := 0.0

@onready var _font: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	top_level = true
	visible = false
	economy.pay_noticed.connect(func(_seconds: float) -> void: _open = S.pay_notice_seconds)
	economy.pay_ended.connect(func() -> void:
		gone_left = S.pay_gone_seconds
		_loss = _amount_now(true))


func _process(delta: float) -> void:
	if visible and economy.in_city:
		_open -= delta
	gone_left -= delta


## It was read already (a city that was filed after that).
func set_seen() -> void:
	_open = 0.0


## What the note about the money says of it.
func extra() -> String:
	if not economy.is_paying():
		return ""
	var noticed := economy.pay_left < INF
	return S.pay_extra % _amount_now(noticed) + (S.pay_extra_ends % clock(economy.pay_left) if noticed else "")


## Write it as it stands and hang it at `at`.
func refresh(at: Vector2) -> void:
	visible = gone_left > 0.0 or economy.is_paying() and (_open > 0.0 or economy.pay_left <= S.pay_last)
	if not visible:
		return
	var lines: Array[String] = []
	if not economy.is_paying():
		lines.assign([S.pay_gone, S.pay_lost % _loss])
	else:
		var noticed := economy.pay_left < INF
		var amount := _amount_now(noticed)
		if _open > 0.0:
			lines.assign([S.pay_says, S.pay_mistake % amount])
			if noticed:
				lines[1] = S.pay_notice % [amount, clock(economy.pay_left)]
		else:
			lines.append(S.pay_short % [amount, clock(economy.pay_left)])
	global_position = at + Vector2(0.0, S.money_row_down)
	if lines == _lines:
		return
	_lines = lines
	var wide := 0.0
	for line in _lines:
		wide = maxf(wide, _write(line, Vector2.ZERO, false))
	size = Vector2(wide + S.money_row_pad * 2.0, S.money_row_high + S.money_row_line * (_lines.size() - 1))
	queue_redraw()


func _draw() -> void:
	Ink.hang(self, Vector2(S.money_row_pad * 2.0, 0.0), S.money_row_down)
	Ink.paper(self, Rect2(Vector2.ZERO, size), S.tape_color)
	for k in _lines.size():
		_write(_lines[k], Vector2(S.money_row_pad, S.money_row_base + S.money_row_line * k), true)


## One line, what stands between bars in the numbers' type; how wide it is.
func _write(line: String, at: Vector2, on: bool) -> float:
	var parts := line.split("|")
	var last := economy.is_paying() and economy.pay_left <= S.pay_red
	var x := at.x
	for k in parts.size():
		var font := _number if k % 2 else _font
		if on:
			draw_string(font, Vector2(x, at.y), parts[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.money_row_font,
					S.red if last and k == 3 or not economy.is_paying() and k == 1 else S.ink)
		x += font.get_string_size(parts[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.money_row_font).x
	return x - at.x


## What they overpay a second: once they notice, the headquarters pays its own bills too.
func _amount_now(noticed: bool) -> float:
	return E.holiday_pay + (economy.headquarters_bills() if noticed else 0.0)


## "1:07".
static func clock(seconds: float) -> String:
	var whole := ceili(seconds)
	return "%d:%02d" % [floori(whole / 60.0), whole % 60]


static func money_a_second(rate: float) -> String:
	return "$0/s" if is_zero_approx(snappedf(rate, 0.1)) else "%s$%.1f/s" % ["+" if rate > 0.0 else "−", absf(rate)]


## What a house comes to: only one that costs more than it brings speaks of costs.
static func brings(rate: float) -> String:
	return "loses $%.1f/s" % -rate if snappedf(rate, 0.1) < 0.0 else money_a_second(rate)


## The same number beside a picture of a sheet.
static func pages_a_second(rate: float) -> String:
	return paperwork_a_second(rate).replace(" paper", "")


static func paperwork_a_second(rate: float) -> String:
	return "0 paper/s" if is_zero_approx(snappedf(rate, 0.1)) else "%s%.1f paper/s" % ["+" if rate > 0.0 else "−", absf(rate)]
