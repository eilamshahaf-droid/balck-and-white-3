class_name PayScrap
extends PanelContainer
## The headquarters' holiday pay, which the screen calls City Hall's mistake, on a scrap hanging under the money: a piece of tape while
## it runs, City Hall's pink slip when somebody notices, then the clock with what comes in a
## second now and after, so the drop is no surprise.

const S: UiSettings = preload("res://data/ui.tres")

var economy: Economy

var _told := 0.0   # seconds the whole notice still shows
var _header := Label.new()
var _line := Label.new()
var _rates := HBoxContainer.new()
var _now := Label.new()
var _after := Label.new()
var _sum := Label.new()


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
	_sum.theme_type_variation = &"SlipText"
	for label: Label in [_now, _after]:
		label.theme_type_variation = &"Number"
		_rates.add_child(label)
	for part: Control in [_header, _line, _rates, _sum]:
		column.add_child(part)
	economy.pay_noticed.connect(func(_seconds: float) -> void: _told = S.pay_notice_seconds)
	economy.pay_ended.connect(func() -> void: _told = S.pay_notice_seconds)


func _process(delta: float) -> void:
	_told -= delta


func _draw() -> void:
	draw_line(Vector2(S.pay_string * 2.0, -S.pay_string), Vector2(S.pay_string * 2.0, 0.0),
			S.string_color, 2.0, true)


## Write it as it stands and hang it at `at`.
func refresh(at: Vector2) -> void:
	var running := economy.is_paying()
	var noticed := economy.pay_left < INF
	visible = running or _told > 0.0
	if not visible:
		return
	theme_type_variation = &"PinkForm" if noticed else &"PayTape"
	var whole := ceili(economy.pay_left) if noticed else 0
	var clock := "%d:%02d" % [floori(whole / 60.0), whole % 60]
	var telling := noticed and _told > 0.0
	_header.visible = telling
	_rates.visible = noticed and not telling
	_sum.visible = _rates.visible
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD if telling else TextServer.AUTOWRAP_OFF
	_line.custom_minimum_size.x = S.pay_slip_width if telling else 0.0
	if not noticed:
		_line.text = S.pay_runs % Economy.S.holiday_pay
	elif telling:
		_line.text = S.pay_notice % clock if running else S.pay_over
	else:
		_line.text = S.pay_ends % clock
		var bills := economy.headquarters_bills()
		var after := economy.money_rate - Economy.S.holiday_pay - bills
		_now.text = "%s  →" % money_a_second(economy.money_rate)
		_after.text = money_a_second(after)
		_after.theme_type_variation = &"NumberDown" if after < 0.0 else &"Number"
		_sum.text = S.pay_sum % [Economy.S.holiday_pay, bills]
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
