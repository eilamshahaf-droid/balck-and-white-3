extends Label
## The controls, folded away to one strip of tape with the few that matter now until
## the player asks for them all (H), which opens them on an index card. H or Esc folds it.
## A part of the strip goes once the player has done what it says; "H" stays.

const HOLD := "HOLD on a building for its tags"
const LIFT := "LIFT Reps and inspectors"
const ALL := "H all controls"

@export var tools: HandTools
@export var hand: GodHand

var _full := ""
var _open := false
var _left: Array[String] = [HOLD, LIFT]


func _ready() -> void:
	_full = text
	tools.opened.connect(_done.bind(HOLD))
	hand.lifted.connect(func(body: Node3D) -> void:
		if body is Inspector or body is Citizen:
			_done(LIFT))
	_fold(true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H:
		_fold(_open)
	elif event.is_action_pressed(&"ui_cancel") and _open:
		_fold(true)
		get_viewport().set_input_as_handled()


func _done(part: String) -> void:
	if _left.has(part):
		_left.erase(part)
		if not _open:
			_fold(true)


func _fold(on: bool) -> void:
	_open = not on
	text = " · ".join(_left + [ALL]) if on else _full
	theme_type_variation = &"HintTape" if on else &"SlipLabel"
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 12)
