class_name FurniturePage
extends Control
## The room designer's furniture as a page of a mail-order catalogue: groups, a search and
## three pieces to a row. A click takes a piece in the hand, a drag carries it to the room.
## Its last two drawers are the wallpapers and the floors: the hand on a swatch shows it in
## the room, a click keeps it.

## The piece in the hand changed; empty for none.
signal taken(model: StringName)
## The hand is on a swatch, or has left them all (null).
signal swatch_pointed(finish: RoomFinish, is_paper: bool)
signal swatch_chosen(finish: RoomFinish, is_paper: bool)

const U: UiSettings = preload("res://data/ui.tres")
const COLUMNS := 3
const PICTURE := "Picture"
const PAPERS := "papers"
const FLOORS := "floors"

var catalog: FurnitureCatalog
var settings: RoomDesignerSettings
var finishes: RoomFinishes
## The room the swatches are for: they show its colour, and what it has now.
var kind: RoomKind
var design: RoomDesign

var _armed: StringName = &""
var _group := "all"
var _tabs := ButtonGroup.new()
var _search := LineEdit.new()
var _cells := GridContainer.new()
var _pictures := FurniturePictures.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_pictures.catalog = catalog
	_pictures.settings = settings
	_pictures.taken.connect(_on_picture_taken)
	add_child(_pictures)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, settings.page_padding)
	box.add_theme_constant_override(&"separation", 10)
	add_child(box)
	for line: Array in [[settings.page_title, &"SignTitle"], [settings.page_header, &"FormHeader"]]:
		var label := Label.new()
		label.text = line[0]
		label.theme_type_variation = line[1]
		box.add_child(label)
	box.add_child(_build_tabs())
	_search.placeholder_text = settings.page_search
	_search.theme_type_variation = &"PageSearch"
	_search.text_changed.connect(func(_text: String) -> void: _fill())
	box.add_child(_search)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_cells.columns = COLUMNS
	_cells.add_theme_constant_override(&"h_separation", 10)
	_cells.add_theme_constant_override(&"v_separation", 10)
	scroll.add_child(_cells)
	_fill()


## `model` is what the hand holds now.
func show_armed(model: StringName) -> void:
	_armed = model
	if _group == PAPERS or _group == FLOORS:
		return
	for cell: Button in _cells.get_children():
		cell.set_pressed_no_signal(StringName(cell.name) == model)


## `look` is what stands in a room of `of` now.
func show_room(of: RoomKind, look: RoomDesign) -> void:
	kind = of
	design = look
	if _group == PAPERS or _group == FLOORS:
		_fill()


func _build_tabs() -> Control:
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override(&"h_separation", 6)
	tabs.add_theme_constant_override(&"v_separation", 6)
	for group in catalog.group_names() + [PAPERS, FLOORS] as Array[String]:
		var tab := Button.new()
		tab.text = {PAPERS: settings.page_papers, FLOORS: settings.page_floors}.get(group, group.capitalize())
		tab.theme_type_variation = &"PageTab"
		tab.focus_mode = Control.FOCUS_NONE
		tab.toggle_mode = true
		tab.button_group = _tabs
		tab.button_pressed = group == _group
		tab.pressed.connect(func() -> void:
			_group = group
			_fill())
		tabs.add_child(tab)
	return tabs


func _fill() -> void:
	for cell in _cells.get_children():
		_cells.remove_child(cell)   # at once: the new ones take the same names
		cell.queue_free()
	_search.visible = _group != PAPERS and _group != FLOORS
	if not _search.visible:
		for finish in finishes.papers if _group == PAPERS else finishes.floors:
			_cells.add_child(_swatch_of(finish, _group == PAPERS))
		return
	for model in catalog.models_in(_group, _search.text):
		_cells.add_child(_cell_of(model))


func _cell_of(model: StringName) -> Button:
	var cell := _cell(model, catalog.name_of(model))
	cell.set_pressed_no_signal(model == _armed)
	cell.pressed.connect(func() -> void: taken.emit(&"" if _armed == model else model))
	cell.set_drag_forwarding(_drag.bind(model, cell), Callable(), Callable())
	_put_picture(cell, _picture(model))
	return cell


func _swatch_of(finish: RoomFinish, is_paper: bool) -> Button:
	var cell := _cell(finish.id, finish.title)
	var now := finishes.paper(design.paper) if is_paper else finishes.ground(design.ground)
	cell.set_pressed_no_signal(finish == now)
	cell.pressed.connect(func() -> void: swatch_chosen.emit(finish, is_paper))
	cell.mouse_entered.connect(func() -> void: swatch_pointed.emit(finish, is_paper))
	cell.mouse_exited.connect(func() -> void: swatch_pointed.emit(null, is_paper))
	var picture := TextureRect.new()
	picture.texture = finish.texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.modulate = RoomShell.color_of(finish, kind, settings)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put_picture(cell, picture)
	return cell


func _put_picture(cell: Button, picture: TextureRect) -> void:
	picture.name = PICTURE
	picture.size = Vector2(settings.page_cell.x - 12.0, settings.page_picture)
	picture.position = Vector2(6.0, 6.0)
	cell.add_child(picture)


## An empty cell of the page with `title` under where its picture goes.
func _cell(id: StringName, title: String) -> Button:
	var cell := Button.new()
	cell.name = id
	cell.custom_minimum_size = settings.page_cell
	cell.theme_type_variation = &"PageCell"
	cell.focus_mode = Control.FOCUS_NONE
	cell.toggle_mode = true
	cell.tooltip_text = title
	var label := Label.new()
	label.text = title
	label.theme_type_variation = &"PageName"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.max_lines_visible = 3
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(4.0, settings.page_picture + 10.0)
	label.size = Vector2(settings.page_cell.x - 8.0, settings.page_cell.y - settings.page_picture - 12.0)
	cell.add_child(label)
	return cell


func _picture(model: StringName) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = _pictures.picture(model)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


## The drawing in the cell of `model` makes way for its photograph.
func _on_picture_taken(model: StringName) -> void:
	var cell := _cells.get_node_or_null(NodePath(model))
	if cell:
		(cell.get_node(PICTURE) as TextureRect).texture = _pictures.picture(model)


func _drag(_at: Vector2, model: StringName, cell: Button) -> Variant:
	var shown := _picture(model)
	shown.size = Vector2.ONE * settings.page_picture
	cell.set_drag_preview(shown)
	return {"model": model}


## The page, on the one behind it.
func _draw() -> void:
	draw_set_transform(Vector2(-4.0, 6.0), deg_to_rad(-1.0))
	Ink.paper(self, Rect2(Vector2.ZERO, size), U.string_color.darkened(0.08))
	draw_set_transform(Vector2.ZERO)
	Ink.paper(self, Rect2(Vector2.ZERO, size), settings.page_color)
	var y := settings.page_padding + 46.0
	draw_line(Vector2(settings.page_padding, y), Vector2(size.x - settings.page_padding, y), U.ink, 3.0)
