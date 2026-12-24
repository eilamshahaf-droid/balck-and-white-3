class_name HelpLabel
extends Label
## A small strip of tape at the bottom right with the few controls that matter now. A part of it goes once
## the player has done what it says; "H" stays, and opens the card with four pictures
## (HelpCard). H or Esc puts the card away.

signal opened

const S: UiSettings = preload("res://data/ui.tres")

@export var tools: HandTools
@export var hand: GodHand
@export var favour: Favour

var _timer := 0.0
var _card := HelpCard.new()
var _left: Array[String] = [S.help_click, S.help_lift]


func _ready() -> void:
	theme_type_variation = &"HintTape"
	_card.visible = false
	_card.top_level = true
	add_child(_card)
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
		var under := tools.cards.cases.frame.signs.taken().any(func(r: Rect2) -> bool: return r.intersects(get_global_rect()))
		self_modulate.a = 0.0 if _card.visible or under else 1.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H:
		show_card(not _card.visible)
	elif event.is_action_pressed(&"ui_cancel") and _card.visible:
		show_card(false)
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _card.visible


func put_away() -> void:
	show_card(false)


func show_card(on: bool) -> void:
	_card.visible = on
	self_modulate.a = 0.0 if on else 1.0
	var screen := get_viewport_rect().size
	_card.position = Vector2((screen.x - _card.size.x) / 2.0, screen.y - _card.size.y - S.help_margin)
	if on:
		opened.emit()


func _done(part: String) -> void:
	if _left.has(part):
		_left.erase(part)
		_write()


func _write() -> void:
	text = S.help_favour if favour.is_out() else " · ".join(_left + [S.help_more])
	reset_size()
	# With the man on the hand it is all there is to read.
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM if favour.is_out() else Control.PRESET_BOTTOM_RIGHT,
			Control.PRESET_MODE_MINSIZE, S.help_edge)
