class_name Pause
extends CanvasLayer
## The player's own pause (Space): the city stands still and loses some of its colour,
## and a small sign hangs from the number strip, but the hand, the camera, the wheels and
## the room editor go on working, so a building can be planned in peace. The game never
## pauses by itself when a building's rooms open. The Esc menu holds everything still
## while it is up (`hold`), and leaves the pause as it found it.

const S: UiSettings = preload("res://data/ui.tres")
const THEME: Theme = preload("res://data/ui_theme.tres")

## What keeps working while the player has the game paused.
@export var keep_awake: Array[Node] = []
## The opening pauses the whole tree itself; Space does nothing until it is closed.
@export var screens: StageScreens

var _desk := Control.new()
var _sign := KraftSign.new(S.pause_sign_size)
var _on := false
var _held := false
var _drained := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_desk.theme = THEME
	_desk.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_desk)
	_desk.draw.connect(_draw_strings)
	_sign.write(S.pause_title, &"SignTitle")
	_sign.write(S.pause_line, &"SignLine")
	_sign.position = S.pause_sign_at
	for node: Node in [_sign, _sign.get_child(0)]:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_desk.add_child(_sign)
	_desk.modulate.a = 0.0
	set_process(false)


## The next scene starts awake and in colour.
func _exit_tree() -> void:
	get_tree().paused = false
	ArtStyle.set_drain(0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE \
			and not _held and not screens.is_open():
		set_paused(not _on)
		get_viewport().set_input_as_handled()


func set_paused(on: bool) -> void:
	_on = on
	_apply()


## Everything stands still, the hand too, for as long as the menu is up.
func hold(on: bool) -> void:
	_held = on
	_apply()


func _apply() -> void:
	for node in keep_awake:
		node.process_mode = Node.PROCESS_MODE_ALWAYS if _on and not _held else Node.PROCESS_MODE_INHERIT
	get_tree().paused = _on or _held
	set_process(true)


## The colour runs out of the city, and back.
func _process(delta: float) -> void:
	var step := delta / S.pause_fade
	_drained = move_toward(_drained, 1.0 if _on or _held else 0.0, step)
	ArtStyle.set_drain(_drained)
	var shown := 1.0 if _on and not _held else 0.0
	_desk.modulate.a = move_toward(_desk.modulate.a, shown, step)
	_sign.position.y = S.pause_sign_at.y - S.pause_drop * (1.0 - _desk.modulate.a)
	_desk.queue_redraw()
	set_process(_desk.modulate.a != shown or _drained != (1.0 if _on or _held else 0.0))


## From the number strip down to the sign's two holes.
func _draw_strings() -> void:
	for side in 2:
		var hole := _sign.hole(side)
		var lean := S.pause_string_lean * (1.0 if side == 0 else -1.0)
		_desk.draw_line(Vector2(hole.x + lean, S.pause_string_top), hole, S.twine, 2.5, true)
