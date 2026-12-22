class_name TitleScreen
extends CanvasLayer
## The title screen: City Hall's Form 1-A on a clipboard, over a picture of the model city
## (the UI designer's brief, approved by Eilam 2026-11-19). Tick one box: New Game, the
## Room Designer, Settings (the next sheet, Form 1-B), Credits (a memo pinned beside it),
## Quit. It applies the player's settings at start. Headless, or with --shot, it goes
## straight into the game, so the checks and the screenshot in CLAUDE.md still run the
## game.

const Sfx := preload("res://scripts/sfx.gd")
const THEME: Theme = preload("res://data/ui_theme.tres")
const GAME := "res://scenes/main.tscn"
const DESIGNER := "res://scenes/room_designer.tscn"

var player: PlayerSettings

# Loaded at run time: what the .tres does not store, a const preload folds to null.
var _s: TitleSettings = load("res://data/title.tres")

var _desk := Control.new()
var _menu := VBoxContainer.new()
var _settings := VBoxContainer.new()
var _credits := Control.new()
var _rows: Array[FormRow] = []
var _first_setting: FormRow


func _ready() -> void:
	layer = 2   # above the art style's screen layer
	player = PlayerSettings.new(_s.settings_path)
	player.apply()
	if DisplayServer.get_name() == "headless" or _has_shot_arg():
		get_tree().change_scene_to_file.call_deferred(GAME)
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.watch_buttons(get_tree())
	_build()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and (_settings.visible or _credits.visible):
		_open_menu()


func _build() -> void:
	_desk.theme = THEME
	_desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_desk)
	var city := TextureRect.new()
	city.texture = _s.backdrop
	city.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	city.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	city.set_anchors_preset(Control.PRESET_FULL_RECT)
	_desk.add_child(city)
	_build_credits()
	var board := _build_board()
	_build_menu()
	_build_settings()
	for sheet: VBoxContainer in [_menu, _settings]:
		sheet.position = _s.sheet.position
		sheet.size = _s.sheet.size
		sheet.add_theme_constant_override(&"separation", 0)
		board.add_child(sheet)
	_open_menu()


## The board with its clip and paper, tilted, in the middle of the screen's height.
func _build_board() -> Control:
	var board := TextureRect.new()
	board.texture = _s.clipboard
	board.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	board.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	board.offset_left = _s.board_position.x
	board.offset_top = _s.board_position.y - _screen_height() / 2.0
	board.offset_right = board.offset_left + _s.board_size.x
	board.offset_bottom = board.offset_top + _s.board_size.y
	board.pivot_offset = _s.board_size / 2.0
	board.rotation_degrees = _s.board_tilt
	_desk.add_child(board)
	var version := _label(board, "%s %s" % [
			str(ProjectSettings.get_setting("application/config/release_stage")).to_upper(),
			ProjectSettings.get_setting("application/config/version")], &"ClipLabel")
	version.position = _s.version_at.position
	version.size = _s.version_at.size
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return board


func _build_menu() -> void:
	_header(_menu, _s.menu_header)
	_space(_menu, 18.0)
	var logo := TextureRect.new()
	logo.texture = _s.logo
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size.y = _s.logo.get_height() / 2.0
	_menu.add_child(logo)
	var line := _label(_menu, _s.tagline, &"Handwriting")
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_space(_menu, 14.0)
	_label(_menu, _s.question, &"FormHeader")
	_row(&"new_game", func() -> void: get_tree().change_scene_to_file(GAME), true)
	_row(&"designer", func() -> void: get_tree().change_scene_to_file(DESIGNER))
	_row(&"settings", _open_settings)
	_row(&"credits", _open_credits)
	if not OS.has_feature("web"):
		_row(&"quit", func() -> void: get_tree().quit())
	_space(_menu, 20.0)
	_menu.add_child(_secretary_note())


func _build_settings() -> void:
	_header(_settings, _s.settings_header)
	_space(_settings, 16.0)
	_label(_settings, _s.settings_title, &"SheetTitle")
	_label(_settings, _s.settings_line, &"HandwritingSmall")
	_space(_settings, 14.0)
	_ruler(&"volume", player.volume, func(v: float) -> void:
		player.volume = v
		_changed())
	_ruler(&"music", player.music, func(v: float) -> void:
		player.music = v
		_changed())
	if not OS.has_feature("web"):
		_toggle(&"fullscreen", player.fullscreen, func(on: bool) -> void:
			player.fullscreen = on
			_changed())
	_toggle(&"art_style", player.art_style, func(on: bool) -> void:
		player.art_style = on
		_changed())
	_toggle(&"opening", not StageScreens.is_seen(), func(on: bool) -> void:
		StageScreens.set_seen(not on))
	var rest := Control.new()
	rest.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings.add_child(rest)
	_back_button(_settings)


func _build_credits() -> void:
	_credits.position = _s.memo_position
	_credits.rotation_degrees = _s.memo_tilt
	_desk.add_child(_credits)
	var memo := PanelContainer.new()
	memo.theme_type_variation = &"Memo"
	memo.custom_minimum_size.x = _s.memo_width
	_credits.add_child(memo)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override(&"separation", 10)
	memo.add_child(lines)
	_header(lines, _s.credits_header)
	for line in _s.credits:
		var label := _label(lines, line, &"MemoText")
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(lines, _s.credits_line, &"HandwritingSmall")
	_back_button(lines)
	var pin := TextureRect.new()
	pin.texture = _s.tack
	pin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pin.size = _s.tack.get_size() * 0.7
	pin.position = Vector2((_s.memo_width - pin.size.x) / 2.0, -pin.size.y * 0.5)
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits.add_child(pin)


# --- Turning the sheets ---

func _open_menu() -> void:
	_menu.show()
	_settings.hide()
	_credits.hide()
	for row in _rows:
		row.clear()
	_rows[0].grab_focus()


func _open_settings() -> void:
	_menu.hide()
	_credits.hide()
	_settings.show()
	_first_setting.grab_focus()


## The memo is pinned up beside the form, which stays as it is.
func _open_credits() -> void:
	_credits.show()


func _changed() -> void:
	player.apply()
	player.save()


# --- Making things ---

func _row(id: StringName, action: Callable, big := false) -> void:
	var row := FormRow.new(_s, id, big)
	row.ticked.connect(func() -> void:
		for other in _rows:   # one box only
			if other != row:
				other.clear()
		_credits.hide()
		action.call())
	_menu.add_child(row)
	_rows.append(row)


func _toggle(id: StringName, on: bool, action: Callable) -> void:
	var row := FormRow.new(_s, id, false, true)
	row.button_pressed = on
	row.toggled.connect(action)
	_settings.add_child(row)
	if _first_setting == null:
		_first_setting = row


func _ruler(id: StringName, value: float, action: Callable) -> void:
	var ruler := RulerSlider.new(_s, id, value)
	ruler.changed.connect(action)
	_settings.add_child(ruler)
	_space(_settings, 14.0)


func _back_button(parent: Control) -> void:
	var button := Button.new()
	button.text = _s.back
	button.theme_type_variation = &"TapeButton"
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.pressed.connect(_open_menu)
	parent.add_child(button)


## The form's name over a ruled line.
func _header(parent: Control, text: String) -> void:
	_label(parent, text, &"FormHeader")
	var line := Control.new()
	line.custom_minimum_size.y = 6.0
	line.draw.connect(func() -> void:
		line.draw_line(Vector2(0.0, 3.0), Vector2(line.size.x, 3.0), _s.ink, 2.0, true))
	parent.add_child(line)


func _secretary_note() -> Control:
	var box := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		box.add_theme_constant_override(side, 14)
	box.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, box.size)
		var corners := [r.position, Vector2(r.end.x, 0.0), r.end, Vector2(0.0, r.end.y)]
		for i in 4:
			box.draw_dashed_line(corners[i], corners[(i + 1) % 4], _s.ink.lightened(0.3), 1.5, 5.0))
	var lines := VBoxContainer.new()
	box.add_child(lines)
	_label(lines, _s.note_header, &"FormHeader")
	var note := _label(lines, _s.note, &"FormHint")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return box


func _label(parent: Control, text: String, look: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = look
	parent.add_child(label)
	return label


func _space(parent: Control, height: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	parent.add_child(gap)


## The height the pictures were laid out for (the project's window).
static func _screen_height() -> float:
	return ProjectSettings.get_setting("display/window/size/viewport_height")


static func _has_shot_arg() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot"):
			return true
	return false
