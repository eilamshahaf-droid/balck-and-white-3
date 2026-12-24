class_name FurniturePage
extends Control
## The room designer's drawer: four tabs, Furniture, Decor, Walls and Floors, and what is in
## the open one. A click takes a piece in the hand, a drag carries it to the room; the hand
## on a swatch shows it in the room, a click keeps it. On a phone the open tab, tapped,
## closes the drawer.

## The piece in the hand changed; empty for none.
signal taken(model: StringName)
## The hand is on a swatch, or has left them all (null).
signal swatch_pointed(finish: RoomFinish, is_paper: bool)
signal swatch_chosen(finish: RoomFinish, is_paper: bool)
signal opened(drawer: Drawer)

enum Drawer { FURNITURE, DECOR, WALLS, FLOORS, NONE }

const U: UiSettings = preload("res://data/ui.tres")
const PICTURE := "Picture"

var catalog: FurnitureCatalog
var settings: RoomDesignerSettings
var finishes: RoomFinishes
var layout: DesignerLayout
## The room the swatches are for: they show its colour, and what it has now.
var kind: RoomKind
var design: RoomDesign
var drawer := Drawer.FURNITURE

var _armed: StringName = &""
var _set := "all"
var _words := ""
var _pictures := FurniturePictures.new()
var _body: Control
var _cells: GridContainer
var _ask: Control   # the search and the sets, over the furniture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_pictures.catalog = catalog
	_pictures.settings = settings
	_pictures.taken.connect(_on_picture_taken)
	add_child(_pictures)
	resized.connect(_place_body)


## Everything in the drawer again, the way `look` has it.
func build(look: DesignerLayout) -> void:
	layout = look
	for child in get_children():
		if child != _pictures:
			remove_child(child)
			child.queue_free()
	_build_tabs()
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	_body = box
	add_child(box)
	_ask = VBoxContainer.new()
	_ask.add_theme_constant_override(&"separation", 10)
	if not layout.touch:
		_ask.add_child(_build_search())
	_ask.add_child(_build_sets())
	box.add_child(_ask)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_cells = GridContainer.new()
	# Room for a swatch's frame and tick, which reach past it.
	var edge := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top"]:
		edge.add_theme_constant_override(side, layout.list_edge)
	edge.add_child(_cells)
	scroll.add_child(edge)
	_place_body()
	_fill()


## `model` is what the hand holds now.
func show_armed(model: StringName) -> void:
	_armed = model
	if _is_swatches():
		return
	for cell: Button in _cells.get_children():
		cell.set_pressed_no_signal(StringName(cell.name) == model)


## `look` is what stands in a room of `of` now.
func show_room(of: RoomKind, look: RoomDesign) -> void:
	var is_other := of != kind
	kind = of
	design = look
	if is_other:
		_set = settings.set_of(of.id)
		build(layout)
	elif _is_swatches():
		_fill()


func _is_swatches() -> bool:
	return drawer == Drawer.WALLS or drawer == Drawer.FLOORS


## Clear of the tabs, inside the drawer's edges.
func _place_body() -> void:
	if _body == null:
		return
	var r := Rect2(Vector2.ZERO, size)
	if layout.tabs_beside:
		r = r.grow_side(SIDE_LEFT, -layout.tab.x)
	else:
		r = r.grow_side(SIDE_TOP, -layout.tab.y)
	r = r.grow(-layout.padding)
	_body.position = r.position
	_body.size = r.size


func _build_tabs() -> void:
	for i in settings.drawer_names.size():
		var tab := Button.new()
		tab.name = "Tab%d" % i
		tab.text = settings.drawer_names[i]
		tab.icon = settings.icon(settings.drawer_icons[i])
		tab.theme_type_variation = layout.tab_look
		tab.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tab.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		tab.expand_icon = true
		tab.clip_text = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.toggle_mode = true
		tab.button_pressed = i == drawer
		tab.position = (Vector2.DOWN if layout.tabs_beside else Vector2.RIGHT) * i * layout.tab
		tab.size = layout.tab
		tab.pressed.connect(_open.bind(i as Drawer))
		add_child(tab)


func _open(which: Drawer) -> void:
	drawer = Drawer.NONE if layout.touch and which == drawer else which
	build(layout)
	opened.emit(drawer)


func _build_search() -> Control:
	var search := LineEdit.new()
	search.placeholder_text = settings.page_search
	search.text = _words
	search.theme_type_variation = &"PageSearch"
	search.text_changed.connect(func(text: String) -> void:
		_words = text
		_fill())
	return search


func _build_sets() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 3 if layout.touch else 7)
	var group := ButtonGroup.new()
	for which: String in settings.sets:
		var tab := Button.new()
		tab.text = which.capitalize()
		tab.theme_type_variation = layout.group_look
		tab.focus_mode = Control.FOCUS_NONE
		tab.toggle_mode = true
		tab.button_group = group
		if layout.touch:
			tab.custom_minimum_size.y = layout.set_height
			tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.button_pressed = which == _set
		tab.pressed.connect(func() -> void:
			_set = which
			_fill())
		row.add_child(tab)
	return row


func _fill() -> void:
	for cell in _cells.get_children():
		_cells.remove_child(cell)   # at once: the new ones take the same names
		cell.queue_free()
	_body.visible = drawer != Drawer.NONE
	_ask.visible = not _is_swatches()
	_cells.columns = layout.swatch_columns if _is_swatches() else layout.cell_columns
	var gap := layout.swatch_gap if _is_swatches() else Vector2.ONE * layout.cell_gap
	_cells.add_theme_constant_override(&"h_separation", roundi(gap.x))
	_cells.add_theme_constant_override(&"v_separation", roundi(gap.y))
	match drawer:
		Drawer.NONE:
			pass
		Drawer.WALLS, Drawer.FLOORS:
			var is_paper := drawer == Drawer.WALLS
			for finish in finishes.papers if is_paper else finishes.floors:
				if finish.on_offer:
					_cells.add_child(_swatch_of(finish, is_paper))
		_:
			for model in catalog.models_in(_set, _words):
				if catalog.is_decor(model) == (drawer == Drawer.DECOR):
					_cells.add_child(_cell_of(model))


func _swatch_of(finish: RoomFinish, is_paper: bool) -> FinishSwatch:
	var swatch := FinishSwatch.new(finish, RoomShell.color_of(finish, kind, settings), layout, settings)
	var now := finishes.paper(design.paper) if is_paper else finishes.ground(design.ground)
	swatch.is_kept = finish == now
	swatch.pressed.connect(func() -> void: swatch_chosen.emit(finish, is_paper))
	if not layout.touch:
		swatch.mouse_entered.connect(func() -> void: swatch_pointed.emit(finish, is_paper))
		swatch.mouse_exited.connect(func() -> void: swatch_pointed.emit(null, is_paper))
	return swatch


func _cell_of(model: StringName) -> Button:
	var cell := Button.new()
	cell.name = model
	cell.custom_minimum_size = layout.cell
	cell.theme_type_variation = &"PageCell"
	cell.focus_mode = Control.FOCUS_NONE
	cell.mouse_filter = Control.MOUSE_FILTER_PASS   # a finger's drag is the list's
	cell.toggle_mode = true
	cell.clip_contents = true
	cell.set_pressed_no_signal(model == _armed)
	cell.pressed.connect(func() -> void: taken.emit(&"" if _armed == model else model))
	if not layout.touch:
		cell.set_drag_forwarding(_drag.bind(model, cell), Callable(), Callable())
	var picture := _picture(model)
	picture.name = PICTURE
	picture.size = Vector2(layout.cell.x - 8.0, layout.picture)
	picture.position = Vector2(4.0, 6.0)
	cell.add_child(picture)
	var label := Label.new()
	label.text = catalog.name_of(model)
	label.theme_type_variation = layout.name_look
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.max_lines_visible = 2
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(3.0, layout.picture + 8.0)
	label.size = Vector2(layout.cell.x - 6.0, layout.cell.y - layout.picture - 12.0)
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
	var cell := _cells.get_node_or_null(NodePath(model)) if _cells else null
	if cell:
		(cell.get_node(PICTURE) as TextureRect).texture = _pictures.picture(model)


func _drag(_at: Vector2, model: StringName, cell: Button) -> Variant:
	var shown := _picture(model)
	shown.size = Vector2.ONE * layout.picture
	cell.set_drag_preview(shown)
	return {"model": model}


func _draw() -> void:
	Ink.paper(self, Rect2(Vector2.ZERO, size), settings.page_color)
