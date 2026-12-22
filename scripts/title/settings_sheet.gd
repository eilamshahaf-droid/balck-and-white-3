class_name SettingsSheet
extends FormSheet
## Form 1-B, the player's settings: volumes on rulers and boxes to tick. Everything takes
## effect, and is kept, at once. The title screen and the Esc menu both open it.

## Back was pressed.
signal closed

var player: PlayerSettings

var _first: FormRow


## `with_opening`: offer to show the opening scene again, which only the title can.
func _init(settings: PlayerSettings, with_opening: bool) -> void:
	super()
	player = settings
	player.art_style = ArtStyle.enabled   # V may have changed it since
	header(s.settings_header)
	space(16.0)
	label(self, s.settings_title, &"SheetTitle")
	label(self, s.settings_line, &"HandwritingSmall")
	space(14.0)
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
	if with_opening:
		_toggle(&"opening", not StageScreens.is_seen(), func(on: bool) -> void:
			StageScreens.set_seen(not on))
	var rest := Control.new()
	rest.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(rest)
	back_button(closed.emit)


func focus() -> void:
	_first.grab_focus()


func _changed() -> void:
	player.apply()
	player.save()


func _toggle(id: StringName, on: bool, action: Callable) -> void:
	var row := FormRow.new(s, id, false, true)
	row.button_pressed = on
	row.toggled.connect(action)
	add_child(row)
	if _first == null:
		_first = row


func _ruler(id: StringName, value: float, action: Callable) -> void:
	var ruler := RulerSlider.new(s, id, value)
	ruler.changed.connect(action)
	add_child(ruler)
	space(14.0)
