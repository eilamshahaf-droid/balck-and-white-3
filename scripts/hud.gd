class_name Hud
extends PanelContainer
## Top left, one strip of masking tape with the numbers the player may see, each an
## icon, a number and small text: paperwork and money with what comes in a second, net of
## all upkeep, and what can be kept once it is nearly full; the pull of the homes; the Reps;
## the row of blocks (BlockRow). Each says what it is on a yellow note under the hand. The
## exposure has its own dial (ExposureDial). What is paid shows in red over the rate for a
## moment, "-$120". The holiday pay hangs under the money (PayScrap).

const S: UiSettings = preload("res://data/ui.tres")

enum Item { PAPERWORK, MONEY, PULL, REPS, BLOCKS }

@export var faith: Faith
@export var economy: Economy
@export var pull: Pull
@export var treasury: Treasury
@export var districts: Districts
@export var population: Population

var _timer := 0.0
var _numbers: Array[Label] = []
var _rates: Array[Label] = []
var _caps: Array[Label] = []            # paperwork and money: what can be kept
var _row := BlockRow.new()
var _items: Array[Control] = []
var _words := Label.new()               # what the thing under the hand is
var _row_left := 0.0                    # seconds the row's words still show by themselves
var _pay := PayScrap.new()              # the holiday pay, hanging under the money
var _spent: Array[Label] = []           # paperwork and money: the amount just paid
var _spent_sum := PackedFloat32Array([0.0, 0.0])
var _spent_left := PackedFloat32Array([0.0, 0.0])


func _ready() -> void:
	theme_type_variation = &"TapeStrip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", S.strip_gap)
	add_child(row)
	var kinds := [UiIcon.Kind.PAPERWORK, UiIcon.Kind.MONEY, UiIcon.Kind.PULL, UiIcon.Kind.REP]
	for i in kinds.size():
		var item := HBoxContainer.new()
		item.add_theme_constant_override(&"separation", 5)
		item.add_child(UiIcon.new(kinds[i]))
		var number := Label.new()
		number.theme_type_variation = &"Number"
		item.add_child(number)
		item.add_child(_gap())
		_numbers.append(number)
		var rate := Label.new()
		rate.theme_type_variation = &"Rate"
		rate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		item.add_child(rate)
		_rates.append(rate)
		if i <= Item.MONEY:
			var spent := Label.new()
			spent.theme_type_variation = &"Spent"
			spent.visible = false
			rate.add_child(spent)
			_spent.append(spent)
			var cap := Label.new()
			cap.theme_type_variation = &"Rate"
			cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			item.add_child(_gap())
			item.add_child(cap)
			_caps.append(cap)
		row.add_child(item)
		_items.append(item)
	row.add_child(_row)
	_items.append(_row)
	_words.theme_type_variation = &"YellowNote"
	_words.top_level = true
	_words.visible = false
	add_child(_words)
	districts.block_changed.connect(func(_b: int, state: Districts.State) -> void:
		if state == Districts.State.TAKEN or state == Districts.State.FREE:
			_row_left = S.row_seconds)
	_pay.economy = economy
	add_child(_pay)
	faith.spent.connect(func(amount: float, _use: StringName) -> void:
		_show_spent(amount, Item.PAPERWORK))
	treasury.spent.connect(_show_spent.bind(Item.MONEY))


## The space between a number and its small text.
func _gap() -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.x = S.number_gap
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


## The middle of the number for `kind` (paperwork or money) on screen.
func counter_of(kind: UiIcon.Kind) -> Vector2:
	var item := Item.MONEY if kind == UiIcon.Kind.MONEY else Item.PAPERWORK
	return _numbers[item].get_global_rect().get_center()


func _process(delta: float) -> void:
	for i in _spent.size():
		if _spent_left[i] > 0.0:
			_fade_spent(i, delta)
	_timer -= delta
	_row_left -= delta
	if _timer > 0.0:
		return
	_timer = S.refresh
	_show(Item.PAPERWORK, "%d" % floori(faith.belief_pool), "%+.1f/s" % economy.paperwork_rate,
			economy.paperwork_rate)
	_show_cap(Item.PAPERWORK, Economy.S.paperwork_cap, faith.belief_pool, economy.paperwork_rate)
	_show(Item.MONEY, "$%d" % floori(treasury.money), PayScrap.money_a_second(economy.money_rate), economy.money_rate)
	_show_cap(Item.MONEY, Economy.S.money_cap, treasury.money, economy.money_rate)
	_show(Item.PULL, "%d" % roundi(economy.points), _pull_line(), 0.0)
	_show(Item.REPS, "%d" % population.missionary_count, "", 0.0)
	var free := districts.freed_count()
	_row.show_blocks(free, districts.settled_count() - free)
	_explain()
	_pay.refresh(Vector2(_rates[Item.MONEY].global_position.x + S.pay_shift, S.strip_position.y + size.y))


## The words for what the hand is on, or for the row when a block has just changed.
func _explain() -> void:
	var over := -1
	for i in _items.size():
		if _items[i].get_global_rect().grow(6.0).has_point(get_global_mouse_position()):
			over = i
	if over < 0 and _row_left > 0.0:
		over = Item.BLOCKS
	_words.visible = over >= 0
	if over < 0:
		return
	var free := districts.freed_count()
	match over:
		Item.PAPERWORK: _words.text = S.words_for(over) % roundi(Economy.S.paperwork_cap)
		Item.MONEY: _words.text = S.words_for(over) % roundi(Economy.S.money_cap)
		Item.BLOCKS: _words.text = BlockRow.words(free, districts.settled_count() - free)
		_: _words.text = S.words_for(over)
	_words.reset_size()
	_words.global_position = Vector2(_items[over].global_position.x, S.strip_position.y + size.y + 8.0)


## Where the holiday pay's slip hangs now; empty when it doesn't.
func pay_rect() -> Rect2:
	return _pay.get_global_rect() if _pay.visible else Rect2()


## The word after the pull: what the next building of the block being won asks.
func _pull_line() -> String:
	if pull.target < 0:
		return ""
	var next := pull.next_price()
	return S.pull_next % roundi(next) if next > 0.0 else S.pull_enough


## Item `i` reads `number` and `rate`; a rate in green when `trend` is above 0, red below.
func _show(i: Item, number: String, rate: String, trend: float) -> void:
	if i < _numbers.size() and _numbers[i].text != number:
		_numbers[i].text = number
	if _rates[i].text != rate:
		_rates[i].text = rate
		_rates[i].theme_type_variation = &"RateUp" if trend > 0.0 \
				else (&"RateDown" if trend < 0.0 else &"Rate")


## What can be kept of item `i`; red when it is full and what comes in is lost.
func _show_cap(i: Item, cap: float, have: float, trend: float) -> void:
	var line := "of %d" % roundi(cap) if have >= cap * S.cap_from else ""
	if _caps[i].text != line:
		_caps[i].text = line
	var full := have >= cap - 0.5 and trend > 0.0
	_caps[i].theme_type_variation = &"RateDown" if full else &"Rate"


## `amount` was paid out of item `i`; what is paid while it still shows adds up.
func _show_spent(amount: float, i: Item) -> void:
	_spent_sum[i] += amount
	_spent_left[i] = S.spent_seconds + S.spent_fade
	_spent[i].text = ("-$%d" if i == Item.MONEY else "-%d") % roundi(_spent_sum[i])
	_spent[i].visible = roundi(_spent_sum[i]) > 0
	_spent[i].modulate.a = 1.0
	_rates[i].self_modulate.a = 0.0 if _spent[i].visible else 1.0
	_timer = 0.0   # the number itself changes at once


func _fade_spent(i: int, delta: float) -> void:
	_spent_left[i] -= delta
	if _spent_left[i] < S.spent_fade:
		_spent[i].modulate.a = maxf(_spent_left[i] / S.spent_fade, 0.0)
		_rates[i].self_modulate.a = 1.0 - _spent[i].modulate.a
	if _spent_left[i] <= 0.0:
		_spent_sum[i] = 0.0
		_spent[i].visible = false
