class_name MissionCard
extends PanelContainer
## The one thing to do next, the "minutes": a lined paper slip held by a clothes peg
## (the UI brief), with the item number, the step just done struck through in red pen,
## the step now and a thin bar. After a while it folds back to the step and its hint; the mouse
## over it opens it again. One step at a time (the trial's brief): fit out the
## headquarters, hurry a neighbour, fit out the new building, choose a block, throw the
## inspector, win the block, plan a first house there; then on to the end, and with that it is gone. Each step follows what really happened
## and, once done, never comes back. Texts are in data/districts.tres ("Missions").

const FIRST_FIT := 3   # what a new building has first: a mail room, a home, a shop
const WIN := 5   # the two ways to win a block
const SECOND := 7   # room for a second Fixer: said once
const BLOCKS := 8   # the way to the end: it shows the row of blocks
const TWO := 9      # the homes can win two blocks at once: said once, on the way
const WISHES := 10  # what the closed blocks want: said once, and while the pull waits for it
const PLOT := 11    # an empty lawn within reach: said for a while
const GRANT := 12   # City Hall takes applications: said once
const FAVOUR := 13  # somebody waits in the cellar: said for a while, and what he says at the end
const YAWN := 15    # the Secretary asks who yawned (Yawns)
const GIFT := 14    # somebody left a house (Shrine): until the player looked inside
const IDLE := 16   # a Fixer has nothing to do: where he would be of use, said once
const S: DistrictSettings = preload("res://data/districts.tres")
const UI: UiSettings = preload("res://data/ui.tres")

## A click on one of the two ways to win a block: it goes on at `building`.
signal way_asked(building: Node3D)
## "Show me": the step is about `building`.
signal show_asked(building: Node3D)
## And there it is about who is in the cellar.
signal cellar_asked
## Or in the house somebody left.
signal gift_asked

@export var districts: Districts
@export var campaigns: Campaigns
@export var pull: Pull
@export var wishes: Wishes
@export var grants: Grants
@export var favour: Favour
@export var surprise: Surprise
@export var shrine: Shrine
@export var yawns: Yawns
@export var help: WishHelp
@export var wish_cards: WishCards
@export var economy: Economy
@export var inspectors: Inspectors
@export var breaches: Breaches
@export var rooms: Rooms
@export var population: Population
@export var treasury: Treasury
@export var appeals: Appeals
@export var said: SaidLine
@export var frame: DeskFrame
@export var quiet: QuietWatch
@export var marks: WorldMarks
@export var party: BlockParty
@export var camera: Camera3D

## What the Secretary says by themselves.
var news: SecretaryNews

var _look: MinutesLookup
var _timer := 0.0
var _item := 0
var _box := VBoxContainer.new()   # everything on it
var _up := Label.new()            # all there is of it while it is put up on its peg
var _caption := Label.new()
var _done := StrikeLabel.new()
var _before := Node2D.new()   # the slip that something urgent lies on: its edge
var _title := RichTextLabel.new()
var _task := ""           # the step now, as it stands in the settings
var _parts: Array = []    # which of its parts are done
var _hint := Label.new()
var _link := Button.new()   # "Show me"
var _uses := VBoxContainer.new()   # what full papers are good for
var _sign_row: HBoxContainer       # one: a neighbour's signature
var _grant_link: Button        # and the other
var _about: Node3D        # the house the step is about
var _is_out := false      # and it is out of sight
var _helps := false       # the link brings what a block waits for
var _second_at := -1      # the office of yours a second Secret Office fits into
var _bar := ProgressBar.new()
var _row := BlockRow.new()
var _ways := TwoWays.new()
var _office := OfficePhoto.new(S.mission_office)   # what to look for, while a block is to be chosen
var _wanted := WishRow.new()
var _folded := false
var _aside := false       # another paper needs the room under it
var _fold_in := 0.0
# Steps done, latched so a step never shows twice.
var _signed := false      # a neighbour signed over
var _shop := false        # a building with its mail room, a home and a shop
var _shops := false       # and one more of each
var _chose := false       # a block to win over, one way or the other
var _threw := false       # an inspector thrown
var _surprise := Surprise.S.told_seconds   # seconds the slip still has for the other thing to do with him
var _idle := 0.0          # seconds a Fixer has had no orders; -1 once that was said
var _idle_at: Node3D      # the office to send him to
var _was_appeal := false  # City Hall's first appeal is on
var _appealed := false    # and over
var _furnished := false   # a room in a house of a block that was won
var _second := S.mission_second_seconds   # seconds the hint about a second Fixer still has
var _two := S.mission_two_seconds         # and the one about two blocks at once
var _two_done := false
var _two_chosen := false
var _joined: Dictionary[int, float] = {}   # block -> when a house of it joined last
var _clock := 0.0
var _glad := 0.0          # seconds the neighbours who said no to the clerk still have
var _plot := S.mission_plot_seconds       # and the one about the empty lawn
var _wishes := S.mission_wishes_seconds   # and the one about the wishes
var _heard := 0.0         # and the one that somebody has it
var _heard_what := ""
var _heard_in := -1       # which block
var _waits := -1          # the block whose wish the slip points to
var _second_done := false # it was trained, not put off
var _open_for := {}       # office index -> seconds the slip has said that it is open
var _said := ""           # the task the Secretary told last
var _open_room := Vector2.ZERO   # its size while it isn't folded on its peg
var _clear_for := INF   # seconds it would hide no Fixer
var _makes_way := false   # it would lie on the house it is about
var _home := 0.0          # where its top is otherwise


func _ready() -> void:
	news = SecretaryNews.new(self)
	_look = MinutesLookup.new(self)
	_home = position.y
	campaigns.taken.connect(func(_b: Node3D) -> void: _signed = true)
	inspectors.thrown.connect(func(_i: Inspector) -> void: _threw = true)
	population.secretary_asked.connect(_on_secretary_asked)
	districts.building_joined.connect(_on_building_joined)
	appeals.answered.connect(func(_b: Node3D, how: Appeals.How) -> void:
		if how == Appeals.How.HOMES and _was_appeal and not _appealed:
			_glad = S.mission_answered_seconds)
	wishes.written.connect(func() -> void: _wishes = S.mission_wishes_seconds)
	wishes.granted.connect(func(block: int) -> void:
		_heard = S.mission_heard_seconds
		_heard_in = block
		_heard_what = wishes.of(block).kind.heard.replace("\n", " "))
	_ways.asked.connect(func(way: int) -> void: way_asked.emit(_look.place_for(way)))
	rooms.placed.connect(func(i: int, _piece: BuildingLayout.Piece) -> void:
		_furnished = _furnished or districts.state_of(districts.block_of(i)) != Districts.State.OPEN)
	theme_type_variation = &"Slip"
	_before.show_behind_parent = true
	_before.visible = false
	_before.draw.connect(_draw_before)
	add_child(_before)
	resized.connect(_before.queue_redraw)
	custom_minimum_size.x = S.mission_width
	mouse_entered.connect(_unfold)
	_up.theme_type_variation = &"Caption"
	_up.text = UI.minutes_word
	_up.visible = false
	add_child(_up)
	var box := _box
	box.add_theme_constant_override(&"separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_caption.theme_type_variation = &"Caption"
	box.add_child(_caption)
	_done.theme_type_variation = &"Caption"
	_done.visible = false
	_done.clip_text = true
	_done.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(_done)
	_title.bbcode_enabled = true
	_title.fit_content = true
	_title.scroll_active = false
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.theme_type_variation = &"SlipTask"
	_title.minimum_size_changed.connect(reset_size, CONNECT_DEFERRED)   # it wraps a frame late
	box.add_child(_title)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.theme_type_variation = &"SlipText"
	box.add_child(_hint)
	_office.asked.connect(func() -> void: way_asked.emit(_look.place_for(0)))
	box.add_child(_office)
	_link.text = S.mission_show
	_link.theme_type_variation = &"KraftButton"
	_link.focus_mode = Control.FOCUS_NONE
	_link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_link.visible = false
	_link.pressed.connect(func() -> void:
		if _item == FAVOUR:
			cellar_asked.emit()
		elif _item == GIFT:
			gift_asked.emit()
		elif not _helps or not help.go(_waits):
			show_asked.emit(_about))
	box.add_child(_link)
	_make_uses()
	box.add_child(_uses)
	_bar.theme_type_variation = &"InkBar"
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 6.0
	box.add_child(_bar)
	_wanted.wishes = wishes
	_wanted.cards = wish_cards
	_wanted.visible = false
	_wanted.asked.connect(func(block: int) -> void: show_asked.emit(districts.buildings[districts.office_of(block)]))
	box.add_child(_wanted)
	box.add_child(_row)
	box.add_child(_ways)


func _make_uses() -> void:
	_uses.add_theme_constant_override(&"separation", 2)
	_uses.visible = false
	_sign_row = _use(S.mission_use_sign, S.mission_use_sign_price % roundi(Pull.S.form_paperwork), func() -> void:
		way_asked.emit(districts.buildings[districts.office_of(_look.can_sign())]))
	_grant_link = _use("", S.mission_use_grant_price % [roundi(Grants.S.paperwork), roundi(Grants.S.money)],
			grants.apply).get_child(0)


## A row with a link and its price.
func _use(words: String, price: String, does: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	var link := Button.new()
	link.text = words
	link.theme_type_variation = &"KraftButton"
	link.focus_mode = Control.FOCUS_NONE
	link.pressed.connect(does)
	row.add_child(link)
	var costs := IconLabel.new()
	costs.theme_type_variation = &"SlipText"
	costs.text = price
	costs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(costs)
	_uses.add_child(row)
	return row


func _draw() -> void:
	var peg := Rect2(Vector2(size.x * 0.62, -UI.peg_size.y * 0.55), UI.peg_size)
	draw_texture_rect(UI.peg_texture, peg, false)


## The edge of the slip that was here before, sticking out under this one.
func _draw_before() -> void:
	_before.draw_set_transform(size / 2.0, deg_to_rad(UI.slip_under_tilt))
	_before.draw_style_box(get_theme_stylebox(&"panel"), Rect2(-size / 2.0 + UI.slip_under, size))


func _process(delta: float) -> void:
	position.y = lerpf(position.y, _below() if _makes_way else _home, 1.0 - exp(-UI.slip_speed * delta))
	_fold_in -= delta
	_clock += delta
	_glad -= delta
	if not _folded and not _aside and _fold_in <= 0.0 and not _rect_has_mouse():
		_fold(true)
	_put_up()
	_timer -= delta
	if _timer > 0.0 or districts.buildings.is_empty():
		return
	_timer = UI.refresh
	news.look(_clock)
	_makes_way = _lies_on(_house_meant()) or frame.bars.needed and _lies_on(frame.bars.needed.building)
	_waits = pull.target if pull.target >= 0 and wishes.holds_back(pull.target) else -1
	_appealed = _appealed or _was_appeal and appeals.clerk == null
	var office := districts.headquarters
	var first := economy.has_kinds(office, economy.S.first_rooms)
	_chose = _chose or not pull.targets.is_empty() or not breaches.targets().is_empty()
	var best := _look.best_fitted()
	_shop = _shop or not best.slice(0, FIRST_FIT).has(false)
	_shops = _shops or not best.has(false)
	news.has_shop = _shop
	# Whoever has won a district knows what a house has: they ask for names as soon as somebody would sign.
	var knows := not StageProfile.now().early_rooms.is_empty() and (_chose or _look.can_ask())
	var won := districts.settled_count()
	var idle := _is_idle()
	visible = not districts.is_won()
	if not visible:
		return
	if not _appealed and appeals.clerk and not appeals.is_too_late():
		_was_appeal = true
		_show(0, S.mission_appeal % districts.name_of(districts.appealed),
				S.mission_appeal_rep if appeals.has_rep() else S.mission_appeal_hint, 0.0)
	elif _glad > 0.0:
		_show(0, S.mission_answered, "", 0.0)
	elif not _threw and not inspectors.out.is_empty():
		_show(0, S.mission_inspector if districts.settled_count() < Witnesses.I.seen_from_blocks else S.mission_inspector_later,
				S.mission_inspector_hint, 0.0)
	elif _surprise > 0.0 and surprise.can_be_told():
		_surprise -= UI.refresh
		_show(0, S.mission_inspector_later, S.mission_surprise_hint, 0.0)
	elif pull.asking() >= 0:
		_show(0, S.mission_last_name, "", 0.0)
	elif _open_office() >= 0:
		_open_for[_open_office()] = _open_for.get(_open_office(), 0.0) + UI.refresh
		_show(0, S.mission_open % districts.key_name(_open_office()), (S.mission_open_hint if population.missionary_count > 0
				else S.mission_open_none) % UI.number_word(Campaigns.S.office_reps), 0.0)
	elif party.is_on():   # what was done lies there until the banner has gone
		return
	elif not economy.fitted:
		_show(1, S.mission_build, S.mission_build_hint, _share(first), first)
	elif not _signed:
		var next := campaigns.next_in(districts.block_of(office))
		_show(2, S.mission_sign, S.mission_sign_hint, campaigns.progress_of(next))
	elif not _shop and not knows:
		_show(3, S.mission_shops, S.mission_shops_hint, _share(best.slice(0, FIRST_FIT)), best.slice(0, FIRST_FIT))
	elif not _shops and not knows:
		_show(3, S.mission_more, "", _share(best.slice(FIRST_FIT)), best.slice(FIRST_FIT))
	elif not _chose:
		_show(4, S.mission_choose, S.mission_choose_hint, 0.0)
	elif idle:
		var n := pull.would_sign(_idle_at)
		_show(IDLE, S.mission_idle, S.mission_idle_hint % [UI.number_word(n).to_lower(), "" if n == 1 else "s",
				districts.key_name(districts.index_of(_idle_at))], 0.0)
	elif won == 0:
		_show(WIN, S.mission_win, _look.full_line(), 0.0)
		_ways.refresh([pull.won_share(), _look.forced()], [pull.reached_share(), _look.forced(true)], _look.block_size())
	elif won == StageProfile.now().blocks_to_win - 1 and pull.targets.any(_look.has_one_left):
		_show(BLOCKS, S.mission_last_house, "", 0.0)
	elif yawns.asks_left > 0.0:
		_show(YAWN, S.mission_yawn, "", 0.0)
	elif shrine.is_news and shrine.is_here():
		_show(GIFT, S.mission_gift, "", 0.0)
	elif not _furnished and (_look.is_asked() or _look.taken_size() > 0):
		if _look.is_asked():
			_show(6, S.mission_asked, "", 0.0)
		else:
			_show(6, S.mission_furnish % UI.number_word(_look.taken_size()), S.mission_furnish_hint, 0.0)
	elif _heard > 0.0:
		_heard -= UI.refresh
		_show(WISHES, S.mission_heard % _heard_what, "", 0.0)
	elif favour.urged_left > 0.0 and not favour.is_out():
		_show(FAVOUR, S.mission_favour if favour.is_waiting() else S.mission_favour_after, "", 0.0)
	elif grants.urged_left > 0.0 and grants.can_apply():
		_show(GRANT, S.mission_grant, "", 0.0)
	elif not wishes.all.is_empty() and _wishes > 0.0:
		_wishes -= UI.refresh
		_show(WISHES, _blocks_to_go(won), S.mission_wishes_hint, 0.0)
	elif _waits >= 0:
		_show(WISHES, S.mission_waits % [districts.joined_in(_waits), districts.block_members(_waits).size()],
				S.mission_waits_hint % wishes.says(_waits).wanted, 0.0)
	elif _is_room_for_second():
		_second -= UI.refresh
		_show(SECOND, S.mission_second, S.mission_second_hint, 0.0)
	elif _is_plot_near(won):
		_plot -= UI.refresh
		_show(PLOT, S.mission_plot % districts.block_name(_look.near_plot()), S.mission_plot_hint, 0.0)
	elif _is_time_for_two():
		_two -= UI.refresh
		_show(TWO, S.mission_two, S.mission_two_both if pull.targets.size() > 1 else S.mission_two_hint, 0.0)
	else:
		if not wishes.all.is_empty():
			_show(BLOCKS, _blocks_to_go(won), S.mission_wishes_hint, 0.0)
		elif won == StageProfile.now().blocks_to_win - 1:   # with nothing under it
			_show(BLOCKS, S.mission_last, _look.again(), 0.0)
		else:
			_show(BLOCKS, StageProfile.now().goal, _look.full_line() if _look.full_line() != "" else _look.other_way(), 0.0)
	_row.show_wanted_back(appeals)
	_row.visible = _item in [BLOCKS, WISHES]
	var shows := _hint.text == S.mission_wishes_hint and not _aside
	if shows:
		_wanted.refresh()
	if shows != _wanted.visible:
		_wanted.visible = shows
		reset_size.call_deferred()
	_show_ways()
	_office.show_office(_look.place_for(0) if _task == S.mission_choose and not _aside else null, help.rig)
	_offer_to_show()
	_show_uses()
	_bar.visible = not _item in [BLOCKS, WIN, SECOND, TWO, WISHES, PLOT, GRANT, FAVOUR, GIFT, YAWN, IDLE]


## How many blocks are still needed.
func _blocks_to_go(won: int) -> String:
	var n := StageProfile.now().blocks_to_win - won
	return S.mission_last if n == 1 else S.mission_wishes % UI.number_word(n)


func _show_uses() -> void:
	var on := _item == GRANT and not _aside
	var signs := on and _look.can_sign() >= 0
	if on == _uses.visible and signs == _sign_row.visible:
		return
	_uses.visible = on
	_sign_row.visible = signs
	_grant_link.text = S.mission_use_grant[int(signs)]
	reset_size.call_deferred()


## Has a Fixer been without orders for a while, though there is an office for him (`_idle_at`): the one that
## wants a word, or where the most houses would sign. Once, and never again after he was sent.
func _is_idle() -> bool:
	if _idle < 0.0 or not economy.in_city:
		return false
	_idle_at = null
	var most := 0
	if population.agent_count > breaches.targets().size():
		for index in districts.keys:
			var office := districts.buildings[index]
			if breaches.why_not(office) != "" or breaches.has_fixer(office):
				continue
			var wish := wishes.of(districts.block_of(index))
			var n := pull.would_sign(office)
			if n > 0 and wish and not wish.is_true and wish.kind.sort == WishKind.Sort.WORD:
				n += WishSettings.WORD_FIRST
			if n > most:
				most = n
				_idle_at = office
	if _idle_at == null or _idle > S.mission_idle_after + S.mission_idle_seconds:
		_idle = -1.0 if _idle > S.mission_idle_after else 0.0
		return false
	_idle += UI.refresh
	return _idle > S.mission_idle_after


## The Secretary was touched: what is on the slip, and once that is said, news.
func _on_secretary_asked() -> void:
	if districts.is_won():
		_task = ""   # there is no step any more
	var line := _task.replace("[", "").replace("]", "")
	if _item == BLOCKS and _task == StageProfile.now().goal:   # that is on the slip
		line = S.mission_so_far % UI.number_word(StageProfile.now().blocks_to_win - districts.settled_count()).capitalize()
	if _task != "" and quiet.is_asking():   # in full: the player asked
		_said = _task
		news.tell("%s %s" % [line if line.ends_with(".") else line + ".", _hint.text], Voice.When.NOW)
		return
	if _said != _task and _task != "":
		_said = _task
		news.tell(line, Voice.When.NOW)
		return
	news.tell_next()


## The house the step is about, or null.
func _house_meant() -> Node3D:
	if _task == S.mission_sign:
		var next := campaigns.next_in(districts.block_of(districts.headquarters))
		return districts.buildings[next] if next >= 0 else null
	if _task == S.mission_asked:
		for index in districts.buildings.size():
			if districts.asks(index):
				return districts.buildings[index]
	var open := _open_office()
	if open >= 0 and _task == S.mission_open % districts.key_name(open):
		return districts.buildings[open]
	var wanted := appeals.building() if appeals.clerk else null
	return wanted if wanted and _task == S.mission_appeal % districts.name_of(districts.appealed) else null


## The house to be shown: that one, or where the next thing is to be done.
func _house_to_show() -> Node3D:
	match _task:
		S.mission_build, S.mission_favour, S.mission_favour_after: return districts.start_building()
		S.mission_shops, S.mission_more: return districts.buildings[_look.fitting] if _look.fitting >= 0 else null
		S.mission_choose: return _look.place_for(0)
		S.mission_last: return _look.last_place() if _hint.text != S.mission_wishes_hint else null   # there the photographs go to the blocks
		S.mission_last_name: return districts.buildings[pull.next_building(pull.asking())] if pull.asking() >= 0 else null
		S.mission_last_house: return _look.last_house()
		S.mission_second: return districts.buildings[_second_at] if _second_at >= 0 else null
	if _item == GIFT:
		return shrine.house()
	if _item == IDLE:
		return _idle_at
	if _item == GRANT:
		return null
	if _item == PLOT and _is_plot_near(districts.settled_count()):
		return districts.buildings[districts.office_of(_look.near_plot())]
	if _item == WISHES and _heard > 0.0:
		return districts.buildings[districts.office_of(_heard_in)]
	if _waits >= 0 and _item == WISHES:
		return districts.buildings[districts.office_of(_waits)]
	return _house_meant()


## "Show me" while that house is out of sight, and the hint, which names what can't be seen, is
## not; a step with no hint always has it. A block that waits for its wish has what brings that.
func _offer_to_show() -> void:
	_about = _house_to_show()
	var out := _about != null and not _item in [FAVOUR, GIFT] and EdgeLabel.is_out(camera, _about.global_position + Vector3.UP * BuildingBox.size_of(_about).y / 2.0)
	_helps = _waits >= 0 and _item == WISHES and _heard <= 0.0 and _wishes <= 0.0
	if _helps:
		out = false   # the hint is what they want
	var on := _about != null and (out or _helps or _hint.text == "") and not _aside
	_link.text = help.button(_waits) if _helps and help.why_not(_waits) == "" else S.mission_gift_link if _item == GIFT else S.mission_show
	if on != _link.visible or out != _is_out:
		_is_out = out
		_link.visible = on
		_lay_out()


func _lies_on(house: Node3D) -> bool:
	return house != null and Rect2(Vector2(position.x, _home), size).intersects(
			marks.bounds_of(house).grow_individual(0.0, UI.strip_string, 0.0, 0.0))   # with what hangs over it


## Where the screen is free under it.
func foot() -> float:
	return _home if _makes_way else get_rect().end.y


## Its other place: at the bottom of the screen, over the strip with the keys.
func _below() -> float:
	return get_viewport_rect().size.y - size.y - UI.slip_foot


## An office the Fixer has opened and nobody was sent to yet, while the slip says so; or -1.
func _open_office() -> int:
	for index in districts.keys:
		if districts.is_key_open(index) and not districts.is_yours(index) and campaigns.crew_sent(index) == 0 \
				and districts.state_of(districts.block_of(index)) == Districts.State.CLOSED \
				and _open_for.get(index, 0.0) < S.mission_open_seconds:
			return index
	return -1


## A taken office stands open, there is money, and one Secret Office at most: worth saying for
## a while, and then never again.
func _is_room_for_second() -> bool:
	if _second <= 0.0 or districts.settled_count() >= StageProfile.now().blocks_to_win or _second == S.mission_second_seconds and treasury.money < S.mission_second_from:
		return false
	var secret := int(_look.has_secret(districts.headquarters))
	var place := false
	for index in districts.keys:
		var there := _look.has_secret(index)
		if not place and districts.is_yours(index) and not there:
			place = true
			_second_at = index
		secret += int(there)
	if secret < 2 and place:
		return true
	_second_done = secret >= 2
	if _second < S.mission_second_seconds:   # it was on the slip, and is done
		_second = 0.0
	return false


## An empty lawn could be won: worth saying for a while.
func _is_plot_near(won: int) -> bool:
	return _plot > 0.0 and won >= S.mission_plot_from and _look.near_plot() >= 0


## The homes win one block and could win two: worth saying for a while, and then never again.
func _is_time_for_two() -> bool:
	if pull.targets.size() > 1 and not _two_chosen and not _two_done:
		_two_chosen = true
		_two = S.mission_two_seconds
	return _two > 0.0 and not pull.targets.is_empty() and pull.most() > 1 and (pull.targets.size() > 1
			or range(districts.block_count()).any(func(b: int) -> bool:
				return not pull.targets.has(b) and pull.why_not(b) == ""))


## Houses of two blocks within a minute: they are being won at once.
func _on_building_joined(index: int) -> void:
	_joined[districts.block_of(index)] = _clock
	if _joined.values().filter(func(at: float) -> bool: return _clock - at <= S.mission_two_within).size() > 1:
		_two_done = true
		_two = 0.0


## Has the player come to the step that asks for a block to win over.
func asks_for_block() -> bool:
	return _shops or _chose


static func _share(done: Array) -> float:
	return float(done.count(true)) / done.size()


## Where the Fixer goes on, or the office he could begin at; null when none is left.
func fixer_place() -> Node3D:
	return _look.place_for(1)


## Item `item` of the minutes (0: something that came up in between); of the parts of `title`
## in square brackets those that are `done` are struck through.
func _show(item: int, title: String, hint: String, value: float, done: Array = []) -> void:
	if _task != title:
		if title == S.mission_idle or title != S.mission_answered and (item == 0 or _item == 0 and not _threw or _item == SECOND and not _second_done \
				or _item == TWO and not _two_done or _item in [BLOCKS, WISHES, PLOT, GRANT, FAVOUR, GIFT, IDLE]):   # put off, not done
			_done.text = ""
		elif _task != "":
			_done.text = _task.replace("[", "").replace("]", "")
			_done.strike = 0.0
			create_tween().tween_property(_done, ^"strike", 1.0, UI.strike_seconds)
		_before.visible = item == 0 and _item > 0
		_item = item
		_caption.text = S.mission_item % mini(item, BLOCKS) if item > 0 else S.mission_urgent
		_write(title, done)
		_unfold()
	elif done != _parts:
		_write(title, done)
	if _hint.text != hint:
		_hint.text = hint
		_unfold()
	_bar.value = clampf(value, 0.0, 1.0)


func _write(title: String, done: Array) -> void:
	_task = title
	_parts = done
	var pieces := title.split("[")
	var out := pieces[0]
	for k in range(1, pieces.size()):
		var end := pieces[k].find("]")
		var part := pieces[k].left(end)
		if k <= done.size() and done[k - 1]:
			part = "[color=#%s][s]%s[/s][/color]" % [UI.muted.to_html(false), part]
		out += part + pieces[k].substr(end + 1)
	_title.text = out


## While City Hall's men are all over the place it hangs folded on its peg, but for what to do with them, and
## opens under the hand. So it does while a man hangs from the hand, or while it would hide a Fixer who can be lifted.
func _put_up() -> void:
	if not _up.visible:
		_open_room = size
	var hides := frame.open.people.hides_fixer(Rect2(Vector2(position.x, _home), _open_room))
	_clear_for = 0.0 if hides else _clear_for + get_process_delta_time()
	var up := frame.is_rush() and not _task in [S.mission_inspector, S.mission_inspector_later] and not _rect_has_mouse() \
			or frame.open.hand.held is Inspector or frame.open.hand.held is Citizen \
			or hides or _up.visible and _clear_for < UI.open_free_for and not _rect_has_mouse()
	if up != _up.visible:
		_up.visible = up
		_box.visible = not up
		_show_ways()
		reset_size()


## Open the slip again for a while: the step done, the hint.
func _unfold() -> void:
	_fold_in = UI.ways_seconds if _item == WIN else UI.collapse_seconds
	_fold(false)


func _fold(on: bool) -> void:
	_folded = on
	_lay_out()


## Down to its title while another paper lies under it; after that as it was.
func give_way(on: bool) -> void:
	if _aside != on:
		_aside = on
		_lay_out()


func _lay_out() -> void:
	var small := _folded or _aside
	_done.visible = not small and _done.text != ""
	_hint.visible = not _aside and not _is_out and _hint.text != ""   # it stays until the step is done
	_link.visible = _link.visible and not _aside
	_show_ways()
	reset_size()


## The two ways, while the slip is open; folded it is as narrow as ever.
func _show_ways() -> void:
	var on := _item == WIN and not (_folded or _aside)
	if on != _ways.visible:
		_ways.visible = on
		reset_size.call_deferred()
	custom_minimum_size.x = UI.minutes_up if _up.visible else UI.ways_width if on else S.mission_width


func _rect_has_mouse() -> bool:
	return get_global_rect().has_point(get_global_mouse_position())


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"item": _item, "title": _task,
			"signed": _signed,
			"shop": _shop, "shops": _shops, "chose": _chose, "threw": _threw,
			"appeal": _was_appeal, "appealed": _appealed, "furnished": _furnished, "second": _second,
			"two": _two, "wishes": _wishes, "plot": _plot, "surprise": _surprise, "idle": _idle}.merged(news.to_save())


func from_save(saved: Dictionary) -> void:
	_item = saved.item
	_write(saved.title, [])
	_caption.text = S.mission_item % mini(_item, BLOCKS) if _item > 0 else S.mission_urgent
	_done.text = ""
	_signed = saved.signed
	_shops = saved.shops
	_shop = saved.get("shop", _shops)
	_chose = saved.chose
	_threw = saved.threw
	_furnished = saved.get("furnished", false)
	_was_appeal = saved.get("appeal", false)
	_appealed = saved.get("appealed", false)
	_second = saved.get("second", _second)
	_two = saved.get("two", _two)
	_wishes = saved.get("wishes", _wishes)
	_plot = saved.get("plot", _plot)
	_surprise = saved.get("surprise", _surprise)
	_idle = saved.get("idle", _idle)
	news.from_save(saved)
