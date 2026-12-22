class_name Clipboard
extends TextureRect
## City Hall's clipboard, tilted, at the left of the screen and in the middle of its
## height, with the version on its clip: the title screen's forms lie on it, and the
## settings the Esc menu opens.

# Loaded at run time: what the .tres does not store, a const preload folds to null.
var s: TitleSettings = load("res://data/title.tres")


func _init() -> void:
	texture = s.clipboard
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	set_anchors_preset(Control.PRESET_CENTER_LEFT)
	var screen: float = ProjectSettings.get_setting("display/window/size/viewport_height")
	offset_left = s.board_position.x
	offset_top = s.board_position.y - screen / 2.0
	offset_right = offset_left + s.board_size.x
	offset_bottom = offset_top + s.board_size.y
	pivot_offset = s.board_size / 2.0
	rotation_degrees = s.board_tilt
	var version := Label.new()
	version.text = "%s %s" % [
			str(ProjectSettings.get_setting("application/config/release_stage")).to_upper(),
			ProjectSettings.get_setting("application/config/version")]
	version.theme_type_variation = &"ClipLabel"
	version.position = s.version_at.position
	version.size = s.version_at.size
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(version)


## Clip `sheet` to the board.
func hold(sheet: FormSheet) -> void:
	sheet.position = s.sheet.position
	sheet.size = s.sheet.size
	add_child(sheet)
