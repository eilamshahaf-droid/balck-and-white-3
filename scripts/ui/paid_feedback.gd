class_name PaidFeedback
extends Control
## What a building cost, seen leaving the numbers strip (the UI brief, "Paid actions"):
## sewing buttons fly from the money and pages from the paperwork to the building's roof,
## and nothing stays there. The amounts themselves are written by Hud. One Control draws
## them all, and sleeps when none is in the air.

const S: UiSettings = preload("res://data/ui.tres")

## One button or page on its way.
class Token:
	var kind := UiIcon.Kind.MONEY
	var building: Node3D
	var to := Vector2.ZERO     # where the roof was last seen on screen
	var clock := 0.0           # below 0: still waiting its turn
	var bend := 0.0            # how far its path swings aside, -1..1
	var spin := 0.0

@export var hud: Hud
@export var camera: Camera3D
@export var decrees: Decrees
@export var menus: BuildingMenus
@export var breaches: Breaches

var _tokens: Array[Token] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	decrees.paid.connect(show_paid)
	menus.paid.connect(show_paid)
	breaches.paid.connect(show_paid)
	set_process(false)


## Buttons for `money` and pages for `paperwork` fly to `building`'s roof.
func show_paid(building: Node3D, paperwork: float, money: float) -> void:
	_send(UiIcon.Kind.PAPERWORK, building, ceili(paperwork / S.paid_per_page))
	_send(UiIcon.Kind.MONEY, building, ceili(money / S.paid_per_button))


## How many are in the air (for the tests).
func flying() -> int:
	return _tokens.size()


func _send(kind: UiIcon.Kind, building: Node3D, count: int) -> void:
	for i in mini(count, S.paid_most):
		var token := Token.new()
		token.kind = kind
		token.building = building
		token.to = _roof(building)
		token.clock = -i * S.paid_stagger
		token.bend = randf_range(0.5, 1.0) * (1.0 if i % 2 == 0 else -0.4)
		token.spin = randf_range(-1.0, 1.0) * S.paid_spin
		_tokens.append(token)
	set_process(not _tokens.is_empty())


func _process(delta: float) -> void:
	for i in range(_tokens.size() - 1, -1, -1):
		var token := _tokens[i]
		token.clock += delta
		if is_instance_valid(token.building):
			token.to = _roof(token.building)
		if token.clock >= S.paid_seconds:
			_tokens.remove_at(i)
	queue_redraw()
	set_process(not _tokens.is_empty())


func _draw() -> void:
	for token in _tokens:
		if token.clock < 0.0:
			continue
		var t := token.clock / S.paid_seconds
		var from := hud.counter_of(token.kind)
		var eased := t * t * (3.0 - 2.0 * t)
		var way := token.to - from
		# A shallow swing to one side, as if tossed.
		var aside := way.orthogonal().normalized() * sin(t * PI) * token.bend * S.paid_arc
		var side := S.paid_size * lerpf(1.0, S.paid_shrink, t * t)
		draw_set_transform(from + way * eased + aside, token.spin * t)
		UiIcon.draw_on(self, token.kind, Rect2(Vector2.ONE * -side / 2.0, Vector2.ONE * side))
	draw_set_transform(Vector2.ZERO)


## The middle of `building`'s roof on screen; kept at the screen's edge when it is off it.
func _roof(building: Node3D) -> Vector2:
	var top := building.global_position + Vector3.UP * BuildingBox.size_of(building).y / 2.0
	var at := camera.unproject_position(top)
	if camera.is_position_behind(top):
		at = Vector2(size.x - at.x, size.y)
	return at.clamp(Vector2.ZERO, size)
