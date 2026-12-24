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

var _timer := 0.0
var _item := 0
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
var _fitting := -1        # the ordinary house of yours that has most of its rooms
var _is_out := false      # and it is out of sight
var _second_at := -1      # the office of yours a second Secret Office fits into
var _bar := ProgressBar.new()
var _row := BlockRow.new()
var _ways := TwoWays.new()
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
var _waits := -1          # the block whose wish the slip points to
var _second_done := false # it was trained, not put off
var _open_for := {}       # office index -> seconds the slip has said that it is open
var _said := ""           # the task the Secretary told last
var _news := 0            # the next of their news
var _told_paper := false   # one office is plenty before the first shop
var _told_reps := false   # what a Rep is: said once
var _told_goal := false   # and how many blocks it takes
var _told_dearer := false # and why the next one asks for more
var _candles_in := 0.0     # the time from which they speak of candles again
var _makes_way := false   # it would lie on the house it is about
var _home := 0.0          # where its top is otherwise


func _ready() -> void:
	_home = position.y
	campaigns.taken.connect(func(_b: Node3D) -> void: _signed = true)
	inspectors.thrown.connect(func(_i: Inspector) -> void: _threw = true)
	population.secretary_asked.connect(_on_secretary_asked)
	districts.building_joined.connect(_on_building_joined)
	appeals.answered.connect(func(_b: Node3D, how: Appeals.How) -> void:
		if how == Appeals.How.HOMES and _was_appeal and not _appealed:
			_glad = S.mission_answered_seconds)
	wishes.granted.connect(func(block: int) -> void:
		_heard = S.mission_heard_seconds
		_heard_what = wishes.of(block).kind.heard.replace("\n", " "))
	_ways.asked.connect(func(way: int) -> void: way_asked.emit(_place_for(way)))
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
	var box := VBoxContainer.new()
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
		elif _waits < 0 or not help.go(_waits):
			show_asked.emit(_about))
	box.add_child(_link)
	_make_uses()
	box.add_child(_uses)
	_bar.theme_type_variation = &"InkBar"
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 6.0
	box.add_child(_bar)
	box.add_child(_row)
	box.add_child(_ways)


func _make_uses() -> void:
	_uses.add_theme_constant_override(&"separation", 2)
	_uses.visible = false
	_sign_row = _use(S.mission_use_sign, S.mission_use_sign_price % roundi(Pull.S.form_paperwork), func() -> void:
		way_asked.emit(districts.buildings[districts.office_of(_can_sign())]))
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
	_timer -= delta
	if _timer > 0.0 or districts.buildings.is_empty():
		return
	_timer = UI.refresh
	_tell_news()
	_makes_way = _lies_on(_house_meant()) or frame.bars.needed and _lies_on(frame.bars.needed.building)
	_waits = pull.target if pull.target >= 0 and wishes.holds_back(pull.target) else -1
	_appealed = _appealed or _was_appeal and appeals.clerk == null
	var office := districts.headquarters
	var first := economy.has_kinds(office, economy.S.first_rooms)
	_chose = _chose or not pull.targets.is_empty() or not breaches.targets().is_empty()
	var best := _best_fitted()
	_shop = _shop or not best.slice(0, FIRST_FIT).has(false)
	_shops = _shops or not best.has(false)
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
		_show(0, S.mission_inspector, S.mission_inspector_hint, 0.0)
	elif _surprise > 0.0 and surprise.can_be_told():
		_surprise -= UI.refresh
		_show(0, S.mission_inspector, S.mission_surprise_hint, 0.0)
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
	elif not _shop:
		_show(3, S.mission_shops, S.mission_shops_hint, _share(best.slice(0, FIRST_FIT)), best.slice(0, FIRST_FIT))
	elif not _shops:
		_show(3, S.mission_more, "", _share(best.slice(FIRST_FIT)), best.slice(FIRST_FIT))
	elif not _chose:
		_show(4, S.mission_choose, S.mission_choose_hint, 0.0)
	elif idle:
		var n := pull.would_sign(_idle_at)
		_show(IDLE, S.mission_idle, S.mission_idle_hint % [UI.number_word(n).to_lower(), "" if n == 1 else "s",
				districts.key_name(districts.index_of(_idle_at))], 0.0)
	elif won == 0:
		_show(WIN, S.mission_win, _full_line(), 0.0)
		_ways.refresh([pull.won_share(), _forced()], [pull.reached_share(), _forced(true)], _block_size())
	elif won == StageProfile.now().blocks_to_win - 1 and pull.targets.any(_has_one_left):
		_show(BLOCKS, S.mission_last_house, "", 0.0)
	elif yawns.asks_left > 0.0:
		_show(YAWN, S.mission_yawn, "", 0.0)
	elif shrine.is_news and shrine.is_here():
		_show(GIFT, S.mission_gift, "", 0.0)
	elif not _furnished and (_is_asked() or _taken_size() > 0):
		if _is_asked():
			_show(6, S.mission_asked, "", 0.0)
		else:
			_show(6, S.mission_furnish % UI.number_word(_taken_size()), S.mission_furnish_hint, 0.0)
	elif _heard > 0.0:
		_heard -= UI.refresh
		_show(WISHES, S.mission_heard % _heard_what, "", 0.0)
	elif favour.urged_left > 0.0 and not favour.is_out():
		_show(FAVOUR, S.mission_favour if favour.is_waiting() else S.mission_favour_after, "", 0.0)
	elif grants.urged_left > 0.0 and grants.can_apply():
		_show(GRANT, S.mission_grant, "", 0.0)
	elif not wishes.all.is_empty() and _wishes > 0.0:
		_wishes -= UI.refresh
		var n := wishes.all.size()
		_show(WISHES, S.mission_wishes % [UI.number_word(n), UI.number_word(n).to_lower()],
				S.mission_wishes_hint % UI.number_word(StageProfile.now().blocks_to_win - won), 0.0)
	elif _waits >= 0:
		_show(WISHES, S.mission_waits % [districts.joined_in(_waits), districts.block_members(_waits).size()],
				S.mission_waits_hint % wishes.says(_waits).wanted, 0.0)
	elif _is_room_for_second():
		_second -= UI.refresh
		_show(SECOND, S.mission_second, S.mission_second_hint, 0.0)
	elif _near_plot(won) >= 0:
		_plot -= UI.refresh
		_show(PLOT, S.mission_plot % districts.block_name(_near_plot(won)), S.mission_plot_hint, 0.0)
	elif _is_time_for_two():
		_two -= UI.refresh
		_show(TWO, S.mission_two, S.mission_two_both if pull.targets.size() > 1 else S.mission_two_hint, 0.0)
	else:
		if won == StageProfile.now().blocks_to_win - 1:   # with nothing under it
			_show(BLOCKS, S.mission_last, _again(), 0.0)
		else:
			_show(BLOCKS, StageProfile.now().goal, _full_line() if _full_line() != "" else _other_way(), 0.0)
	_row.show_wanted_back(appeals)
	_row.visible = _item in [BLOCKS, WISHES]
	_show_ways()
	_offer_to_show()
	_show_uses()
	_bar.visible = not _item in [BLOCKS, WIN, SECOND, TWO, WISHES, PLOT, GRANT, FAVOUR, GIFT, YAWN, IDLE]


## The block where a house would sign now for the papers there are, or -1.
func _can_sign() -> int:
	for block in pull.targets:
		if pull.why_not_form(block) == "":
			return block
	return -1


func _show_uses() -> void:
	var on := _item == GRANT and not _aside
	var signs := on and _can_sign() >= 0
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


func _has_one_left(block: int) -> bool:
	return districts.block_members(block).size() - districts.joined_in(block) == 1


## The Secretary was touched: what is on the slip, and once that is said, news.
func _on_secretary_asked() -> void:
	if districts.is_won():
		_task = ""   # there is no step any more
	var line := _task.replace("[", "").replace("]", "")
	if _task != "" and quiet.is_asking():   # in full: the player asked
		_said = _task
		_tell("%s %s" % [line if line.ends_with(".") else line + ".", _hint.text], Voice.When.NOW)
		return
	if _said != _task and _task != "":
		_said = _task
		_tell(line, Voice.When.NOW)
		return
	_tell(S.news(_news), Voice.When.NOW)
	_news += 1


## A room of `kind` was taken in the hand: paper alone buys nothing, said once.
func on_room_taken(kind: RoomKind) -> void:
	if _told_paper or _shop or kind.makes_paperwork <= 0.0 or not districts.converted_buildings().any(func(b: Node3D) -> bool:
			return districts.number_of(districts.index_of(b)) == 2):
		return
	var makes := func(room: BuildingLayout.Piece) -> bool: return room.kind.makes_paperwork > 0.0
	if districts.converted_buildings().any(func(b: Node3D) -> bool:
			var layout := rooms.layout_of(districts.index_of(b))
			return layout.pieces.any(makes) or layout.drawings.any(makes)):
		_told_paper = true
		_tell(S.paper_news, Voice.When.NOW)


func _tell(line: String, when := Voice.When.IN_TURN) -> void:
	Voice.say(population.priest.body, line, when)


## What the Secretary says once by themselves: what the first Reps are for, and with the first
## block won how many it takes.
func _tell_news() -> void:
	if not economy.in_city or frame.is_open() or not said.is_free() or not is_instance_valid(population.priest.body):
		return
	if not _told_reps and population.missionary_count > 0:
		_told_reps = true
		_tell(S.rep_news)
	elif not _told_goal and districts.settled_count() == 1:
		_told_goal = true
		_tell(StageProfile.now().goal_news)
	elif not _told_dearer and districts.freed_count() == 1:
		_told_dearer = true
		_tell(S.dearer_news)
	elif _candles_in <= _clock and _is_crowd():
		_candles_in = _clock + S.candles_again
		Voice.say_about(population.priest.body, S.candles_news, shrine.house())


## More are out for City Hall than a hand can hold, a yawn is not far, and in the Shrine's house is room for
## more people.
func _is_crowd() -> bool:
	return shrine.is_here() and (inspectors.out.size() >= S.candles_crowd or appeals.clerk != null) \
			and shrine.candles >= Shrine.S.yawn_cost / 2.0 and shrine.candles < Shrine.S.yawn_cost \
			and rooms.layout_of(districts.gift).free_cells() > 0


## The house the step is about, or null.
func _house_meant() -> Node3D:
	if _task == S.mission_sign:
		var next := campaigns.next_in(districts.block_of(districts.headquarters))
		return districts.buildings[next] if next >= 0 else null
	if _task == S.mission_asked:
		for index in districts.buildings.size():
			if districts.asks(index):
				return districts.buildings[index]
	if _open_office() >= 0:
		return districts.buildings[_open_office()]
	return appeals.building() if appeals.clerk else null


## The house to be shown: that one, or where the next thing is to be done.
func _house_to_show() -> Node3D:
	match _task:
		S.mission_build, S.mission_favour, S.mission_favour_after: return districts.start_building()
		S.mission_shops, S.mission_more: return districts.buildings[_fitting] if _fitting >= 0 else null
		S.mission_choose: return _place_for(0)
		S.mission_second: return districts.buildings[_second_at] if _second_at >= 0 else null
	if _item == GIFT:
		return shrine.house()
	if _item == IDLE:
		return _idle_at
	if _item == GRANT:
		return null
	if _item == PLOT and _near_plot(districts.settled_count()) >= 0:
		return districts.buildings[districts.office_of(_near_plot(districts.settled_count()))]
	if _waits >= 0 and _item == WISHES:
		return districts.buildings[districts.office_of(_waits)]
	return _house_meant()


## "Show me" while that house is out of sight, and the hint, which names what can't be seen, is
## not; a step with no hint always has it. A block that waits for its wish has what brings that.
func _offer_to_show() -> void:
	_about = _house_to_show()
	var out := _about != null and not _item in [FAVOUR, GIFT] and EdgeLabel.is_out(camera, _about.global_position + Vector3.UP * BuildingBox.size_of(_about).y / 2.0)
	var helps := _waits >= 0 and _item == WISHES and _heard <= 0.0 and _wishes <= 0.0
	if helps:
		out = false   # the hint is what they want
	var on := _about != null and (out or helps or _hint.text == "") and not _aside
	_link.text = help.button(_waits) if helps and help.why_not(_waits) == "" else S.mission_gift_link if _item == GIFT else S.mission_show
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
	var secret := int(_has_secret(districts.headquarters))
	var place := false
	for index in districts.keys:
		var there := _has_secret(index)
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


## The block with an empty plot that could be won now, while none was and none is being; or -1.
func _near_plot(won: int) -> int:
	if _plot <= 0.0 or won < S.mission_plot_from:
		return -1
	var near := -1
	for block in districts.block_count():
		if not districts.has_plot(block):
			continue
		if pull.targets.has(block) or districts.state_of(block) != Districts.State.CLOSED \
				or breaches.has_fixer(districts.buildings[districts.office_of(block)]):
			return -1
		if near < 0 and pull.why_not(block) == "":
			near = block
	return near


func _has_secret(index: int) -> bool:
	return economy.has_kinds(index, [&"secret"])[0]


## Said when the pull is too short for the next building and no small home fits anywhere any more.
func _full_line() -> String:
	if pull.target < 0 or _waits >= 0 or economy.points_to_be >= pull.next_price() or rooms.has_home_place():
		return ""
	return S.mission_full if districts.settled_count() == 0 else S.mission_full_better


## A closed block that lacks nothing but its office, with nobody on the way there; "" for none.
func _again() -> String:
	for block in districts.block_count():
		if districts.state_of(block) == Districts.State.CLOSED and districts.is_partly_yours(block) \
				and not breaches.has_fixer(districts.buildings[districts.office_of(block)]):
			return S.mission_again % districts.block_name(block)
	return ""


## Who has won only one way so far, and does only that now, hears of the other.
func _other_way() -> String:
	if _again() != "" and pull.targets.is_empty():
		return _again()
	var freed := districts.freed_count()
	if freed == districts.settled_count() and breaches.targets().is_empty():
		return S.mission_also_fixer if population.agent_count > 0 else S.mission_also_secret
	return S.mission_also_homes if freed == 0 and pull.targets.is_empty() else ""


## The houses of the block that was taken.
func _taken_size() -> int:
	for block in districts.block_count():
		if districts.state_of(block) == Districts.State.TAKEN:
			return districts.block_members(block).size()
	return 0


## Is there a free block where a house asks the player in: not in one with a plot (Plots).
func _is_asked() -> bool:
	return range(districts.block_count()).any(func(block: int) -> bool:
		return districts.state_of(block) == Districts.State.FREE and not districts.has_plot(block))


## Has the player come to the step that asks for a block to win over.
func asks_for_block() -> bool:
	return _shops or _chose


static func _share(done: Array) -> float:
	return float(done.count(true)) / done.size()


## What the best of your other buildings has of its mail room, home and shop, and then of one
## more home and one more shop.
func _best_fitted() -> Array:
	var best := [false, false, false, false, false]
	for building in districts.planned_buildings():
		var index := districts.index_of(building)
		var have := {}
		for piece in rooms.layout_of(index).pieces:
			have[piece.kind.sort] = have.get(piece.kind.sort, 0) + 1
		if not districts.is_office(index) and not districts.is_guest(index):
			var homes: int = have.get(RoomKind.Sort.HOME, 0)
			var shops: int = have.get(RoomKind.Sort.SHOP, 0)
			var done := [have.has(RoomKind.Sort.UTILITY), homes > 0, shops > 0, homes > 1, shops > 1]
			if done.count(true) > best.count(true) or _fitting < 0:
				_fitting = index
				best = done
	return best


## Where `way` to win a block (TwoWays) goes on, or the nearest office where it can begin.
func _place_for(way: int) -> Node3D:
	if way == 0 and pull.target >= 0:
		return districts.buildings[districts.office_of(pull.target)]
	if way == 1 and not breaches.targets().is_empty():
		return breaches.targets()[0]
	var from := districts.start_building().global_position
	var best: Node3D = null
	for index in districts.keys:
		var office := districts.buildings[index]
		if pull.why_not(districts.block_of(index)) == "" and (best == null
				or office.global_position.distance_squared_to(from) < best.global_position.distance_squared_to(from)):
			best = office
	return best


## Where the Fixer goes on, or the office he could begin at; null when none is left.
func fixer_place() -> Node3D:
	return _place_for(1)


## The houses in the block being won: the one the homes pull at, or else the Fixer's.
func _block_size() -> int:
	var block := pull.target
	if block < 0:
		var at := breaches.targets()
		block = districts.block_of(districts.index_of(at[0]) if not at.is_empty() else districts.keys[0])
	return districts.block_members(block).size()


## How far the Fixer's way is on the closed block it has come farthest on: opening the office
## is half of it, the Reps taking it the other. With `soon` what he is doing counts as done.
func _forced(soon := false) -> float:
	var best := 0.0
	for index in districts.keys:
		if districts.state_of(districts.block_of(index)) != Districts.State.CLOSED:
			continue
		var building := districts.buildings[index]
		var bar := 1.0 if districts.is_key_open(index) else breaches.bar_of(building)
		if soon and breaches.doing_at(building):
			bar = minf(bar + breaches.settings.progress(breaches.doing_at(building)), 1.0)
		best = maxf(best, (bar + campaigns.progress_of(index)) / 2.0)
	return best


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
	custom_minimum_size.x = UI.ways_width if on else S.mission_width


func _rect_has_mouse() -> bool:
	return get_global_rect().has_point(get_global_mouse_position())


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"item": _item, "title": _task,
			"signed": _signed,
			"shop": _shop, "shops": _shops, "chose": _chose, "threw": _threw,
			"appeal": _was_appeal, "appealed": _appealed, "furnished": _furnished, "second": _second,
			"news": _news, "told_paper": _told_paper, "told_reps": _told_reps, "told_goal": _told_goal, "told_dearer": _told_dearer, "two": _two, "wishes": _wishes, "plot": _plot, "surprise": _surprise, "idle": _idle}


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
	_news = saved.get("news", 0)
	_told_paper = saved.get("told_paper", true)
	_told_reps = saved.get("told_reps", population.missionary_count > 0)
	_told_goal = saved.get("told_goal", districts.settled_count() > 0)
	_told_dearer = saved.get("told_dearer", districts.settled_count() > 0)
	_two = saved.get("two", _two)
	_wishes = saved.get("wishes", _wishes)
	_plot = saved.get("plot", _plot)
	_surprise = saved.get("surprise", _surprise)
	_idle = saved.get("idle", _idle)
