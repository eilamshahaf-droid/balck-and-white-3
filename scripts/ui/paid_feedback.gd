class_name PaidFeedback
extends Control
## What a building cost, seen leaving the numbers strip (the UI brief, "Paid actions"):
## sewing buttons fly from the money and pages from the paperwork to the building's roof, and
## the pages of a file that is buried to its grave (Graves),
## and nothing stays there. An application for a grant goes off to a closed office as pink sheets, and
## out of the envelope that comes back the buttons fly up to the money. The amounts themselves are written by Hud. One Control draws
## them all, and sleeps when none is in the air.

const S: UiSettings = preload("res://data/ui.tres")

## One button or page on its way.
class Token:
	var kind := UiIcon.Kind.MONEY
	var place := Vector3.ZERO  # where it goes, in the city
	var to := Vector2.ZERO     # and on the screen
	var clock := 0.0           # below 0: still waiting its turn
	var bend := 0.0            # how far its path swings aside, -1..1
	var spin := 0.0
	var pink := false
	var rises := false     # out of the grant's envelope up to the money

@export var hud: Hud
@export var camera: Camera3D
@export var decrees: Decrees
@export var breaches: Breaches
@export var inspectors: Inspectors
@export var graves: Graves
@export var pencil: Pencil
@export var grants: Grants
@export var districts: Districts

var _tokens: Array[Token] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	decrees.paid.connect(show_paid)
	breaches.paid.connect(show_paid)
	pencil.built.connect(func(i: int, room: BuildingLayout.Piece, _d: BuildingLayout.Piece) -> void:
		show_paid(pencil.districts.buildings[i], room.paid_paperwork, room.paid))
	grants.applied.connect(_send_application)
	grants.approved.connect(func(_count: int) -> void: _send_coins())
	inspectors.file_buried.connect(func() -> void:
		_send(UiIcon.Kind.PAPERWORK, graves.newest(), S.paid_most))
	set_process(false)


## Buttons for `money` and pages for `paperwork` fly to `building`'s roof.
func show_paid(building: Node3D, paperwork: float, money: float) -> void:
	_send(UiIcon.Kind.PAPERWORK, _roof(building), ceili(paperwork / S.paid_per_page))
	_send(UiIcon.Kind.MONEY, _roof(building), ceili(money / S.paid_per_button))


## Pink sheets to the nearest office that is still City Hall's.
func _send_application() -> void:
	var from := districts.start_building().global_position
	var best: Node3D = null
	for index in districts.keys:
		var office := districts.buildings[index]
		if districts.sends_inspectors(index) and (best == null
				or office.global_position.distance_squared_to(from) < best.global_position.distance_squared_to(from)):
			best = office
	if best == null:
		return
	var before := _tokens.size()
	_send(UiIcon.Kind.PAPERWORK, _roof(best), S.paid_most)
	for k in range(before, _tokens.size()):
		_tokens[k].pink = true


func _send_coins() -> void:
	for i in Grants.S.coins:
		var token := Token.new()
		token.rises = true
		token.clock = -Grants.S.pays_after - i * Grants.S.coin_every + S.paid_seconds
		token.bend = randf_range(0.3, 0.7)
		token.spin = randf_range(-1.0, 1.0) * S.paid_spin
		_tokens.append(token)
	set_process(true)


## How many are in the air (for the tests).
func flying() -> int:
	return _tokens.size()


func _send(kind: UiIcon.Kind, place: Vector3, count: int) -> void:
	for i in mini(count, S.paid_most):
		var token := Token.new()
		token.kind = kind
		token.place = place
		token.clock = -i * S.paid_stagger
		token.bend = randf_range(0.5, 1.0) * (1.0 if i % 2 == 0 else -0.4)
		token.spin = randf_range(-1.0, 1.0) * S.paid_spin
		_tokens.append(token)
	set_process(not _tokens.is_empty())


func _process(delta: float) -> void:
	for i in range(_tokens.size() - 1, -1, -1):
		var token := _tokens[i]
		token.clock += delta
		if not token.rises:
			token.to = _seen(token.place)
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
		if token.rises:
			token.to = from
			from = hud.envelope_at()
			if from == Vector2.INF:   # the player is in the planner
				continue
		var eased := t * t * (3.0 - 2.0 * t)
		var way := token.to - from
		# A shallow swing to one side, as if tossed.
		var aside := way.orthogonal().normalized() * sin(t * PI) * token.bend * S.paid_arc
		var side := S.paid_size * lerpf(1.0, S.paid_shrink, t * t)
		draw_set_transform(from + way * eased + aside, token.spin * t)
		var r := Rect2(Vector2.ONE * -side / 2.0, Vector2.ONE * side)
		if token.pink:
			Ink.paper(self, r.grow_individual(-side * 0.12, 0.0, -side * 0.12, 0.0), S.pink, S.ink)
		else:
			UiIcon.draw_on(self, token.kind, r)
	draw_set_transform(Vector2.ZERO)


static func _roof(building: Node3D) -> Vector3:
	return building.global_position + Vector3.UP * BuildingBox.size_of(building).y / 2.0


## `place` on the screen; kept at the screen's edge when it is off it.
func _seen(place: Vector3) -> Vector2:
	var at := camera.unproject_position(place)
	if camera.is_position_behind(place):
		at = Vector2(size.x - at.x, size.y)
	return at.clamp(Vector2.ZERO, size)
