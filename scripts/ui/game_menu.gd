class_name GameMenu
extends CanvasLayer
## Esc with nothing else open: a sign over the dimmed city, OUT TO LUNCH, and three
## buttons: back to work, the settings (Form 1-B on its clipboard) and quitting to the
## title. The city is filed when the sign goes up (Saving), so quitting asks nothing;
## only when it could not be, the player is told and asked once. The city stands still
## while it is up. What closes on Esc by itself (the rooms, a column of tags, the help
## card) sits after this node in the scene, so it gets the key first.

const S: UiSettings = preload("res://data/ui.tres")
const THEME: Theme = preload("res://data/ui_theme.tres")
const TITLE := "res://scenes/title.tscn"

@export var pause: Pause
@export var screens: StageScreens
@export var saving: Saving
## What hangs in the city, out of sight while the menu is up.
@export var labels: Array[CanvasItem] = []

var _desk := Control.new()
var _front := Control.new()          # the sign and the first buttons
var _asking := Control.new()         # "Withdraw the request?"
var _back: Button
var _stay: Button
var _promise: Label                  # what quitting does to the city
var _settings: Clipboard = null      # while the settings are open


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_desk.theme = THEME
	_desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_desk)
	var dim := ColorRect.new()
	dim.color = S.menu_dim
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_desk.add_child(dim)
	for part: Control in [_front, _asking]:
		# Laid out from the middle of the screen's top edge.
		part.set_anchors_preset(Control.PRESET_CENTER_TOP)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_desk.add_child(part)
	_build_front()
	_build_asking()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel") or screens.is_open():
		return
	get_viewport().set_input_as_handled()
	if not visible:
		open()
	elif _settings or _asking.visible:
		_show_front()
	else:
		close()


func open() -> void:
	visible = true
	pause.hold(true)
	_promise.text = S.menu_promise if saving.save() else S.menu_warning
	_promise.reset_size()
	_promise.position.x = -_promise.size.x / 2.0
	_show_labels(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show_front()


func close() -> void:
	_drop_settings()
	visible = false
	pause.hold(false)
	_show_labels(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


## By their alpha: some of them show and hide themselves.
func _show_labels(on: bool) -> void:
	for item in labels:
		item.modulate.a = 1.0 if on else 0.0


func _show_front() -> void:
	_drop_settings()
	_asking.hide()
	_front.show()
	_back.grab_focus()


## Quit, or, where the city can't be saved, ask first.
func _on_quit() -> void:
	if saving.works:
		_quit()
		return
	_front.hide()
	_asking.show()
	_stay.grab_focus()


func _open_settings() -> void:
	_front.hide()
	_asking.hide()
	_settings = Clipboard.new()
	_desk.add_child(_settings)
	var sheet := SettingsSheet.new(PlayerSettings.new(_settings.s.settings_path), false)
	sheet.closed.connect(_show_front)
	_settings.hold(sheet)
	sheet.focus()


func _drop_settings() -> void:
	if _settings:
		_settings.queue_free()
		_settings = null


func _quit() -> void:
	get_tree().change_scene_to_file(TITLE)


# --- Making things ---

func _build_front() -> void:
	var board := KraftSign.new(S.menu_sign.size)
	board.position = S.menu_sign.position
	board.rotation_degrees = S.menu_sign_tilt
	board.write(S.menu_header, &"SignHeader")
	board.write(S.menu_title, &"SignBig")
	board.write(S.menu_line, &"SignLine")
	_front.add_child(board)
	var clock := Control.new()
	clock.position = S.menu_clock
	clock.draw.connect(_draw_clock.bind(clock))
	board.add_child(clock)
	var hanger := Control.new()
	hanger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hanger.draw.connect(func() -> void:
		for side in 2:
			hanger.draw_line(S.menu_pin, board.hole(side), S.string_color.darkened(0.1), 2.5, true)
		var pin := S.target_texture.get_size() * (S.menu_pin_size / S.target_texture.get_width())
		hanger.draw_texture_rect(S.target_texture, Rect2(S.menu_pin - pin * 0.5, pin), false))
	_front.add_child(hanger)
	var row := _row(_front)
	_back = _button(row, S.menu_back, close, true)
	_button(row, S.menu_settings, _open_settings)
	_button(row, S.menu_quit, _on_quit)
	_promise = _scrap(_front, S.menu_promise)


func _build_asking() -> void:
	var board := KraftSign.new(S.ask_sign.size)
	board.position = S.ask_sign.position
	board.write(S.ask_title, &"SignTitle")
	_asking.add_child(board)
	var row := _row(_asking)
	_stay = _button(row, S.ask_stay, _show_front, true)
	_button(row, S.ask_quit, _quit)
	_scrap(_asking, S.menu_warning)
	_asking.hide()


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 24)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.position.y = S.menu_buttons_at
	parent.add_child(row)
	return row


func _button(parent: Control, text: String, action: Callable, main := false) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"TapeButtonMain" if main else &"TapeButton"
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _scrap(parent: Control, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"NoteScrap"
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.position.y = S.menu_warning_at
	parent.add_child(label)
	return label


## Four o'clock, always.
func _draw_clock(clock: Control) -> void:
	var r := S.menu_clock_size
	clock.draw_circle(Vector2.ZERO, r + 4.0, S.ink)
	clock.draw_circle(Vector2.ZERO, r, S.string_color)
	clock.draw_line(Vector2.ZERO, Vector2(0.0, -r * 0.7), S.ink, 4.0, true)
	clock.draw_line(Vector2.ZERO, Vector2(r * 0.42, r * 0.22), S.ink, 4.0, true)
	clock.draw_circle(Vector2.ZERO, 4.0, S.ink)
