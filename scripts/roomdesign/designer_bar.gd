class_name DesignerBar
extends HBoxContainer
## The room designer's row of buttons, top right: that everything is saved, Undo, Room file
## (a small list) and Done. It does nothing itself; the designer listens to its signals.

signal undone
signal file_asked(what: File)
signal done

enum File { DOWNLOAD, DOWNLOAD_ALL, LOAD, CLEAR }

const SAY_SECONDS := 5.0

var settings: RoomDesignerSettings

var _note: Label
var _tick: TextureRect
var _undo: Button
var _menu := PopupMenu.new()
var _saying: Tween


func _ready() -> void:
	add_child(_menu)
	_menu.hide_on_item_selection = false   # clearing asks first, in the same line
	_menu.id_pressed.connect(_on_item)


func build(layout: DesignerLayout) -> void:
	for child in get_children():
		if child != _menu:
			remove_child(child)
			child.queue_free()
	add_theme_constant_override(&"separation", 10 if layout.touch else 14)
	_note = null
	if not layout.touch:
		_build_note()
	_undo = _button("" if layout.touch else settings.undo_words, layout.button_look, layout, undone.emit)
	_undo.icon = settings.icon(&"undo")
	if not layout.touch:
		var file := _button(settings.file_words, layout.button_look, layout, Callable())
		file.icon = get_theme_icon(&"arrow", &"BarButton")
		file.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		file.pressed.connect(_open_menu.bind(file))
	_button(settings.done_words, layout.done_look, layout, done.emit)


func can_undo(yes: bool) -> void:
	_undo.disabled = not yes


## Say `words` for a while where it says "saved".
func say(words: String) -> void:
	if _note == null:
		return   # a phone hands no files out
	if _saying:
		_saying.kill()
	_note.text = words
	_tick.visible = false
	_saying = create_tween()
	_saying.tween_interval(SAY_SECONDS)
	_saying.tween_callback(_say_saved)


func _say_saved() -> void:
	_note.text = settings.saved_words
	_tick.visible = true


func _build_note() -> void:
	_note = Label.new()
	_note.theme_type_variation = &"MatLine"
	_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tick = TextureRect.new()
	_tick.texture = settings.icon(&"saved")
	_tick.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tick.custom_minimum_size = Vector2(18, 18)
	_tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pair := HBoxContainer.new()
	pair.add_child(_tick)
	pair.add_child(_note)
	add_child(pair)
	_say_saved()


func _button(text: String, look: StringName, layout: DesignerLayout, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = look
	button.custom_minimum_size = Vector2(layout.bar_height + 4.0, layout.bar_height)
	button.focus_mode = Control.FOCUS_NONE
	if action.is_valid():
		button.pressed.connect(action)
	add_child(button)
	return button


func _open_menu(under: Button) -> void:
	_menu.clear()
	for id in settings.file_names.size():
		if id == File.CLEAR:
			_menu.add_separator()
		_menu.add_item(settings.file_names[id], id)
	_menu.reset_size()
	var at := under.get_screen_position() + Vector2(under.size.x - _menu.size.x, under.size.y + 6.0)
	_menu.popup(Rect2i(at, Vector2i.ZERO))


func _on_item(id: int) -> void:
	var line := _menu.get_item_index(id)
	if id == File.CLEAR and _menu.get_item_text(line) != settings.clear_ask:
		_menu.set_item_text(line, settings.clear_ask)
		return
	_menu.hide()
	file_asked.emit(id as File)
