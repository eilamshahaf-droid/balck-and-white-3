class_name Hud
extends PanelContainer
## Top left, one strip of masking tape with the numbers the player may see, each an
## icon, a number and small text: paperwork and money with what comes in a second, net of
## all upkeep, and what can be kept once it is nearly full; the pull of the homes; the row of blocks
## (BlockRow). The last two drop onto it (StripSlot) once the player has to do with them. What
## stands elsewhere where it is used isn't here: the candles (ShrineHand), the free Reps (BuildingMenus). Each says what it is on a yellow note under the hand. The
## exposure has its own dial (ExposureDial). While the player saves up for a room the money, or
## the paperwork if that is what it waits for, reads "$430 of $800" with a bar, and which room
## that is hangs under it (NextScrap), beside the holiday pay (PayScrap) and the grant (GrantTag). What is paid shows in
## red over the rate for a moment, "-$120"; when City Hall's mistake ends the old rate stands there
## struck out beside the new one.

const Sfx := preload("res://scripts/sfx.gd")
const S: UiSettings = preload("res://data/ui.tres")

enum Item { PAPERWORK, MONEY, PULL, BLOCKS }

@export var faith: Faith
@export var economy: Economy
@export var pull: Pull
@export var pen: Pen
@export var wishes: Wishes
@export var treasury: Treasury
@export var districts: Districts
@export var appeals: Appeals
@export var breaches: Breaches
@export var inspectors: Inspectors
@export var tapes: Tapes
@export var grants: Grants
@export var frame: DeskFrame
@export var pencil: Pencil
@export var rig: GodCamera
@export var marks: WorldMarks
@export var menus: BuildingMenus
@export var editor: RoomEditor
@export var last_name: LastName

var _timer := 0.0
var _numbers: Array[Label] = []
var _rates: Array[Label] = []
var _caps: Array[Label] = []            # paperwork and money: what can be kept
var _row := BlockRow.new()
var _next := IconLabel.new()            # after the pull: what the next house asks
var _to_go := Label.new()               # after the blocks: how many of those needed
var _items: Array[StripSlot] = []
var _spill := Spill.new()
var _spill_in := PackedFloat32Array([0.0, 0.0])   # seconds until the next falls off a full number
var _red := 0.0                         # seconds the paperwork is still red
var _why := ""        # what just took something off the paperwork that comes in, and seconds it still says so
var _why_left := 0.0
var _words := Label.new()               # what the thing under the hand is
var _pay := PayScrap.new()              # the holiday pay, hanging under the money
var _was := StrikeLabel.new()           # and what came in with it, once that is over
var _grant := GrantTag.new()
var _coming := NextScrap.new()          # what is built next, in the same place
var _gauges: Array[Control] = []         # paperwork and money: how far that is
var _spent: Array[Label] = []           # paperwork and money: the amount just paid
var _spent_sum := PackedFloat32Array([0.0, 0.0])
var _spent_left := PackedFloat32Array([0.0, 0.0])
var _dearer := 0.0                      # how much more a house asks, still to be shown
var _dearer_left := 0.0                 # and for how many seconds


func _ready() -> void:
	theme_type_variation = &"TapeStrip"
	mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", S.strip_gap)
	add_child(row)
	var kinds := [UiIcon.Kind.PAPERWORK, UiIcon.Kind.MONEY, UiIcon.Kind.PULL]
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
			var gauge := Control.new()
			gauge.custom_minimum_size.x = S.saving_bar.x
			gauge.visible = false
			gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gauge.draw.connect(func() -> void:
				if pencil.saving_for:
					SavingBar.draw_gauge(gauge, Vector2(0.0, gauge.size.y / 2.0), pencil.wait().share))
			item.add_child(gauge)
			_gauges.append(gauge)
			var cap := Label.new()
			cap.theme_type_variation = &"Rate"
			cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			item.add_child(_gap())
			item.add_child(cap)
			_caps.append(cap)
		_add(row, item)
	_was.theme_type_variation = &"Rate"
	_was.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_was.strike = 1.0
	_was.visible = false
	_rates[Item.MONEY].add_sibling(_was)
	_rates[Item.MONEY].get_parent().move_child(_was, _rates[Item.MONEY].get_index())
	economy.pay_ended.connect(func() -> void: _was.text = PayScrap.money_a_second(economy.money_rate))
	_next.theme_type_variation = &"Rate"
	_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rates[Item.PULL].add_sibling(_next)
	_row.take_clicks()
	_row.pressed.connect(_fly_to_slot)
	var blocks := HBoxContainer.new()
	blocks.add_child(_row)
	blocks.add_child(_gap())
	_to_go.theme_type_variation = &"Rate"
	_to_go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	blocks.add_child(_to_go)
	_add(row, blocks)
	for i: Item in [Item.PULL, Item.BLOCKS]:
		_items[i].visible = false
	_words.theme_type_variation = &"YellowNote"
	_words.top_level = true
	_words.z_index = 1   # over what hangs there
	_words.visible = false
	add_child(_words)
	add_child(_spill)
	_pay.economy = economy
	add_child(_pay)
	_grant.grants = grants
	_grant.economy = economy
	_grant.sheet = last_name
	_grant.frame = frame
	add_child(_grant)
	_coming.pencil = pencil
	_coming.editor = editor
	_coming.sheet = last_name
	_coming.asked.connect(func(index: int) -> void: menus.choose(&"rooms", districts.buildings[index]))
	_coming.pointed.connect(func(index: int) -> void: marks.shown = districts.buildings[index] if index >= 0 else null)
	add_child(_coming)
	faith.spent.connect(func(amount: float, _use: StringName) -> void:
		_show_spent(amount, Item.PAPERWORK))
	treasury.spent.connect(_show_spent.bind(Item.MONEY))
	districts.block_changed.connect(func(_block: int, state: Districts.State) -> void:
		if state == Districts.State.FREE and not FloatingNote.quiet and districts.has_closed():
			_dearer += StageProfile.now().price_step
			_dearer_left = S.dearer_seconds)
	menus.economy.rooms.placed.connect(_on_placed)
	pen.signed.connect(func(index: int) -> void:
		_tell_why(Petition.sign_words(menus.population.head_of(districts.buildings[index]), districts.is_key(index), S.why_signed)))
	inspectors.papers_shown.connect(func(_b: Node3D, _cost: float) -> void: _redden_paper())
	tapes.taped.connect(func(_index: int, piece: BuildingLayout.Piece) -> void: _show_shut(piece))
	inspectors.short_taken.connect(func(_b: Node3D, _taken: float) -> void: _redden_paper())


## There is too little of `item` for what the hand wants.
func nod(item: Item) -> void:
	_items[item].nod()


func _add(row: Container, item: Control) -> void:
	var slot := StripSlot.new(item)
	row.add_child(slot)
	_items.append(slot)


## City Hall took some paperwork: the number is red for a moment.
func _redden_paper() -> void:
	_red = S.taken_seconds
	_numbers[Item.PAPERWORK].theme_type_variation = &"NumberDown"
	_timer = 0.0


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
	if _red > 0.0:
		_red -= delta
		if _red <= 0.0:
			_numbers[Item.PAPERWORK].theme_type_variation = &"Number"
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = S.refresh
	_show(Item.PAPERWORK, "%d" % floori(faith.belief_pool), "%+.1f/s" % economy.paperwork_rate,
			economy.paperwork_rate)
	_show_cap(Item.PAPERWORK, Economy.S.paperwork_cap, faith.belief_pool, economy.paperwork_rate)
	_show(Item.MONEY, "$%d" % floori(treasury.money), PayScrap.money_a_second(economy.money_rate), economy.money_rate)
	_show_cap(Item.MONEY, Economy.S.money_cap, treasury.money, economy.money_rate)
	_show_loss()
	_show_saving()
	_show(Item.PULL, "%d" % roundi(economy.points), "", 0.0)
	_next.text = _next_line()
	_next.visible = _next.text != ""
	var won := districts.settled_count()
	_row.show_wanted_back(appeals)
	var needed := StageProfile.now().blocks_to_win
	_to_go.text = S.strip_to_go % [won, needed] if won < needed else ""
	_put_out(true)
	_explain()
	_coming.refresh()
	var under := Vector2(S.money_row_left, S.strip_position.y + size.y)
	_pay.refresh(under)
	for scrap: Control in [_pay, _coming]:
		if scrap == _coming:
			_coming.global_position = under + Vector2(0.0, S.money_row_down)
		if scrap.visible:
			under.x += scrap.size.x + S.saving_gap
	_grant.refresh(under)


## Whatever hangs under the strip: City Hall's mistake, what is saved for, a grant.
func scraps() -> Array[Control]:
	return [_pay, _coming, _grant]


## And those that have nothing to say about money spent elsewhere (NextScrap does).
func idle_scraps() -> Array[Control]:
	return [_pay, _grant]


## What the scraps under the strip take of the screen.
func hanging() -> Rect2:
	var out := Rect2()
	for scrap in scraps():
		if scrap.visible:
			out = scrap.get_global_rect() if not out.has_area() else out.merge(scrap.get_global_rect())
	return out


## What the player has to do with by now comes onto the strip, and stays.
func _put_out(falling: bool) -> void:
	if districts.freed_count() > 0 or pull.targets.any(func(b: int) -> bool: return districts.joined_in(b) > 0):
		_items[Item.PULL].put_out(falling)
	if districts.settled_count() > 0 or not pull.targets.is_empty() or not breaches.targets().is_empty():
		_items[Item.BLOCKS].put_out(falling)


## Which things are on the strip, and whether the grant's tag has swung.
func to_save() -> Array[bool]:
	var out: Array[bool] = []
	for item in _items:
		out.append(item.visible)
	out.append(_grant.was_seen())
	return out


func from_save(saved: Array) -> void:
	var was := saved.duplicate()
	if was.size() > _items.size() + 1:   # a city filed while the Reps were on it too
		was.remove_at(Item.BLOCKS)
	for i in _items.size():
		_items[i].visible = was[i]
	_pay.set_seen()
	_grant.set_seen(was.size() > _items.size() and was[-1])


## The words for what the hand is on.
func _explain() -> void:
	var over := -1
	for i in _items.size():
		if _items[i].visible and _items[i].get_global_rect().grow(6.0).has_point(get_global_mouse_position()):
			over = i
	if over < 0 and _why_left > 0.0 and economy.in_city:
		_why_left -= S.refresh
		_write_under(Item.PAPERWORK, _why)
		return
	_words.visible = over >= 0
	if over < 0:
		return
	var free := districts.freed_count()
	match over:
		Item.PAPERWORK: _words.text = S.words_for(over) % roundi(Economy.S.paperwork_cap)
		Item.MONEY: _words.text = S.words_for(over) % roundi(Economy.S.money_cap) + _pay.extra()
		Item.BLOCKS: _words.text = _row.words_at(get_global_mouse_position(), free, districts.settled_count() - free)
		_: _words.text = S.pull_shared + _halves() if _is_shared() else S.words_for(over)
	_write_under(over, _words.text)


## What each of two blocks has of the pull; together they are the number on the strip.
func _halves() -> String:
	var first := roundi(pull.share_of(pull.targets[0]))
	return "\n%s %d\n%s %d" % [districts.block_name(pull.targets[0]), first,
			districts.block_name(pull.targets[1]), roundi(economy.points) - first]


## Do two blocks have a share of it now.
func _is_shared() -> bool:
	return pull.targets.size() > 1 and pull.targets.all(func(b: int) -> bool: return pull.share_of(b) > 0.0)


## A room that is new and lives on papers.
func _on_placed(_index: int, piece: BuildingLayout.Piece) -> void:
	if piece.kind.upkeep_paperwork > 0.0 and not Sfx.muted:
		_tell_why(S.why_words % [piece.kind.title, piece.kind.upkeep_paperwork])


## The papers fell for something nobody clicked on just now: they say why, for a moment.
func _tell_why(words: String) -> void:
	_why = words
	_why_left = S.why_seconds


func _write_under(over: int, text: String) -> void:
	_words.visible = true
	_words.text = text
	_words.reset_size()
	_words.global_position = Vector2(_items[over].global_position.x, S.strip_position.y + size.y + 8.0)
	if hanging().intersects(_words.get_global_rect()):   # what hangs there can be clicked
		_words.global_position.y = hanging().end.y + 6.0


## The middle of the grant's envelope on the screen; Vector2.INF while it isn't to be seen.
func envelope_at() -> Vector2:
	return _grant.get_global_rect().get_center() if _grant.visible else Vector2.INF


## A click on slot `slot` of the row: that block, or the one that is being won now.
func _fly_to_slot(slot: int) -> void:
	var block := _row.block_of(slot, districts)
	if block < 0 and not breaches.targets().is_empty():
		block = districts.block_of(districts.index_of(breaches.targets()[0]))
	if pull.target >= 0 and _row.block_of(slot, districts) < 0:
		block = pull.target
	if block >= 0:
		var office := districts.buildings[districts.office_of(block)]
		rig.show_place(office.global_position, false, office)


## The words after the pull: what the next house of the block being won asks, while there is
## one that doesn't come yet; right after a block was freed also what it was before. Of two
## blocks each office says it.
func _next_line() -> String:
	if _is_shared():
		return S.pull_two % pull.targets.size()
	if pull.targets.size() != 1 or wishes.holds_back(pull.target):
		return ""
	var next := pull.next_price()
	if next <= 0.0:
		return ""
	if _dearer > 0.0 and districts.joined_in(pull.target) == 0:   # else that petition keeps its price
		_dearer_left -= S.refresh
		if _dearer_left > 0.0:
			var whole := pull.full_price()
			return S.pull_dearer % [roundi(next * (whole - _dearer) / whole), roundi(next)]
		_dearer = 0.0
	return S.pull_next % roundi(next)


## Item `i` reads `number` and `rate`; a rate in green when `trend` is above 0, red below.
func _show(i: Item, number: String, rate: String, trend: float) -> void:
	if i < _numbers.size() and _numbers[i].text != number:
		_numbers[i].text = number
	if _rates[i].text != rate:
		_rates[i].text = rate
		_rates[i].theme_type_variation = &"RateUp" if trend > 0.0 \
				else (&"RateDown" if trend < 0.0 else &"Rate")


## What can be kept of item `i` once it is nearly full. Full, and what comes in is lost: no rate,
## and now and then one falls off the strip.
func _show_cap(i: Item, cap: float, have: float, trend: float) -> void:
	var full := have >= cap - 0.5 and trend > 0.0
	var line := S.full_word if full else ("of %d" % roundi(cap) if have >= cap * S.cap_from else "")
	if _caps[i].text != line:
		_caps[i].text = line
	_rates[i].visible = not full
	if not full:
		return
	_spill_in[i] -= S.refresh
	if _spill_in[i] <= 0.0:
		_spill_in[i] = S.spill_every
		var kind := UiIcon.Kind.PAPERWORK if i == Item.PAPERWORK else UiIcon.Kind.MONEY
		_spill.drop(kind, Vector2(counter_of(kind).x, S.strip_position.y + size.y - S.spill_size.y / 2.0))


## City Hall's mistake is over: what came in with it is struck out, and what comes in now is red.
func _show_loss() -> void:
	var on := _pay.gone_left > 0.0 and _rates[Item.MONEY].visible
	if on:
		_rates[Item.MONEY].theme_type_variation = &"RateDown"
	elif _was.visible:
		_rates[Item.MONEY].text = ""   # so that it is written in its own colour again
	_was.visible = on


## What the player saves for takes the place of the rate and of what can be kept.
func _show_saving() -> void:
	var saving := pencil.saving_for != null
	var for_paper := saving and pencil.wait().for_paper
	for i: Item in [Item.PAPERWORK, Item.MONEY]:
		var on := saving and for_paper == (i == Item.PAPERWORK)
		_gauges[i].visible = on
		if on:
			_rates[i].visible = false
			_was.visible = false
			var cost := pencil.price()
			_numbers[i].text = SavingBar.sum_of(faith.belief_pool, cost.y, "") if for_paper \
					else SavingBar.sum_of(treasury.money, cost.x, "$")
			_caps[i].text = ""
			_gauges[i].queue_redraw()


## `amount` was paid out of item `i`; what is paid while it still shows adds up.
func _show_spent(amount: float, i: Item) -> void:
	_spent_sum[i] += amount
	_spent_left[i] = S.spent_seconds + S.spent_fade
	_spent[i].text = ("-$%d" if i == Item.MONEY else "-%d") % roundi(_spent_sum[i])
	_spent[i].visible = roundi(_spent_sum[i]) > 0
	_spent[i].modulate.a = 1.0
	_rates[i].self_modulate.a = 0.0 if _spent[i].visible else 1.0
	_timer = 0.0   # the number itself changes at once


## City Hall's tape shut `piece`: what that takes a second drops once, in red.
func _show_shut(piece: BuildingLayout.Piece) -> void:
	if piece.shut_off < 0.05:
		return
	if piece.kind.residents > 0:   # the pull has no line of its own for that
		return
	var i := Item.MONEY if piece.kind.makes_money > 0.0 else Item.PAPERWORK
	_show_spent(0.0, i)
	_spent[i].text = "-%.1f" % piece.shut_off
	_spent[i].visible = true
	_rates[i].self_modulate.a = 0.0


func _fade_spent(i: int, delta: float) -> void:
	_spent_left[i] -= delta
	if _spent_left[i] < S.spent_fade:
		_spent[i].modulate.a = maxf(_spent_left[i] / S.spent_fade, 0.0)
		_rates[i].self_modulate.a = 1.0 - _spent[i].modulate.a
	if _spent_left[i] <= 0.0:
		_spent_sum[i] = 0.0
		_spent[i].visible = false
