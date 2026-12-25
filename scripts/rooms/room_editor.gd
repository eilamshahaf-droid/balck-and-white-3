class_name RoomEditor
extends CanvasLayer
## The room editor: a building of yours as a dollhouse on the cutting mat with its front
## off (DollhouseView), the rooms on offer beside it (RoomPalette), what they come to
## (RoomTotals), what the homes pull at (PullCard) and, for an empty house, those it could be like
## (PlanPhotos). Pick a room, click a free place (rooms are never turned); with nothing in the
## hand, a click opens a closed room again. Opened from the building's tags ("Rooms") or by a double click;
## the game goes on behind it unless the player paused it.

const Sfx := preload("res://scripts/sfx.gd")
const THEME: Theme = preload("res://data/ui_theme.tres")
const S: DollhouseSettings = preload("res://data/dollhouse.tres")
const UI: UiSettings = preload("res://data/ui.tres")
const HINT := "LEFT CLICK place   ·   RIGHT CLICK or ESC put it down"
const HINT_TOUCH := "TAP a card, then a place"

@export var frame: DeskFrame
@export var rooms: Rooms
@export var menus: BuildingMenus
@export var districts: Districts
@export var economy: Economy
@export var treasury: Treasury
@export var faith: Faith
@export var pull: Pull
@export var campaigns: Campaigns
@export var inspectors: Inspectors
@export var appeals: Appeals
@export var tapes: Tapes
@export var mission: MissionCard
@export var pencil: Pencil
@export var rig: GodCamera
@export var wish_cards: WishCards
@export var favour: Favour
@export var shrine: Shrine
@export var yawns: Yawns
@export var population: Population

var _board := CuttingMat.new()
var _leaving := CuttingMat.new()   # the empty mat, going off the city
var _fading: Tween
var _title := Label.new()
var _number := HousePlate.new()    # the house's own, as on its roof
var _forms := AuditForms.new()     # City Hall's cards, as in the city
var _hint := Label.new()
var _opened_at := 0   # milliseconds
var _touch := false   # the last thing on the screen was a finger
var _view := DollhouseView.new()
var _pictures := RoomPictures.new(S)
var _palette := RoomPalette.new()
var _side := SideColumn.new()
var _totals := RoomTotals.new()
var _pull := PullCard.new()
var _race := RaceCard.new()
var _candles := ShrineCard.new()
var _likes := PlanPhotos.new()
var _had_undo := false
var _photos := TablePhotos.new()
var _last := LastPhoto.new()
var _back := Button.new()
var _pointer := MatPointer.new(S)
## The house it was open for last, or -1.
var last_planned := -1

var _index := -1
var _longest := 0.0                # the longest name in the city, in pixels
var _arrows: Array[Button] = []    # to the house of yours before and after this one
var _shown: Array[RoomKind] = []   # the kinds on offer for this building, in palette order
var _timer := 0.0
var _placed := 0   # rooms ever placed: after a few the hint has done its work


func _ready() -> void:
	layer = 4
	visible = false
	set_process(false)
	_board.theme = THEME
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_STOP
	_board.gui_input.connect(_on_gui_input)
	_board.resized.connect(_lay_out)
	add_child(_board)
	add_child(_pictures)
	var after := CanvasLayer.new()   # this layer is out of sight as soon as the house is left
	after.layer = layer
	add_child(after)
	_leaving.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_leaving.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leaving.visible = false
	after.add_child(_leaving)
	_build_house()
	_build_side()
	_board.add_child(_pointer)
	menus.rooms_requested.connect(open)
	districts.building_lost.connect(func(index: int) -> void:
		if visible and index == _index:
			close())
	rooms.changed.connect(_on_rooms_changed)
	rooms.placed.connect(func(_i: int, _p: BuildingLayout.Piece) -> void: _placed += 1)
	pencil.built.connect(_on_drawing_built)
	pencil.changed.connect(_look_at_plans)
	rooms.kinds_opened.connect(func() -> void:
		if visible:
			_offer(true))
	economy.changed.connect(_view.queue_redraw)
	inspectors.papers_shown.connect(func(_b: Node3D, _cost: float) -> void: _totals.redden_paper())
	inspectors.short_taken.connect(func(_b: Node3D, _taken: float) -> void: _totals.redden_paper())
	_lay_out()


## The numbers move while the game goes on behind the editor.
func _process(delta: float) -> void:
	rooms.layout_of(_index).looked_at += delta
	_timer -= delta
	if _timer <= 0.0:
		_timer = S.refresh
		_stand_side()
		_pointer.is_pencil = _view.would_draw()
		_palette.refresh()
		_view.next_floor.refresh(_index)
		_view.warn_of_tearing(ExposureDial.warning(inspectors, Seals.S.tear_exposure))
		if _had_undo != rooms.undo_rooms(_index).is_empty():
			_had_undo = not _had_undo
			_look_at_plans()
		if _pictures.look != shrine.look():
			_pictures.look = shrine.look()
			_view.queue_redraw()
		var change := _change()
		_totals.refresh(_index, change)
		var more := 0.0
		if change:
			more = economy.plan(_index, change.adding, change.leaving).points - economy.plan(_index).points
		_pull.refresh(more)
		_candles.refresh(_index)
		var ghost := _view.ghost
		if ghost and change == null:   # no place under the hand yet
			more = _view.points_there(ghost) - economy.plan(_index).points
		var needs := economy.words.needs_of(_index, ghost) if ghost else ""
		_race.refresh(ghost != null, more, more + ghost.points * (1.0 - Economy.S.lacking_share) if needs != "" else more, needs)
		_pull.visible = mission.asks_for_block()   # not before there is one to choose


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and _opened_at + S.second_click * 1000.0 > Time.get_ticks_msec():
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		_pointer.position = (event as InputEventMouseMotion).position
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			_by_touch(false)
	elif event is InputEventScreenTouch:
		_by_touch(true)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _view.ghost:
			_hold(null)
		else:
			close()
		get_viewport().set_input_as_handled()


## He plays with a finger: no arrow, and the hint says so.
func _by_touch(on: bool) -> void:
	if on == _touch:
		return
	_touch = on
	_pointer.modulate.a = 0.0 if on else 1.0
	if _hint.visible:
		_set_hint(_hint_place())


func _hint_place() -> String:
	return HINT_TOUCH if _touch else HINT


func open(building: Node3D) -> void:
	_index = districts.index_of(building)
	_likes.is_aside = frame.is_rush()
	last_planned = _index
	_view.index = _index
	_write_title()
	_photos.clear()
	_look_at_plans()
	_view.point_to(Vector2(-1.0, -1.0))
	_offer()
	_hold(null)
	_view.greet()
	if districts.is_gift(_index):
		shrine.look_in()
	_show(true)
	_opened_at = Time.get_ticks_msec()
	Sfx.ui(get_tree(), &"open")
	_pointer.position = _board.get_local_mouse_position()


## Is the player in the house `building`.
func is_in(building: Node3D) -> bool:
	return visible and _index >= 0 and districts.buildings[_index] == building


## Open the house `building` with a room of `kind` in the hand.
func open_with(building: Node3D, kind: RoomKind) -> void:
	open(building)
	_hold(kind)


## Open the headquarters on its cellar.
func open_cellar() -> void:
	open(districts.start_building())
	_view.slide(true)


## The house of yours after this one, or before it, by their numbers; one that has none yet
## (it only asked) comes last.
func _open_next(step: int) -> void:
	open(_house_beside(step))


## The house of yours `step` numbers on from this one, round and round.
func _house_beside(step: int) -> Node3D:
	var all := districts.planned_buildings()
	var place := func(b: Node3D) -> int: return posmod(districts.number_of(districts.index_of(b)) - 1, 1000)
	all.sort_custom(func(a: Node3D, b: Node3D) -> bool: return place.call(a) < place.call(b))
	return all[posmod(all.find(districts.buildings[_index]) + step, all.size())]


## Which way, and the plate of the house there; one with no number yet is only a house.
func _draw_arrow(arrow: Button, step: int) -> void:
	if _index < 0:
		return
	var number := districts.number_of(districts.index_of(_house_beside(step)))
	var down := Vector2(0.0, 2.0 if arrow.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED] else -1.0)
	var middle := arrow.size / 2.0 + down
	var font := arrow.get_theme_font(&"font", &"Number")
	arrow.draw_string(font, middle + Vector2(S.title_arrow.x * 0.27 * step - 7.0, 9.0), "<" if step < 0 else ">",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 26, UI.ink)
	var plate := Rect2(middle - Vector2(S.title_arrow.x * 0.13 * step, 0.0) - UI.plate_size / 2.0, UI.plate_size)
	if number > 0:
		HousePlate.draw_on(arrow, plate, str(number))
	else:
		UiIcon.draw_on(arrow, UiIcon.Kind.HOUSE, plate)


## The number and the name of the house, between two arrows to the next ones. The arrows stand
## clear of the longest name in the city, so they are always in the same place.
func _write_title() -> void:
	var size_in := _title.get_theme_font_size(&"font_size")
	var font := _title.get_theme_font(&"font")
	var number_wide := 0.0
	if _index >= 0:
		_title.text = districts.title_of(_index).to_upper()   # a plain house is its number
		_number.number = districts.number_of(_index)   # a house that only asked has none yet
		number_wide = _number.size.x + (S.title_gap if _title.text != "" else 0.0) if _number.visible else 0.0
	_title.reset_size()
	if _longest == 0.0:
		for i in districts.buildings.size():
			_longest = maxf(_longest, font.get_string_size(districts.title_of(i).to_upper(),
					HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_in).x)
	var middle := Vector2(_view.position.x + _view.size.x / 2.0, S.title_middle)
	var field := minf(_longest + S.title_number, _view.size.x - (S.title_arrow.x + S.title_gap) * 2.0)
	_title.position = middle + Vector2((number_wide - _title.size.x) / 2.0, -_title.size.y / 2.0)
	_number.position = Vector2(_title.position.x - number_wide, middle.y - _number.size.y / 2.0)
	for k in _arrows.size():
		var arrow := _arrows[k]
		arrow.visible = _index >= 0 and districts.planned_buildings().size() > 1
		arrow.position = middle + Vector2((field / 2.0 + S.title_gap) * (1.0 if k == 1 else -1.0)
				- (0.0 if k == 1 else S.title_arrow.x), -S.title_arrow.y / 2.0)
		arrow.queue_redraw()


## Put out the rooms this building can have; new ones come sliding in, with `still` under the
## cards that are out already.
func _offer(still := false) -> void:
	_shown.clear()
	var locked: Array[RoomKind] = []
	for kind in rooms.settings.kinds:
		if rooms.holder_of(kind) >= 0 and not mission.asks_for_block():   # one thing at a time
			continue
		if rooms.offers(_index, kind):
			(locked if rooms.is_locked(kind) else _shown).append(kind)
		elif kind.tell_elsewhere and not rooms.is_locked(kind) and not districts.is_gift(_index):
			_shown.append(kind)
	_palette.offer(_index, _shown, locked, still)
	_palette.in_hand = _view.ghost
	if not rooms.unseen.is_empty():
		_palette.slide_in(rooms.unseen)


func close() -> void:
	if visible:
		Sfx.ui(get_tree(), &"close")
	_show(false)
	rooms.end_undo()
	_photos.clear()
	if _view.is_pulling():
		_view.let_go_of_paper()
		_pointer.is_glove = false
	_index = -1
	_view.index = -1


## The picture of `kind`, or null while it is being taken (HeldCards).
func picture_of(kind: RoomKind) -> Texture2D:
	return _pictures.picture(kind)


## The photographer of the rooms, for others who show a house cut open.
func photographer() -> RoomPictures:
	return _pictures


## Are photographs of rooms still being taken.
func is_picturing() -> bool:
	return _pictures.is_busy()


## Take the first room's picture before anybody asks (WarmUp).
func warm_up() -> void:
	_view.warm_up(rooms.settings.kinds[0])


## The mat comes in over the city, and an empty one goes off it again.
func _fade(on: bool) -> void:
	if _fading:
		_fading.kill()
	get_viewport().disable_3d = false
	_leaving.visible = not on
	var mat: Control = _board if on else _leaving
	mat.modulate.a = 0.0 if on else 1.0
	_fading = create_tween()
	_fading.tween_property(mat, ^"modulate:a", 1.0 if on else 0.0, S.mat_seconds)
	_fading.tween_callback(func() -> void:
		_leaving.visible = false
		get_viewport().disable_3d = on)


## The mat hides the whole city, so nothing of it is drawn while the editor is up.
func _show(on: bool) -> void:
	if visible != on:
		_fade(on)
	visible = on
	pencil.hand_full = on and _view.ghost != null
	set_process(on)
	_last.is_on = on
	economy.in_city = not on
	rig.set_process(not on)   # nor do the wheel and the keys move a city nobody sees
	rig.set_process_unhandled_input(not on)


## What a click would change now, or null: the room in the hand if it can be paid for, or
## the room the hand would take out.
func _change() -> RoomTotals.Change:
	if _view.is_resting() or _view.hover.x < 0 or _view.draft_under():
		return null   # the room just placed is counted already, a drawing changes nothing
	var change := RoomTotals.Change.new()
	if _view.ghost:
		if not _view.leaving.is_empty() and not rooms.swaps(_index, _view.ghost).has(_view.aim):
			return null   # who lives there stays
		change.adding = _view.ghost
		change.leaving = _view.leaving
		if rooms.why_not_have(_index, _view.ghost, change.leaving) == "":
			var backs := rooms.backs(change.leaving)
			change.money = backs.x - rooms.money_of(_view.ghost)
			change.paperwork = backs.y - rooms.paperwork_of(_view.ghost)
		return change
	var piece := _view.taking_out()
	if piece == null:
		return null
	change.leaving = [piece]
	change.money = rooms.money_back(piece)
	change.paperwork = rooms.paperwork_back(piece)
	return change


## Take `kind` in the hand, or with null put down what is there.
func _hold(kind: RoomKind) -> void:
	_view.ghost = kind
	pencil.hand_full = kind != null
	if kind:
		_view.stir()
		_view.slide(kind.cellar)
	_view.find_open()
	_set_hint("" if _placed >= S.hint_rooms else _hint_place())
	_palette.in_hand = kind
	if _likes.visible:
		_lay_out()
	_refresh()


func _refresh() -> void:
	_timer = 0.0
	_view.queue_redraw()
	_palette.queue_redraw()


func _on_picked(kind: RoomKind) -> void:
	if not rooms.offers(_index, kind):
		Sfx.ui(get_tree(), &"error")
		return
	Sfx.ui(get_tree(), &"click")
	_view.point_to(_view.get_local_mouse_position())   # the hand is on the card, not where it left the house
	_hold(kind)
	mission.news.on_room_taken(kind)


func _set_hint(text: String) -> void:
	_hint.text = text
	_hint.visible = text != ""
	_center(_hint)


## Where words said in here lie (SaidLine): at the right under the numbers, down to the buttons.
func said_room() -> Rect2:
	var top := _side.foot() + S.margin
	return Rect2(_side.position.x, top, S.card_width, _back.position.y - S.button_gap - top)


## Under the house, in its middle.
func _center(label: Label) -> void:
	label.reset_size()
	label.position = Vector2(_view.position.x + (_view.size.x - label.size.x) / 2.0,
			_board.size.y - S.hint_up)


func _on_rooms_changed(index: int) -> void:
	if index == _index and visible:
		_view.find_open()
		_palette.find_places()
		_look_at_plans()
		_refresh()


func _on_gui_input(event: InputEvent) -> void:
	if _view.is_pulling():
		_pull_paper(event)
	elif event is InputEventMouseMotion:
		if _view.point_to((event as InputEventMouseMotion).position - _view.position):
			_timer = 0.0
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_view.point_to(event.position - _view.position)   # a finger comes down with no way there
			if _view.guest_under():
				if favour.take():
					close()
			elif _view.seal_under() != SealPainter.On.NOTHING:
				_click_seal(event.position - _view.position)
			else:
				if _likes.visible and not _likes.is_aside:
					_likes.is_aside = true
					_lay_out()
				_click(_view.shape.cell_at(event.position - _view.position))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if _view.draft_under() and _view.ghost == null:
				_rub_out()
			else:
				_hold(null)


## City Hall's paper was clicked: one of its slips, or the paper itself, which can be pulled at.
func _click_seal(at: Vector2) -> void:
	var on := _view.seal_under()
	if on == SealPainter.On.PAPERS_SLIP:
		if rooms.seals.open(_index):
			Sfx.ui(get_tree(), &"seal_broken")
			return
	elif rooms.seals.why_not_tear(_index) == "":
		if on == SealPainter.On.PAPER:
			_view.take_paper(at)
			_pointer.is_glove = true
		else:
			_tear()
		return
	_pointer.wag()
	Sfx.ui(get_tree(), &"error")


## The hand has hold of the paper.
func _pull_paper(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if not _view.pull_paper((event as InputEventMouseMotion).position - _view.position):
			return
		_tear()
	elif event is InputEventMouseButton and not event.pressed:
		_view.let_go_of_paper()
	else:
		return
	_pointer.is_glove = false


func _tear() -> void:
	Sfx.ui(get_tree(), &"seal_torn")
	var before := faith.exposure
	rooms.seals.tear(_index)
	_totals.show_exposure(before, faith.exposure)


## The drawing under the hand goes.
func _rub_out() -> void:
	pencil.rub_out(_view.draft_under())
	Sfx.ui(get_tree(), &"pencil_rub")


func _click(cell: Vector2i) -> void:
	if _view.is_resting() or cell.x < 0:
		return
	if cell.y < 0:
		if _view.slide(true):   # only its top was to be seen
			return
	else:
		_view.slide(false)   # and the click counts for what lies under it now
	if _view.draft_under():
		if _view.is_on_eraser():
			_rub_out()
		elif pencil.take_up(_view.draft_under()) or pencil.put_next(_view.draft_under()):
			Sfx.ui(get_tree(), &"ticket")
		else:   # next already, and the money isn't there
			_pointer.wag()
			Sfx.ui(get_tree(), &"error")
	elif _view.taking_out():
		rooms.remove(_index, cell)
		Sfx.ui(get_tree(), &"room_removed")
	elif _view.ghost:
		var at := _view.aim + _view.ghost.cells[0]
		var swaps := not _view.leaving.is_empty()
		if rooms.swap(_index, _view.ghost, _view.aim) if swaps else rooms.place(_index, _view.ghost, _view.aim):
			_view.tick(rooms.layout_of(_index).piece_at(at))
			if swaps:
				_hold(null)
			else:
				_put_down_unless_more()
		elif _view.would_draw():
			_view.rest_on(pencil.draw(_index, _view.ghost, _view.aim))
			Sfx.ui(get_tree(), &"pencil")
			_put_down_unless_more()
		else:
			_view.shake()
			if _view.leaving.any(func(p: BuildingLayout.Piece) -> bool: return p.tenant):
				_view.wave()
			if rooms.is_too_dear(_view.ghost):
				_palette.jump_price()
				_pointer.wag()
			Sfx.ui(get_tree(), &"error")
	elif _view.chalk_under():
		_take_chalk(_view.chalk_under())
	else:
		var piece := rooms.layout_of(_index).piece_at(cell)
		if piece and piece.taped > 0.0:
			tapes.pull(_index)
		elif piece and not piece.open and not rooms.reopen(_index, piece):
			Sfx.ui(get_tree(), &"error")


## The outline on the cellar's wall was clicked: that room is in the hand, over it.
func _take_chalk(kind: RoomKind) -> void:
	if rooms.is_locked(kind):
		_view.shake()
		Sfx.ui(get_tree(), &"error")
	else:
		_on_picked(kind)


## The hand keeps the room while another of its kind could go into the house.
func _put_down_unless_more() -> void:
	if _view.ghost.one_each or not rooms.has_place(_index, _view.ghost):
		_hold(null)


## The houses this one could be like, while it is empty; there is nothing to take out then.
func _look_at_plans() -> void:
	if _index < 0:
		return
	_view.plan = null
	_likes.look(_index)
	_lay_out()


func _on_plan_pointed(plan: HousePlan) -> void:
	if plan:
		_hold(null)
	_view.plan = plan
	_pull.modulate.a = 0.0 if plan else 1.0   # the large photograph lies over it


func _on_plan_chosen(plan: HousePlan) -> void:
	Sfx.ui(get_tree(), &"pencil" if pencil.draw_house(_index, plan) else &"error")


## A drawing was paid for: its colour comes, if this is its house.
func _on_drawing_built(index: int, piece: BuildingLayout.Piece, drawing: BuildingLayout.Piece) -> void:
	if visible and index == _index:
		_view.rise(piece, drawing)


## The house of the next in line.
func _on_asked(index: int) -> void:
	if index != _index:
		open(districts.buildings[index])


## One floor more, on the roof.
func _on_floor_pressed() -> void:
	if menus.choose(&"floors", districts.buildings[_index]):
		_view.give_way()
	else:
		_pointer.wag()
		Sfx.ui(get_tree(), &"error")


func _on_undo() -> void:
	Sfx.ui(get_tree(), &"room_removed" if rooms.undo(_index) else &"error")
	_refresh()


# --- Building the screen ---

func _build_house() -> void:
	_title.theme_type_variation = &"MatTitle"
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_title)
	_number.letters = S.title_plate_font
	_number.size = S.title_plate
	_board.add_child(_number)
	_view.settings = S
	_view.rooms = rooms
	_view.economy = economy
	_view.pictures = _pictures
	_view.pencil = pencil
	_view.favour = favour
	_view.shrine = shrine
	_view.population = population
	_view.papers_over = func() -> Rect2: return Rect2(_likes.covers().position - _view.position, _likes.covers().size)
	_view.next_floor.pressed.connect(_on_floor_pressed)
	_board.add_child(_view)
	for step: int in [-1, 1]:
		var arrow := Button.new()
		arrow.theme_type_variation = &"TapeButton"
		arrow.focus_mode = Control.FOCUS_NONE
		arrow.custom_minimum_size = S.title_arrow
		arrow.draw.connect(_draw_arrow.bind(arrow, step))
		arrow.size = arrow.custom_minimum_size
		arrow.pressed.connect(_open_next.bind(step))
		_board.add_child(arrow)
		_arrows.append(arrow)
	_palette.settings = S
	_palette.rooms = rooms
	_palette.economy = economy
	_palette.pencil = pencil
	_palette.picked.connect(_on_picked)
	_palette.asked_where.connect(func(office: int) -> void:
		close()
		rig.show_place(districts.buildings[office].global_position, false, districts.buildings[office]))
	_board.add_child(_palette)
	_hint.theme_type_variation = &"HintTape"
	_hint.text = HINT
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_hint)


func _build_side() -> void:
	_side.add_theme_constant_override(&"separation", 18)
	_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_side)
	_totals.settings = S
	_totals.rooms = rooms
	_totals.economy = economy
	_totals.treasury = treasury
	_totals.faith = faith
	_totals.pencil = pencil
	_totals.asked.connect(_on_asked)
	_race.settings = S
	_race.appeals = appeals
	_side.add_child(_race)
	_side.add_child(_totals)
	_candles.shrine = shrine
	_candles.wide = S.card_width
	_side.add_child(_candles)
	_pull.settings = S
	_pull.economy = economy
	_pull.districts = districts
	_pull.pull = pull
	_pull.inspectors = inspectors
	_pull.cards = wish_cards
	_side.add_child(_pull)
	_likes.settings = S
	_likes.rooms = rooms
	_likes.economy = economy
	_likes.pencil = pencil
	_likes.pointed.connect(_on_plan_pointed)
	_likes.chosen.connect(_on_plan_chosen)
	_back.theme_type_variation = &"TapeButton"
	_back.text = "Back"
	_back.pressed.connect(close)
	_back.focus_mode = Control.FOCUS_NONE
	# Always in the same corner, whatever the papers above them say.
	_board.add_child(_back)
	_board.add_child(_likes)
	_forms.planner = true
	_forms.inspectors = inspectors
	_forms.pull = pull
	_forms.districts = districts
	_forms.faith = faith
	_forms.rig = rig
	_forms.tapes = tapes
	_forms.yawns = yawns
	_forms.asked.connect(close)
	_board.add_child(_forms)
	_photos.settings = S
	_photos.rooms = rooms
	_photos.view = _view
	_photos.pictures = _pictures
	_photos.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photos.undo_pressed.connect(_on_undo)
	_board.add_child(_photos)
	_last.districts = districts
	_last.pull = pull
	_last.campaigns = campaigns
	_last.appeals = appeals
	_last.rig = rig
	_last.asked.connect(func(house: Node3D) -> void:
		close()
		rig.show_place(house.global_position, false, house))
	_board.add_child(_last)


func _lay_out() -> void:
	var screen := _board.size
	var left := S.margin + S.palette_width
	var right := S.margin + S.card_width
	_palette.position = Vector2(S.margin, S.title_room - 14.0)
	_palette.size = Vector2(S.palette_width, screen.y - S.title_room - 8.0)
	_view.position = Vector2(left, S.title_room)
	_view.size = Vector2(screen.x - left - right, screen.y - S.title_room - S.hint_room)
	_write_title()
	_side.position.x = screen.x - right
	_side.size = Vector2(S.card_width, 0.0)
	_back.reset_size()
	_back.position = screen - Vector2.ONE * S.margin - _back.size
	var buttons := _back.position.y
	if _index >= 0 and _likes.visible:
		_likes.lie(Rect2(_view.position + _view.shape.house().position, _view.shape.house().size),
				Vector2(_side.position.x, buttons - S.button_gap - _likes.tall()), _view.ghost != null)
	_last.corner = Vector2(_back.position.x + _back.size.x, buttons - S.button_gap)
	_stand_side()
	_set_hint(_hint.text)
	_board.queue_redraw()


## The papers at the right: under City Hall's, over the button and the photographs, and clear of the two ways through a
## seal, which don't move while the hand is on one.
func _stand_side() -> void:
	if _index < 0 or _view.seal_under() in [SealPainter.On.PAPERS_SLIP, SealPainter.On.TEAR_SLIP]:
		return
	var buttons := _back.position.y - S.button_gap
	var want := Rect2() if _photos.has_photos() else _view.ways_wanted()
	if want.has_area():
		want.position += _view.position
		if want.end.x > _board.size.x - S.button_gap:
			want = Rect2()
	_side.stand(maxf(S.title_room - 14.0, _forms.foot()), buttons - (_likes.tall() if _likes.visible else 0.0), want)
	var ways := _side.tags
	if ways.has_area():
		ways.position -= _view.position
	if ways != _view.beside:
		_view.beside = ways
		_view.queue_redraw()
	var foot := _side.foot() + S.margin
	_photos.table = Rect2(_side.position.x, foot, S.card_width, buttons - foot)
