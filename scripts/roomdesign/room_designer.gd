class_name RoomDesigner
extends CanvasLayer
## The room designer (scenes/room_designer.tscn), for the Artist and Eilam: furnish each
## room kind, in 3D on a floor grid, and save one small file per room (format 1, see
## RoomDesign). The drawer on the left has the furniture, the wallpapers and the floors
## (FurniturePage), the room stands on the cutting mat, and the picked piece has a kraft
## tag (PieceTag) with a card of sliders (PieceCard). Every change is kept at once (in the
## browser too); "Room file" hands a file out or takes one in. Where everything goes is a
## DesignerLayout: one for a PC, two for a phone.
## Opened from the title screen; "Done" returns.

const Sfx := preload("res://scripts/sfx.gd")

const SETTINGS_PATH := "res://data/room_designer.tres"
const ROOMS_PATH := "res://data/rooms.tres"
const FINISHES_PATH := "res://data/room_finishes.tres"
const TITLE_SCENE := "res://scenes/title.tscn"
const THEME: Theme = preload("res://data/ui_theme.tres")
const DUPLICATE_STEP := 0.4
const CARD_GAP := 16.0
const HINT_GAP := 12.0

## What the player has done once, so that its hint is gone.
static var _learned := {}

var settings: RoomDesignerSettings
var catalog: FurnitureCatalog
var store: DesignStore
var kinds: Array[RoomKind] = []
var kind: RoomKind
var design: RoomDesign
var selected: RoomDesign.Item
var armed: StringName = &""

var _finishes: RoomFinishes = load(FINISHES_PATH)
var _undo: Array[RoomDesign] = []
var _preview := DesignerPreview.new()
var _mat := CuttingMat.new()
var _page := FurniturePage.new()
var _layout: DesignerLayout
var _tag := PieceTag.new()
var _card := PieceCard.new()
var _bar := DesignerBar.new()
var _kind_menu := OptionButton.new()
var _hint := Label.new()
var _hint_turn := Label.new()
var _file_dialog: FileDialog
var _own_screen: Vector2i   # what the window was drawn for before


func _ready() -> void:
	layer = 2   # above the art style's screen layer
	settings = load(SETTINGS_PATH)
	var room_settings: RoomSettings = load(ROOMS_PATH)
	kinds = room_settings.kinds
	catalog = FurnitureCatalog.new(settings)
	store = DesignStore.new(settings)
	store.file_loaded.connect(_on_file_loaded)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_own_screen = get_window().content_scale_size
	_build()
	_choose_kind(0)


func _exit_tree() -> void:
	get_window().content_scale_size = _own_screen


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var key := event as InputEventKey
	match key.keycode:
		KEY_ESCAPE:
			_arm(&"")
		KEY_DELETE, KEY_BACKSPACE:
			_delete()
		KEY_R:
			_turn()
		KEY_Z:
			if key.ctrl_pressed or key.meta_pressed:
				_undo_last()
		_:
			return
	get_viewport().set_input_as_handled()


func _choose_kind(i: int) -> void:
	kind = kinds[i]
	_kind_menu.select(i)
	_kind_menu.reset_size()
	_load_design()


func _load_design() -> void:
	design = store.design_of(kind)
	FurnitureSpots.bring_in(design, kind, catalog)
	selected = null
	_undo.clear()
	_sync(true)


## Tell the view what to show; rebuild it when the furniture changed.
func _sync(rebuild: bool) -> void:
	_preview.kind = kind
	_preview.design = design
	_preview.selected = selected
	_preview.armed = armed
	if rebuild:
		_page.show_room(kind, design)
		_preview.rebuild()
	else:
		_preview.refresh_selection()
	_bar.can_undo(not _undo.is_empty())
	_show_tag()
	_show_hint()


func _snapshot() -> void:
	_undo.append(design.copy())
	if _undo.size() > settings.undo_steps:
		_undo.pop_front()


func _on_edited() -> void:
	store.keep(design, kind)
	_sync(true)


func _on_moved() -> void:
	_learned[settings.hint_move] = true
	_on_edited()


func _pick(item: RoomDesign.Item) -> void:
	if item != selected:
		_card.hide()
	selected = item
	_sync(false)


func _on_placed(item: RoomDesign.Item) -> void:
	_learned[settings.hint_take] = true
	_arm(&"")
	_pick(item)


func _arm(model: StringName) -> void:
	armed = model
	if armed != &"":
		selected = null
	_page.show_armed(armed)
	_sync(false)


func _undo_last() -> void:
	if _undo.is_empty():
		return
	design = _undo.pop_back()
	selected = null
	_on_edited()


func _delete() -> void:
	if selected == null:
		return
	_snapshot()
	design.items.erase(selected)
	selected = null
	_on_edited()


func _turn() -> void:
	if selected == null or _type() == FurnitureCatalog.Place.Type.WALL:
		return
	_snapshot()
	selected.rot = (selected.rot + 1) % 4
	if not _settle(selected):
		selected.rot = (selected.rot + 3) % 4
		_undo.pop_back()
		return
	_on_edited()


func _duplicate() -> void:
	if selected == null:
		return
	_snapshot()
	var o := selected.copy()
	var columns := 0
	for c in kind.cells:
		columns = maxi(columns, c.x + 1)
	o.x = minf(o.x + DUPLICATE_STEP, columns * settings.bay_width - 0.1)
	if _type() == FurnitureCatalog.Place.Type.WALL:
		FurnitureSpots.hang(o, o.x, catalog, kind)
	elif _type() == FurnitureCatalog.Place.Type.FLOOR \
			and not FurnitureSpots.settle(o, catalog, kind, design.items):
		Sfx.ui(get_tree(), &"error")
		_undo.pop_back()
		return
	design.items.append(o)
	selected = o
	_on_edited()


## How the picked item is placed.
func _type() -> FurnitureCatalog.Place.Type:
	return FurnitureSpots.type_of(selected, catalog)


## A floor piece back on free squares after it turned or grew; false (with an error
## sound) when there are none. Other pieces always settle.
func _settle(o: RoomDesign.Item) -> bool:
	if FurnitureSpots.type_of(o, catalog) == FurnitureCatalog.Place.Type.FLOOR \
			and not FurnitureSpots.settle(o, catalog, kind, design.items):
		Sfx.ui(get_tree(), &"error")
		return false
	if FurnitureSpots.type_of(o, catalog) == FurnitureCatalog.Place.Type.WALL:
		FurnitureSpots.hang(o, o.x, catalog, kind)
	return true


func _rest() -> void:
	if selected == null:
		return
	_snapshot()
	selected.manual = false
	selected.y = catalog.rest_height(selected, design.items)
	_on_edited()


func _set_depth(z: float) -> void:
	selected.z = z
	if not selected.manual:
		selected.y = catalog.rest_height(selected, design.items)


func _clear() -> void:
	if design.items.is_empty():
		return
	_snapshot()
	design.items.clear()
	selected = null
	_on_edited()


## The swatch under the hand is on the room's walls while the hand is there.
func _on_swatch_pointed(finish: RoomFinish, is_paper: bool) -> void:
	_preview.dress(_in(finish, is_paper) if finish else design)


func _on_swatch_chosen(finish: RoomFinish, is_paper: bool) -> void:
	_learned[settings.hint_try] = true
	_snapshot()
	design = _in(finish, is_paper)
	selected = null
	_on_edited()


## The room as it is, but in `finish`.
func _in(finish: RoomFinish, is_paper: bool) -> RoomDesign:
	var look := design.copy()
	if is_paper:
		look.paper = finish.id
	else:
		look.ground = finish.id
	return look


func _on_file_asked(what: DesignerBar.File) -> void:
	match what:
		DesignerBar.File.DOWNLOAD:
			_download()
		DesignerBar.File.DOWNLOAD_ALL:
			_download_all()
		DesignerBar.File.LOAD:
			_open_file()
		DesignerBar.File.CLEAR:
			_clear()


func _download() -> void:
	var path := store.hand_out(DesignStore.file_name(kind.id), design.to_dict(kind, settings))
	_bar.say("Saved to %s" % path if path != "" else "Downloaded")


func _download_all() -> void:
	var path := store.hand_out("rooms_all.json", {"format": settings.format, "rooms": store.all_rooms()})
	_bar.say("Saved to %s" % path if path != "" else "Downloaded")


func _open_file() -> void:
	if OS.has_feature("web"):
		store.pick_in_browser()
		return
	if _file_dialog == null:
		_file_dialog = FileDialog.new()
		_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_file_dialog.filters = PackedStringArray(["*.json ; Room files"])
		_file_dialog.file_selected.connect(store.read_file)
		add_child(_file_dialog)
	_file_dialog.popup_centered_ratio(0.6)


func _on_file_loaded(designs: Array[RoomDesign]) -> void:
	if designs.is_empty():
		_bar.say("Could not read that file")
		return
	_bar.say("Loaded %d room(s)" % designs.size())
	var first := designs[0]
	for i in kinds.size():
		if kinds[i].id == first.room:
			_choose_kind(i)
			return
	_load_design()


# --- What the card about the picked piece asks for ---

func _on_depth_set(z: float) -> void:
	_set_depth(z)
	_preview.refresh_selection()


func _on_slot_chosen(slot: int) -> void:
	_snapshot()
	_set_depth(settings.preset(slot))
	_on_edited()


func _on_height_set(y: float) -> void:
	selected.y = y
	selected.manual = true
	_preview.refresh_selection()


func _on_size_set(size: float) -> void:
	var old := selected.scale
	selected.scale = size
	if not _settle(selected):
		selected.scale = old
	_preview.refresh_selection()


# --- The tag and the hints ---

func _show_tag() -> void:
	_tag.visible = selected != null and not _preview.is_moving()
	if selected == null:
		_card.hide()
		return
	_tag.can_turn(_type() != FurnitureCatalog.Place.Type.WALL)
	if _card.visible:
		_card.show_piece(selected)
		if _layout.touch:
			_tag.hide()   # a small screen has room for one of them
	_hang_tag()


func _hang_tag() -> void:
	if selected == null:
		return
	var piece := _preview.marked()
	var room := Rect2(_preview.place.position.x, _layout.bar_margin.y + _layout.bar_height + 4.0,
			_preview.place.size.x, _preview.place.end.y - _layout.bar_margin.y - _layout.bar_height - 4.0)
	_tag.hang(piece, room)
	if not _card.visible:
		return
	# Beside the piece or under it, covering neither it nor the tag.
	var taken := piece if _layout.touch else _tag.paper().merge(piece)
	var at := Vector2(taken.end.x + CARD_GAP, taken.position.y)
	if at.x + _card.size.x > room.end.x:
		at.x = taken.position.x - CARD_GAP - _card.size.x
	if at.x < room.position.x:
		at = Vector2(taken.get_center().x - _card.size.x / 2.0, taken.end.y + CARD_GAP)
	_card.position = at.clamp(room.position, (room.end - _card.size).max(room.position))


func _on_sized() -> void:
	_card.visible = not _card.visible
	_show_tag()


## What can be done now, until it was done once.
func _show_hint() -> void:
	var words := settings.hint_try
	if _page.drawer == FurniturePage.Drawer.FURNITURE or _page.drawer == FurniturePage.Drawer.DECOR:
		words = settings.hint_move if selected else settings.hint_take
	_hint.text = "" if _learned.has(words) else words
	_hint_turn.text = "" if _learned.has(settings.hint_turn) else settings.hint_turn
	for hint: Label in [_hint, _hint_turn]:
		hint.reset_size()
	var foot := _preview.place.end.y + HINT_GAP
	_hint.position = Vector2(_preview.place.position.x, foot)
	_hint_turn.position = Vector2(_preview.place.end.x - _hint_turn.size.x, foot)


func _on_turned() -> void:
	_learned[settings.hint_turn] = true
	_show_hint()


## With Walls or Decor open the room is seen from the front, else its floor has to show.
func _on_drawer_opened(drawer: FurniturePage.Drawer) -> void:
	_arm(&"")
	_pick(null)
	if drawer != FurniturePage.Drawer.NONE:
		var flat := drawer == FurniturePage.Drawer.WALLS or drawer == FurniturePage.Drawer.DECOR
		_preview.tip(settings.view_pitch_wall if flat else settings.view_pitch_floor)
	_preview.shows_grid = drawer == FurniturePage.Drawer.FURNITURE or drawer == FurniturePage.Drawer.DECOR
	_lay_out()


# --- Building the screen ---

func _build() -> void:
	_mat.theme = THEME
	_mat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_mat)
	_preview.settings = settings
	_preview.catalog = catalog
	_preview.finishes = _finishes
	_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview.edit_started.connect(_snapshot)
	_preview.edited.connect(_on_moved)
	_preview.picked.connect(_pick)
	_preview.placed.connect(_on_placed)
	_preview.put_down.connect(_arm.bind(&""))
	_preview.turned.connect(_on_turned)
	_preview.marks_moved.connect(_hang_tag)
	_mat.add_child(_preview)
	for hint: Label in [_hint, _hint_turn]:
		hint.theme_type_variation = &"MatHint"
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat.add_child(hint)
	_hint_turn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tag.settings = settings
	_tag.turned.connect(_turn)
	_tag.duplicated.connect(_duplicate)
	_tag.removed.connect(_delete)
	_tag.sized.connect(_on_sized)
	_mat.add_child(_tag)
	_build_card()
	_page.settings = settings
	_page.catalog = catalog
	_page.finishes = _finishes
	_page.taken.connect(_arm)
	_page.swatch_pointed.connect(_on_swatch_pointed)
	_page.swatch_chosen.connect(_on_swatch_chosen)
	_page.opened.connect(_on_drawer_opened)
	_mat.add_child(_page)
	for k in kinds:
		_kind_menu.add_item(k.title)
	_kind_menu.fit_to_longest_item = false
	_kind_menu.focus_mode = Control.FOCUS_NONE
	_kind_menu.item_selected.connect(_choose_kind)
	_mat.add_child(_kind_menu)
	_bar.settings = settings
	_bar.undone.connect(_undo_last)
	_bar.file_asked.connect(_on_file_asked)
	_bar.done.connect(func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
	_mat.add_child(_bar)
	_mat.resized.connect(_lay_out)
	get_window().size_changed.connect(_fit_screen)
	_fit_screen()


func _build_card() -> void:
	_card.settings = settings
	_card.catalog = catalog
	_card.hide()
	_card.grabbed.connect(_snapshot)
	_card.let_go.connect(_on_edited)
	_card.depth_set.connect(_on_depth_set)
	_card.slot_chosen.connect(_on_slot_chosen)
	_card.height_set.connect(_on_height_set)
	_card.size_set.connect(_on_size_set)
	_card.rested.connect(_rest)
	_mat.add_child(_card)


## The layout for this window: a small one is a phone, and is drawn in its own points.
func _fit_screen() -> void:
	var points := Vector2(get_window().size) / maxf(DisplayServer.screen_get_scale(), 1.0)
	var look := settings.on_desk
	if minf(points.x, points.y) < settings.phone_under:
		look = settings.on_phone_lying if points.x > points.y else settings.on_phone_standing
	if look == _layout:
		return
	_layout = look
	get_window().content_scale_size = look.screen
	_preview.touch = look.touch
	_kind_menu.theme_type_variation = look.title_look
	var list := _kind_menu.get_popup()
	list.add_theme_constant_override(&"v_separation", look.menu_line
			- roundi(list.get_theme_font(&"font").get_height(list.get_theme_font_size(&"font_size"))))
	_tag.build(look)
	_bar.build(look)
	_page.build(look)
	for hint: Label in [_hint, _hint_turn]:
		hint.visible = not look.touch
	if kind:
		_sync(false)
	_lay_out()


func _lay_out() -> void:
	var l := _layout
	var screen := _mat.size
	var is_open := _page.drawer != FurniturePage.Drawer.NONE
	var room := Rect2(Vector2.ZERO, screen)
	if l.at_foot:
		var high := l.drawer_size if is_open else l.tab.y
		_page.position = Vector2(0.0, screen.y - high)
		_page.size = Vector2(screen.x, high)
		room.size.y -= high
	else:
		_page.position = Vector2.ONE * l.drawer_margin
		_page.size = Vector2(l.drawer_size if is_open else l.tab.x, screen.y - 2.0 * l.drawer_margin)
		room = room.grow_side(SIDE_LEFT, -_page.get_rect().end.x)
	_kind_menu.position = room.position + l.title_at
	_bar.reset_size()
	_bar.position = Vector2(screen.x - l.bar_margin.x - _bar.size.x, l.bar_margin.y)
	_preview.place = room.grow_individual(-l.room_left, -l.room_top, -l.room_right, -l.room_bottom)
	_show_hint()
	_hang_tag()
