class_name PayScrap
extends PanelContainer
## The headquarters' holiday pay, which the screen calls City Hall's mistake, on a scrap hanging
## under the money: a piece of tape while it runs, and once somebody notices City Hall's pink slip
## for a moment. After that the number strip itself says what is coming (Hud).

const S: UiSettings = preload("res://data/ui.tres")

var economy: Economy

var _told := 0.0   # seconds the notice still shows
var _header := Label.new()
var _line := Label.new()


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
	for part: Control in [_header, _line]:
		column.add_child(part)
	economy.pay_noticed.connect(func(_seconds: float) -> void: _told = S.pay_notice_seconds)


func _process(delta: float) -> void:
	_told -= delta


func _draw() -> void:
	draw_line(Vector2(S.pay_string * 2.0, -S.pay_string), Vector2(S.pay_string * 2.0, 0.0),
			S.string_color, 2.0, true)


## Write it as it stands and hang it at `at`.
func refresh(at: Vector2) -> void:
	var noticed := economy.pay_left < INF
	visible = economy.is_paying() and (not noticed or _told > 0.0)
	if not visible:
		return
	theme_type_variation = &"PinkForm" if noticed else &"PayTape"
	_header.visible = noticed
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD if noticed else TextServer.AUTOWRAP_OFF
	_line.custom_minimum_size.x = S.pay_slip_width if noticed else 0.0
	_line.text = S.pay_notice if noticed else S.pay_runs % Economy.S.holiday_pay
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
