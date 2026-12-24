class_name Pause
extends CanvasLayer
## The player's own pause (Space): the city stands still and loses some of its colour,
## and a small sign hangs from the number strip and pulls up again, but the hand, the camera, the wheels and
## the room editor go on working, so a building can be planned in peace. The game never
## pauses by itself when a building's rooms open. The Esc menu holds everything still
## while it is up (`hold`), and leaves the pause as it found it. A miracle holds its breath for a moment
## (`still`): nothing moves, and neither sign nor colour says so.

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
var _still := false
var _drained := 0.0
var _seen := 0.0      # seconds the whole sign has been down
var _folded := 0.0    # 1: pulled up behind the strip, only its foot shows
var _foot := Label.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_desk.theme = THEME
	_desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	# The sign goes up behind the number strip, which another layer draws.
	_desk.offset_top = S.pause_string_top
	_desk.clip_contents = true
	_desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_desk)
	_desk.draw.connect(_draw_strings)
	_sign.write(S.pause_title, &"SignTitle")
	_sign.write(S.pause_line, &"SignLine")
	_foot.text = S.pause_foot
	_foot.theme_type_variation = &"SignLine"
	_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_foot.size = Vector2(S.pause_sign_size.x, 26.0)
	_foot.position.y = S.pause_sign_size.y - S.pause_peek + 6.0
	_foot.modulate.a = 0.0
	_sign.add_child(_foot)
	_sign.position.x = S.pause_sign_at.x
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
	_seen = 0.0
	_apply()


## Everything stands still, the hand too, for as long as the menu is up.
func hold(on: bool) -> void:
	_held = on
	_apply()


## Every clock stands still, but nobody paused the game.
func still(on: bool) -> void:
	_still = on
	_apply()


func is_only_still() -> bool:
	return _still and not _on and not _held


func _apply() -> void:
	for node in keep_awake:
		node.process_mode = Node.PROCESS_MODE_ALWAYS if _on and not _held else Node.PROCESS_MODE_INHERIT
	get_tree().paused = _on or _held or _still
	set_process(true)


## The colour runs out of the city, and back. The sign hangs whole for a moment, then
## pulls up so that nothing in the city stays covered; the mouse over its foot brings it
## down again.
func _process(delta: float) -> void:
	var step := delta / S.pause_fade
	_drained = move_toward(_drained, 1.0 if _on or _held else 0.0, step)
	ArtStyle.set_drain(_drained)
	var shown := 1.0 if _on and not _held else 0.0
	_desk.modulate.a = move_toward(_desk.modulate.a, shown, step)
	_seen += delta
	if Rect2(_sign.position, _sign.size).has_point(_desk.get_local_mouse_position()):
		_seen = 0.0
	_folded = move_toward(_folded, 1.0 if _seen > S.pause_whole_seconds else 0.0, step)
	_foot.modulate.a = _folded
	(_sign.get_child(0) as Control).modulate.a = 1.0 - _folded
	var down := S.pause_sign_at.y - S.pause_string_top
	_sign.position.y = lerpf(down, S.pause_peek - _sign.size.y, smoothstep(0.0, 1.0, _folded)) \
			- S.pause_drop * (1.0 - _desk.modulate.a)
	_desk.queue_redraw()
	set_process(_on or _held or _desk.modulate.a > 0.0 or _drained > 0.0)


## From the number strip down to the sign's two holes.
func _draw_strings() -> void:
	for side in 2:
		var hole := _sign.hole(side)
		var lean := S.pause_string_lean * (1.0 if side == 0 else -1.0)
		_desk.draw_line(Vector2(hole.x + lean, minf(0.0, hole.y - 10.0)), hole, S.twine, 2.5, true)
