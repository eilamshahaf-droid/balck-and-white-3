class_name PayScrap
extends PanelContainer
## The headquarters' holiday pay, which City Hall pays by mistake, on a pink scrap hanging under the
## money it is part of: who overpays you and how much, and once a block is missed how long it takes
## them to notice. It is open for a moment when that changes and while the hand is on it, else one line.

const S: UiSettings = preload("res://data/ui.tres")
const E: EconomySettings = preload("res://data/economy.tres")

var economy: Economy

var _open := S.pay_open_seconds   # seconds it is still open
var _said := Label.new()
var _amount := Label.new()
var _bar := Control.new()
var _until := HBoxContainer.new()   # how long until they notice
var _clock := Label.new()
var _short := HBoxContainer.new()   # all of it in one line
var _short_clock := Label.new()
var _short_amount := Label.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_level = true
	visible = false
	theme_type_variation = &"PinkForm"
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 2)
	add_child(column)
	_said.text = S.pay_says
	_bar.custom_minimum_size = S.pay_bar
	_bar.draw.connect(_draw_bar)
	for part: Control in [_said, _amount, _bar, _until, _short]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(part)
	var word := Label.new()
	word.text = S.pay_until
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part: Control in [word, _clock]:
		_until.add_child(part)
	var short_word := Label.new()
	short_word.text = S.pay_short
	for part: Control in [short_word, _short_amount, _short_clock]:
		_short.add_child(part)
	for label: Label in [_said, word, short_word]:
		label.theme_type_variation = &"SlipText"
	_amount.theme_type_variation = &"Number"
	_short_amount.theme_type_variation = &"Number"
	economy.pay_noticed.connect(func(_seconds: float) -> void: _open = S.pay_notice_seconds)


func _process(delta: float) -> void:
	if visible:
		_open -= delta


func _draw() -> void:
	draw_line(Vector2(S.pay_string * 2.0, -S.pay_string), Vector2(S.pay_string * 2.0, 0.0),
			S.string_color, 2.0, true)


## It empties as the time runs out.
func _draw_bar() -> void:
	var r := Rect2(Vector2.ZERO, _bar.size)
	_bar.draw_rect(r, S.house_empty)
	_bar.draw_rect(Rect2(r.position, r.size * Vector2(economy.pay_left / E.notice_seconds, 1.0)), S.red)
	_bar.draw_rect(r, S.ink, false, 1.5)


## Write it as it stands and hang it at `at`.
func refresh(at: Vector2) -> void:
	var noticed := economy.pay_left < INF
	visible = economy.is_paying()
	if not visible:
		return
	var is_open := _open > 0.0 or get_global_rect().has_point(get_global_mouse_position())
	for part: Control in [_said, _amount]:
		part.visible = is_open
	for part: Control in [_bar, _until]:
		part.visible = is_open and noticed
	_short.visible = not is_open
	# Once they notice, the headquarters pays its own bills too.
	_amount.text = "$%.1f/s" % (E.holiday_pay + (economy.headquarters_bills() if noticed else 0.0))
	_short_amount.text = _amount.text
	_short_clock.visible = noticed
	if noticed:
		var left := ceili(economy.pay_left)
		_clock.text = "%d:%02d" % [floori(left / 60.0), left % 60]
		_clock.theme_type_variation = &"NumberDown" if left <= S.pay_red else &"Number"
		_short_clock.text = _clock.text
		_short_clock.theme_type_variation = _clock.theme_type_variation
		_bar.queue_redraw()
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
