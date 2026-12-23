class_name PieceTag
extends Control
## The kraft tag tied to the picked piece in the room designer, with what can be done to
## it: turn, one more, take out, size. It hangs over the piece, or beside it when there is
## no room above.

signal turned
signal duplicated
signal removed
signal sized

const U: UiSettings = preload("res://data/ui.tres")
const ABOVE := 34.0   # from the piece up to the tag
const BESIDE := 18.0

var settings: RoomDesignerSettings

var _paper := PanelContainer.new()
var _turn: Button
var _tie := Vector2.INF   # where the string goes, in this control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func build(layout: DesignerLayout) -> void:
	for child in _paper.get_children():
		_paper.remove_child(child)
		child.queue_free()
	if _paper.get_parent() == null:
		_paper.theme_type_variation = &"PieceTag"
		add_child(_paper)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 0)
	_paper.add_child(row)
	var acts: Array[Signal] = [turned, duplicated, removed, sized]
	for i in acts.size():
		var tool := Button.new()
		tool.icon = settings.icon(settings.tool_icons[i])
		tool.text = "" if layout.touch else settings.tool_names[i]
		tool.theme_type_variation = layout.tool_look
		tool.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tool.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER if layout.touch else VERTICAL_ALIGNMENT_TOP
		tool.expand_icon = true
		tool.custom_minimum_size = layout.tool
		tool.focus_mode = Control.FOCUS_NONE
		tool.pressed.connect(func() -> void: acts[i].emit())
		row.add_child(tool)
		if i == 0:
			_turn = tool
	_paper.reset_size()


func can_turn(yes: bool) -> void:
	_turn.visible = yes
	_paper.reset_size()


## Hang over `piece`, inside `room` (both on the screen).
func hang(piece: Rect2, room: Rect2) -> void:
	var at := Vector2(piece.get_center().x - _paper.size.x / 2.0, piece.position.y - ABOVE - _paper.size.y)
	_tie = Vector2(piece.get_center().x, piece.position.y)
	if at.y < room.position.y:
		at = Vector2(piece.end.x + BESIDE, maxf(piece.position.y, room.position.y))
		_tie = Vector2.INF
		if at.x + _paper.size.x > room.end.x:
			at.x = piece.position.x - BESIDE - _paper.size.x
	at.x = clampf(at.x, room.position.x, maxf(room.position.x, room.end.x - _paper.size.x))
	_paper.position = at.round()
	queue_redraw()


func paper() -> Rect2:
	return _paper.get_rect()


func _draw() -> void:
	if _tie != Vector2.INF:
		var from := Vector2(clampf(_tie.x, _paper.position.x + 8.0, _paper.position.x + _paper.size.x - 8.0),
				_paper.position.y + _paper.size.y - 2.0)
		draw_line(from, _tie, U.string_color, 2.0, true)
