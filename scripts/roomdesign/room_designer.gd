class_name RoomDesigner
extends CanvasLayer
## The room designer (scenes/room_designer.tscn), for the Artist and Eilam: furnish each
## room kind, in 3D on a floor grid, and save one small file per room (format 1, see
## RoomDesign). The furniture is a mail-order catalogue on the left (FurniturePage), the
## room stands on the cutting mat, and the picked piece has an index card (PieceCard).
## Every change is kept at once (in the browser too); "Download room" hands out the file.
## Opened from the title screen; "Back to title" returns.

const Sfx := preload("res://scripts/sfx.gd")

const SETTINGS_PATH := "res://data/room_designer.tres"
const ROOMS_PATH := "res://data/rooms.tres"
const FINISHES_PATH := "res://data/room_finishes.tres"
const TITLE_SCENE := "res://scenes/title.tscn"
const THEME: Theme = preload("res://data/ui_theme.tres")
const DUPLICATE_STEP := 0.4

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
var _card := PieceCard.new()
var _side := VBoxContainer.new()
var _head := VBoxContainer.new()
var _kind_menu := OptionButton.new()
var _status := Label.new()
var _foot := Label.new()
var _clear_button: Button
var _file_dialog: FileDialog


func _ready() -> void:
	layer = 2   # above the art style's screen layer
	settings = load(SETTINGS_PATH)
	var room_settings: RoomSettings = load(ROOMS_PATH)
	kinds = room_settings.kinds
	catalog = FurnitureCatalog.new(settings)
	store = DesignStore.new(settings)
	store.file_loaded.connect(_on_file_loaded)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()
	_preview.edit_started.connect(_snapshot)
	_preview.edited.connect(_on_edited)
	_preview.picked.connect(_pick)
	_preview.placed.connect(_pick)
	_choose_kind(0)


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
	_load_design()


func _load_design() -> void:
	design = store.design_of(kind)
	FurnitureSpots.bring_in(design, kind, catalog)
	selected = null
	_undo.clear()
	_ask_to_clear(false)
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
	_card.show_piece(selected)


func _snapshot() -> void:
	_undo.append(design.copy())
	if _undo.size() > settings.undo_steps:
		_undo.pop_front()


func _on_edited() -> void:
	store.keep(design, kind)
	_sync(true)


func _pick(item: RoomDesign.Item) -> void:
	selected = item
	_sync(false)


func _arm(model: StringName) -> void:
	armed = model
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


## The first click on Clear room only asks.
func _on_clear() -> void:
	if _clear_button.text == settings.clear_words and not design.items.is_empty():
		_ask_to_clear(true)
		return
	_ask_to_clear(false)
	_clear()


func _ask_to_clear(on: bool) -> void:
	_clear_button.text = settings.clear_ask if on else settings.clear_words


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


func _download() -> void:
	var path := store.hand_out(DesignStore.file_name(kind.id), design.to_dict(kind, settings))
	_status.text = "Saved to %s" % path if path != "" else "Downloaded"


func _download_all() -> void:
	var path := store.hand_out("rooms_all.json", {"format": settings.format, "rooms": store.all_rooms()})
	_status.text = "Saved to %s" % path if path != "" else "Downloaded"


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
		_status.text = "Could not read that file"
		return
	_status.text = "Loaded %d room(s)" % designs.size()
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


# --- Building the screen ---

func _build() -> void:
	_mat.theme = THEME
	_mat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat.resized.connect(_lay_out)
	add_child(_mat)
	_preview.settings = settings
	_preview.catalog = catalog
	_preview.finishes = _finishes
	_mat.add_child(_preview)
	_page.settings = settings
	_page.catalog = catalog
	_page.finishes = _finishes
	_page.taken.connect(_arm)
	_page.swatch_pointed.connect(_on_swatch_pointed)
	_page.swatch_chosen.connect(_on_swatch_chosen)
	_mat.add_child(_page)
	_build_head()
	_build_side()
	_foot.text = settings.foot_line
	_foot.theme_type_variation = &"MatLine"
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mat.add_child(_foot)
	_lay_out()


func _build_head() -> void:
	var line := Label.new()
	line.text = settings.head_line
	line.theme_type_variation = &"MatHeader"
	_head.add_child(line)
	for k in kinds:
		_kind_menu.add_item(k.title)
	_kind_menu.theme_type_variation = &"MatMenu"
	_kind_menu.fit_to_longest_item = false
	_kind_menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_kind_menu.item_selected.connect(_choose_kind)
	_head.add_child(_kind_menu)
	_mat.add_child(_head)


func _build_side() -> void:
	_side.add_theme_constant_override(&"separation", 10)
	_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.add_child(_side)
	_button("Download room", _download, &"TapeButtonMain")
	_button("Download all", _download_all)
	_button("Load file", _open_file)
	_button("Undo", _undo_last)
	_button("Back to title", func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
	_status.theme_type_variation = &"MatLine"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_side.add_child(_status)
	_card.settings = settings
	_card.catalog = catalog
	_side.add_child(_card)
	_card.grabbed.connect(_snapshot)
	_card.let_go.connect(_on_edited)
	_card.depth_set.connect(_on_depth_set)
	_card.slot_chosen.connect(_on_slot_chosen)
	_card.height_set.connect(_on_height_set)
	_card.size_set.connect(_on_size_set)
	_card.turned.connect(_turn)
	_card.duplicated.connect(_duplicate)
	_card.removed.connect(_delete)
	_card.rested.connect(_rest)
	# Apart from the others, at the foot of the column.
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.add_child(gap)
	_clear_button = _button("", _on_clear)
	_clear_button.mouse_exited.connect(_ask_to_clear.bind(false))


func _button(text: String, action: Callable, look := &"TapeButton") -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = look
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	_side.add_child(button)
	return button


func _lay_out() -> void:
	var screen := _mat.size
	var page := settings.page_place
	_page.position = page.position
	_page.size = Vector2(page.size.x, screen.y - page.position.y - page.size.y)
	var left := page.end.x + settings.side_gap
	var side := screen.x - settings.side_margin - settings.side_width
	_side.position = Vector2(side, settings.side_top)
	_side.size = Vector2(settings.side_width, screen.y - settings.side_top - page.size.y)
	_head.position = Vector2(left, page.position.y - 6.0)
	_preview.position = Vector2(left, settings.room_top)
	_preview.size = Vector2(side - settings.side_gap - left, screen.y - settings.room_top - settings.room_bottom)
	_foot.position = Vector2(left, screen.y - settings.room_bottom + 10.0)
	_foot.size = Vector2(side - settings.side_gap - left, 0.0)
