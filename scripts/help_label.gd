class_name HelpLabel
extends Label
## A small strip of tape at the bottom right with the few controls that matter now. A part of it goes once
## the player has done what it says; the button beside it stays, after ten minutes as a mere "?", and opens the card with four pictures
## (HelpCard) and closes it, as H does. Esc or a click anywhere puts it away too.

signal opened

const S: UiSettings = preload("res://data/ui.tres")

@export var tools: HandTools
@export var hand: GodHand
@export var favour: Favour
@export var events: EventLog

var _timer := 0.0
var _card := HelpCard.new()
var _more := Button.new()
var _left: Array[String] = [S.help_click, S.help_lift]


func _ready() -> void:
	theme_type_variation = &"HintTape"
	_card.visible = false
	_card.top_level = true
	add_child(_card)
	_more.text = S.help_more
	_more.theme_type_variation = &"TapeButton"
	_more.add_theme_font_size_override(&"font_size", S.help_more_font)
	_more.focus_mode = Control.FOCUS_NONE
	_more.pressed.connect(func() -> void: show_card(not _card.visible))
	add_child(_more)
	tools.opened.connect(_done.bind(S.help_click))
	hand.own_building_clicked.connect(func(_b: Node3D) -> void: _done(S.help_click))
	hand.lifted.connect(func(body: Node3D) -> void:
		if body is Inspector or body is Citizen:
			_done(S.help_lift))
	favour.changed.connect(_write)
	_write()


## The sign of a man who can be lifted comes before what it says.
func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = S.refresh
		if events.seconds >= S.help_short_after and _more.text != S.help_short:
			_more.text = S.help_short
			_write()
		var under := tools.cards.cases.frame.signs.taken().any(func(r: Rect2) -> bool: return r.intersects(get_global_rect()))
		_show(not _card.visible and not tools.cards.cases.frame.edict_cards.visible, not under)


func _input(event: InputEvent) -> void:
	if _card.visible and event is InputEventMouseButton and event.pressed and not _more.is_hovered():
		show_card(false)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H:
		show_card(not _card.visible)
	elif event.is_action_pressed(&"ui_cancel") and _card.visible:
		show_card(false)
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _card.visible


## Where its button is on the screen.
func button() -> Rect2:
	return _more.get_global_rect() if _more.visible else Rect2()


func put_away() -> void:
	show_card(false)


func show_card(on: bool) -> void:
	_card.visible = on
	_show(not on)
	var screen := get_viewport_rect().size
	_card.position = Vector2((screen.x - _card.size.x) / 2.0, screen.y - _card.size.y - S.help_margin)
	if on:
		opened.emit()


## The strip of tape `on`, which the open card replaces; and both while they are `free` to be seen.
func _show(on: bool, free := true) -> void:
	self_modulate.a = 1.0 if on and free and text != "" else 0.0
	_more.visible = free and not favour.is_out()


func _done(part: String) -> void:
	if _left.has(part):
		_left.erase(part)
		_write()


func _write() -> void:
	text = S.help_favour if favour.is_out() else " · ".join(_left)
	reset_size()
	# With the man on the hand it is all there is to read.
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM if favour.is_out() else Control.PRESET_BOTTOM_RIGHT,
			Control.PRESET_MODE_MINSIZE, S.help_edge)
	if not favour.is_out():
		_more.reset_size()
		position.x -= _more.size.x + S.help_gap
		_more.position = Vector2(size.x + S.help_gap, (size.y - _more.size.y) / 2.0)
	_show(not _card.visible)
