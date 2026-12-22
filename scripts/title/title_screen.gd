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

var _desk: Control
var _menu: FormSheet
var _settings: SettingsSheet
var _credits: Control
var _rows: Array[FormRow] = []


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
	_desk = Control.new()
	_menu = FormSheet.new()
	_credits = Control.new()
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
	var board := Clipboard.new()
	_desk.add_child(board)
	_build_menu()
	board.hold(_menu)
	_settings = SettingsSheet.new(player, true)
	_settings.closed.connect(_open_menu)
	board.hold(_settings)
	_open_menu()


func _build_menu() -> void:
	_menu.header(_s.menu_header)
	_menu.space(18.0)
	var logo := TextureRect.new()
	logo.texture = _s.logo
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size.y = _s.logo.get_height() / 2.0
	_menu.add_child(logo)
	var line := _menu.label(_menu, _s.tagline, &"Handwriting")
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_menu.space(14.0)
	_menu.label(_menu, _s.question, &"FormHeader")
	_row(&"new_game", func() -> void: LoadingScreen.go(get_tree(), GAME), true)
	_row(&"designer", func() -> void: LoadingScreen.go(get_tree(), DESIGNER))
	_row(&"settings", _open_settings)
	_row(&"credits", _open_credits)
	if not OS.has_feature("web"):
		_row(&"quit", func() -> void: get_tree().quit())
	_menu.space(20.0)
	_menu.add_child(_secretary_note())


func _build_credits() -> void:
	_credits.position = _s.memo_position
	_credits.rotation_degrees = _s.memo_tilt
	_desk.add_child(_credits)
	var memo := PanelContainer.new()
	memo.theme_type_variation = &"Memo"
	memo.custom_minimum_size.x = _s.memo_width
	_credits.add_child(memo)
	var lines := FormSheet.new()
	lines.add_theme_constant_override(&"separation", 10)
	memo.add_child(lines)
	lines.header(_s.credits_header)
	for line in _s.credits:
		var label := _menu.label(lines, line, &"MemoText")
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu.label(lines, _s.credits_line, &"HandwritingSmall")
	lines.back_button(_open_menu)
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
	_settings.focus()


## The memo is pinned up beside the form, which stays as it is.
func _open_credits() -> void:
	_credits.show()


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
	_menu.label(lines, _s.note_header, &"FormHeader")
	var note := _menu.label(lines, _s.note, &"FormHint")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return box


static func _has_shot_arg() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot"):
			return true
	return false
