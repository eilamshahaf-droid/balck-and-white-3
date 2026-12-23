class_name MissionCard
extends PanelContainer
## The one thing to do next, the "minutes": a lined paper slip held by a clothes peg
## (the UI brief), with the item number, the step just done struck through in red pen,
## the step now and a thin bar. After a while it folds back to the step alone; the mouse
## over it opens it again. One step at a time (the trial's brief): fit out the
## headquarters, hurry a neighbour, fit out the new building, choose a block, throw the
## inspector, win the block; then on to all of them. Each step follows what really happened
## and, once done, never comes back. Texts are in data/districts.tres ("Missions").

const WIN := 5   # the step that stays open until the player acts on it
const BLOCKS := 7   # the way to the end: it shows the row of blocks
const S: DistrictSettings = preload("res://data/districts.tres")
const UI: UiSettings = preload("res://data/ui.tres")

@export var districts: Districts
@export var campaigns: Campaigns
@export var pull: Pull
@export var economy: Economy
@export var inspectors: Inspectors
@export var breaches: Breaches
@export var rooms: Rooms

var _timer := 0.0
var _item := 0
var _caption := Label.new()
var _done := StrikeLabel.new()
var _title := RichTextLabel.new()
var _task := ""           # the step now, as it stands in the settings
var _parts: Array = []    # which of its parts are done
var _hint := Label.new()
var _bar := ProgressBar.new()
var _row := BlockRow.new()
var _folded := false
var _aside := false       # another paper needs the room under it
var _fold_in := 0.0
# Steps done, latched so a step never shows twice.
var _fitted := false      # the headquarters has its first three rooms
var _signed := false      # a neighbour signed over
var _shops := false       # a building with its mail room, homes and shops
var _chose := false       # a block to win over, one way or the other
var _threw := false       # an inspector thrown
var _better := false      # a room that the first block opened
var _began := false       # a home or a Secret Office since a block was chosen


func _ready() -> void:
	campaigns.taken.connect(func(_b: Node3D) -> void: _signed = true)
	inspectors.thrown.connect(func(_i: Inspector) -> void: _threw = true)
	rooms.placed.connect(func(_i: int, piece: BuildingLayout.Piece) -> void:
		_better = _better or piece.kind.after_blocks > 0
		_began = _began or _item == WIN and (piece.kind.sort == RoomKind.Sort.HOME or piece.kind.fixers > 0))
	theme_type_variation = &"Slip"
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
	box.add_child(_title)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.theme_type_variation = &"SlipText"
	box.add_child(_hint)
	_bar.theme_type_variation = &"InkBar"
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 6.0
	box.add_child(_bar)
	box.add_child(_row)


func _draw() -> void:
	var peg := Rect2(Vector2(size.x * 0.62, -UI.peg_size.y * 0.55), UI.peg_size)
	draw_texture_rect(UI.peg_texture, peg, false)


func _process(delta: float) -> void:
	_fold_in -= delta
	if not _folded and not _aside and _fold_in <= 0.0 and not _rect_has_mouse() and (_item != WIN or _began):
		_fold(true)
	_timer -= delta
	if _timer > 0.0 or districts.buildings.is_empty():
		return
	_timer = UI.refresh
	var office := districts.headquarters
	var first := _has(office, [&"mail", &"small_apartment", &"office"])
	_fitted = _fitted or not first.has(false)
	_chose = _chose or pull.target >= 0 or not breaches.targets().is_empty()
	var best := _best_fitted()
	_shops = _shops or not best.has(false)
	var won := districts.settled_count()
	var all := districts.keys.size()
	if won == all:
		_show(8, S.mission_done, S.mission_done_hint, 1.0)
	elif not _threw and not inspectors.out.is_empty():
		_show(0, S.mission_inspector, S.mission_inspector_hint, 0.0)
	elif not _fitted:
		_show(1, S.mission_build, S.mission_build_hint, _share(first), first)
	elif not _signed:
		var next := campaigns.next_in(districts.block_of(office))
		_show(2, S.mission_sign, S.mission_sign_hint, campaigns.progress_of(next))
	elif not _shops:
		_show(3, S.mission_shops, S.mission_shops_hint, _share(best), best)
	elif not _chose:
		_show(4, S.mission_choose, S.mission_choose_hint, 0.0)
	elif won == 0:
		_show(WIN, S.mission_win, S.mission_win_hint, _winning())
	elif not _better:
		_show(6, S.mission_rooms, S.mission_rooms_hint, 0.0)
	else:
		_show(BLOCKS, S.mission_blocks, "", 0.0)
	_row.show_blocks(districts.freed_count(), won - districts.freed_count())
	_row.visible = _item == BLOCKS
	_bar.visible = _item != BLOCKS


## Which of `wanted` (room ids; any home does for the small apartment) stand in building `index`.
func _has(index: int, wanted: Array[StringName]) -> Array:
	var there := {}
	for piece in rooms.layout_of(index).pieces:
		there[&"small_apartment" if piece.kind.sort == RoomKind.Sort.HOME else piece.kind.id] = true
	return wanted.map(func(id: StringName) -> bool: return there.has(id))


static func _share(done: Array) -> float:
	return float(done.count(true)) / done.size()


## What the best of your other buildings has of its mail room, home and two shops.
func _best_fitted() -> Array:
	var best := [false, false, false]
	for building in districts.converted_buildings():
		var index := districts.index_of(building)
		var have := {}
		for piece in rooms.layout_of(index).pieces:
			have[piece.kind.sort] = have.get(piece.kind.sort, 0) + 1
		if not districts.is_office(index):
			var done := [have.has(RoomKind.Sort.UTILITY), have.has(RoomKind.Sort.HOME),
					have.get(RoomKind.Sort.SHOP, 0) >= 2]
			if done.count(true) > best.count(true):
				best = done
	return best


## How far the block being won is: buildings that came over, or how open its office is.
func _winning() -> float:
	if pull.target >= 0:
		return float(districts.joined_in(pull.target)) / districts.block_members(pull.target).size()
	var best := 0.0
	for building in breaches.targets():
		best = maxf(best, breaches.bar_of(building))
	return best


## Item `item` of the minutes (0: something that came up in between); of the parts of `title`
## in square brackets those that are `done` are struck through.
func _show(item: int, title: String, hint: String, value: float, done: Array = []) -> void:
	if _task != title:
		if _task != "":
			_done.text = _task.replace("[", "").replace("]", "")
			_done.strike = 0.0
			create_tween().tween_property(_done, ^"strike", 1.0, UI.strike_seconds)
		_item = item
		_caption.text = S.mission_item % item if item > 0 else S.mission_urgent
		_write(title, done)
		_unfold()
	elif done != _parts:
		_write(title, done)
	if _hint.text != hint:
		_hint.text = hint
		_lay_out()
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
	_fold_in = UI.collapse_seconds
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
	_hint.visible = not small and _hint.text != ""
	reset_size()


func _rect_has_mouse() -> bool:
	return get_global_rect().has_point(get_global_mouse_position())


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"item": _item, "title": _task,
			"fitted": _fitted, "signed": _signed,
			"shops": _shops, "chose": _chose, "threw": _threw, "began": _began,
			"better": _better}


func from_save(saved: Dictionary) -> void:
	_item = saved.item
	_write(saved.title, [])
	_caption.text = S.mission_item % _item if _item > 0 else S.mission_urgent
	_done.text = ""
	_fitted = saved.fitted
	_signed = saved.signed
	_shops = saved.shops
	_chose = saved.chose
	_threw = saved.threw
	_began = saved.began
	_better = saved.get("better", false)
