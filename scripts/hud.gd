class_name Hud
extends PanelContainer
## Top left, one strip of masking tape with the numbers the player may see, each an
## icon, a number and what comes in a second: paperwork (net of what the Reps cost, so a
## falling pool shows before it is empty), money, followers (and how many sell and keep
## the books), Reps free out of the cap, and the buildings of yours as a bar. The
## exposure has its own dial (ExposureDial). What is paid shows in red over the rate for a
## moment, "-$120". Under the strip, what the hand holds.

const S: UiSettings = preload("res://data/ui.tres")
const U: UnitSettings = preload("res://data/units.tres")

enum Item { PAPERWORK, MONEY, FOLLOWERS, REPS, BUILDINGS }

@export var faith: Faith
@export var tools: HandTools
@export var followers: Followers
@export var treasury: Treasury
@export var districts: Districts
@export var population: Population
@export var upkeep: UnitUpkeep

var _timer := 0.0
var _numbers: Array[Label] = []
var _rates: Array[Label] = []
var _caps: Array[Label] = []            # paperwork and money: what can be kept
var _bar := ProgressBar.new()
var _held := Label.new()
var _owed := Label.new()                # what is left of the loan, hanging under the money
var _spent: Array[Label] = []           # paperwork and money: the amount just paid
var _spent_sum := PackedFloat32Array([0.0, 0.0])
var _spent_left := PackedFloat32Array([0.0, 0.0])


func _ready() -> void:
	theme_type_variation = &"TapeStrip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", S.strip_gap)
	add_child(row)
	var kinds := [UiIcon.Kind.PAPERWORK, UiIcon.Kind.MONEY, UiIcon.Kind.FOLLOWER, UiIcon.Kind.REP,
			UiIcon.Kind.BUILDING]
	for i in kinds.size():
		var item := HBoxContainer.new()
		item.add_theme_constant_override(&"separation", 5)
		item.add_child(UiIcon.new(kinds[i]))
		if i == Item.BUILDINGS:
			_bar.theme_type_variation = &"InkBar"
			_bar.show_percentage = false
			_bar.custom_minimum_size = Vector2(S.buildings_bar_width, 10.0)
			_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			item.add_child(_bar)
			item.add_child(_gap())
		else:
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
	_held.theme_type_variation = &"HintTape"
	_held.visible = false
	_held.top_level = true
	_held.position = Vector2(S.strip_position.x, S.strip_position.y + S.held_below)
	add_child(_held)
	_owed.theme_type_variation = &"NoteScrap"
	_owed.visible = false
	_owed.top_level = true
	add_child(_owed)
	faith.spent.connect(func(amount: float, use: StringName) -> void:
		if use != UnitUpkeep.USE:   # it goes out all the time: the rate tells it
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
	if _timer > 0.0:
		return
	_timer = S.refresh
	var paperwork := followers.paperwork_rate - upkeep.rate()
	_show(Item.PAPERWORK, "%d" % floori(faith.belief_pool),
			"%+.1f/s" % paperwork, paperwork)
	_show_cap(Item.PAPERWORK, followers.paperwork_cap(), faith.belief_pool, paperwork)
	_show(Item.MONEY, "$%d" % floori(treasury.money),
			"%+.1f/s" % treasury.income, treasury.income)
	_show_cap(Item.MONEY, followers.money_cap(), treasury.money, treasury.income)
	_show(Item.FOLLOWERS, "%d" % followers.total,
			"%d selling, %d clerks" % [followers.sellers, followers.clerks], 0.0)
	_show(Item.REPS, "%d" % population.free_rep_count, "of %d %s free" % [followers.rep_cap(),
			U.plural(Resident.Rank.MISSIONARY)], 0.0)
	var mine := districts.converted_buildings().size()
	_bar.max_value = maxi(districts.buildings.size(), 1)
	_bar.value = mine
	_show(Item.BUILDINGS, "", "%d / %d" % [mine, districts.buildings.size()], 0.0)
	_owed.visible = treasury.owed > 0.0
	if _owed.visible:
		_owed.text = S.loan_owed % ceili(treasury.owed)
		_owed.position = Vector2(_caps[Item.MONEY].global_position.x, S.strip_position.y + size.y)
	var line := ""
	if tools.charged != &"":
		line = "In the hand: %s · click to cast · right click to drop" % String(tools.charged).capitalize()
	if _held.text != line:
		_held.text = line
		_held.visible = line != ""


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
	var line := "of %d" % roundi(cap)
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
