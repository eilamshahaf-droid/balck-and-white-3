class_name PayScrap
extends PanelContainer
## The headquarters' holiday pay, which the screen calls City Hall's mistake, on a scrap hanging
## under the money it is part of: a piece of tape while it runs, City Hall's pink slip for a
## moment once somebody notices, and then how much of what comes in goes with it, and when.

const S: UiSettings = preload("res://data/ui.tres")
const E: EconomySettings = preload("res://data/economy.tres")

var economy: Economy

var _told := 0.0   # seconds the notice still shows
var _header := Label.new()
var _line := Label.new()
var _rest := HBoxContainer.new()   # in how long it is over
var _clock := Label.new()
var _bar := Control.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_level = true
	visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 2)
	add_child(column)
	_header.theme_type_variation = &"PinkHeader"
	_header.text = S.pay_header
	_line.theme_type_variation = &"SlipText"
	for part: Control in [_header, _line, _rest]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(part)
	var word := Label.new()
	word.theme_type_variation = &"SlipText"
	word.text = S.pay_lent_for
	_bar.custom_minimum_size = S.saving_bar
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.draw.connect(_draw_bar)
	for part: Control in [word, _clock, _bar]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rest.add_child(part)
	economy.pay_noticed.connect(func(_seconds: float) -> void: _told = S.pay_notice_seconds)


func _process(delta: float) -> void:
	_told -= delta


func _draw() -> void:
	draw_line(Vector2(S.pay_string * 2.0, -S.pay_string), Vector2(S.pay_string * 2.0, 0.0),
			S.string_color, 2.0, true)


## It empties as the time runs out.
func _draw_bar() -> void:
	var r := Rect2(Vector2.ZERO, S.saving_bar)
	_bar.draw_rect(r, S.house_empty)
	_bar.draw_rect(Rect2(r.position, r.size * Vector2(economy.pay_left / E.notice_seconds, 1.0)), S.red)
	_bar.draw_rect(r, S.ink, false, 1.5)


## Write it as it stands and hang it at `at`.
func refresh(at: Vector2) -> void:
	var noticed := economy.pay_left < INF
	visible = economy.is_paying()
	if not visible:
		return
	var telling := noticed and _told > 0.0
	theme_type_variation = &"PinkForm" if noticed else &"PayTape"
	_header.visible = telling
	_rest.visible = noticed and not telling
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD if telling else TextServer.AUTOWRAP_OFF
	_line.custom_minimum_size.x = S.pay_slip_width if telling else 0.0
	if telling:
		_line.text = S.pay_notice
	elif noticed:
		_line.text = S.pay_lent % (E.holiday_pay + economy.headquarters_bills())
		var left := ceili(economy.pay_left)
		_clock.text = "%d:%02d" % [floori(left / 60.0), left % 60]
		_clock.theme_type_variation = &"NumberDown" if left <= S.pay_lent_red else &"Number"
		_bar.queue_redraw()
	else:
		_line.text = S.pay_runs % E.holiday_pay
	reset_size()
	global_position = at + Vector2(0.0, S.pay_string)
	queue_redraw()


static func money_a_second(rate: float) -> String:
	return "$0/s" if is_zero_approx(snappedf(rate, 0.1)) else "%s$%.1f/s" % ["+" if rate > 0.0 else "−", absf(rate)]


## The same number beside a picture of a sheet.
static func pages_a_second(rate: float) -> String:
	return paperwork_a_second(rate).replace(" paper", "")


static func paperwork_a_second(rate: float) -> String:
	return "0 paper/s" if is_zero_approx(snappedf(rate, 0.1)) else "%s%.1f paper/s" % ["+" if rate > 0.0 else "−", absf(rate)]
