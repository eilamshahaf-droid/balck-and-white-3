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
var _title := Label.new()
var _hint := Label.new()
var _bar := ProgressBar.new()
var _folded := false
var _aside := false       # another paper needs the room under it
var _fold_in := 0.0
# Steps done, latched so a step never shows twice.
var _fitted := false      # the headquarters has its first three rooms
var _signed := false      # a neighbour signed over
var _shops := false       # a building with its mail room, homes and shops
var _chose := false       # a block to win over, one way or the other
var _threw := false       # an inspector thrown
var _began := false       # a home or a Secret Office since a block was chosen


func _ready() -> void:
	campaigns.taken.connect(func(_b: Node3D) -> void: _signed = true)
	inspectors.thrown.connect(func(_i: Inspector) -> void: _threw = true)
	rooms.placed.connect(func(_i: int, piece: BuildingLayout.Piece) -> void:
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
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.theme_type_variation = &"SlipTitle"
	box.add_child(_title)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.theme_type_variation = &"SlipText"
	box.add_child(_hint)
	_bar.theme_type_variation = &"InkBar"
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 6.0
	box.add_child(_bar)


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
	_fitted = _fitted or _share_of(office, [&"mail", &"small_apartment", &"office"]) >= 1.0
	_chose = _chose or pull.target >= 0 or not breaches.targets().is_empty()
	var best := _best_fitted()
	_shops = _shops or best >= 1.0
	var won := districts.settled_count()
	var all := districts.keys.size()
	if won == all:
		_show(7, S.mission_done, S.mission_done_hint, 1.0)
	elif not _threw and not inspectors.out.is_empty():
		_show(0, S.mission_inspector, S.mission_inspector_hint, 0.0)
	elif not _fitted:
		_show(1, S.mission_build, S.mission_build_hint, _share_of(office, [&"mail", &"small_apartment", &"office"]))
	elif not _signed:
		var next := campaigns.next_in(districts.block_of(office))
		_show(2, S.mission_sign, S.mission_sign_hint, campaigns.progress_of(next))
	elif not _shops:
		_show(3, S.mission_shops, S.mission_shops_hint, best)
	elif not _chose:
		_show(4, S.mission_choose, S.mission_choose_hint, 0.0)
	elif won == 0:
		_show(WIN, S.mission_win, S.mission_win_hint, _winning())
	else:
		_show(6, S.mission_blocks % [won, all], S.mission_blocks_hint, _winning())


## How much of `wanted` (room ids; one twice means two of them) stands in building `index`.
func _share_of(index: int, wanted: Array[StringName]) -> float:
	var left := wanted.duplicate()
	for piece in rooms.layout_of(index).pieces:
		left.erase(&"small_apartment" if piece.kind.sort == RoomKind.Sort.HOME else piece.kind.id)
	return 1.0 - float(left.size()) / wanted.size()


## How far the best of your other buildings is with its mail room, home and two shops.
func _best_fitted() -> float:
	var best := 0.0
	for building in districts.converted_buildings():
		var index := districts.index_of(building)
		var have := {}
		for piece in rooms.layout_of(index).pieces:
			have[piece.kind.sort] = have.get(piece.kind.sort, 0) + 1
		if not districts.is_office(index):
			best = maxf(best, (minf(have.get(RoomKind.Sort.UTILITY, 0), 1.0) + minf(have.get(RoomKind.Sort.HOME, 0), 1.0)
					+ minf(have.get(RoomKind.Sort.SHOP, 0), 2.0)) / 4.0)
	return best


## How far the block being won is: buildings that came over, or how open its office is.
func _winning() -> float:
	if pull.target >= 0:
		return float(districts.joined_in(pull.target)) / districts.block_members(pull.target).size()
	var best := 0.0
	for building in breaches.targets():
		best = maxf(best, breaches.bar_of(building))
	return best


## Item `item` of the minutes (0: something that came up in between).
func _show(item: int, title: String, hint: String, value: float) -> void:
	if _title.text != title:
		if _title.text != "":
			_done.text = _title.text
			_done.strike = 0.0
			create_tween().tween_property(_done, ^"strike", 1.0, UI.strike_seconds)
		_item = item
		_caption.text = S.mission_item % item if item > 0 else S.mission_urgent
		_title.text = title
		_unfold()
	if _hint.text != hint:
		_hint.text = hint
		_lay_out()
	_bar.value = clampf(value, 0.0, 1.0)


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


## What a saved city keeps of this (Saving): the steps done, in the order they stand above.
func to_save() -> Dictionary:
	return {"item": _item, "title": _title.text,
			"done": [_fitted, _signed, _shops, _chose, _threw, _began]}


func from_save(saved: Dictionary) -> void:
	_item = saved.item
	_title.text = saved.title
	_caption.text = S.mission_item % _item if _item > 0 else S.mission_urgent
	_done.text = ""
	var done: Array = saved.done
	_fitted = done[0]
	_signed = done[1]
	_shops = done[2]
	_chose = done[3]
	_threw = done[4]
	_began = done[5]
