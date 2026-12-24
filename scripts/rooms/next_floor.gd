class_name NextFloor
extends Control
## The floor the house on the room editor's mat could still have: a pale dashed one standing
## on its roof, with a button that says what it costs. The button is yellow only when no
## place in the house is empty any more; short of money it is grey and says how long that
## still takes.

signal pressed

const U: UiSettings = preload("res://data/ui.tres")

var settings: DollhouseSettings
var rooms: Rooms
var economy: Economy

var _building: Node3D
var _full := false   # no place in the house is empty
var _wait: Rooms.Wait
var _hot := false
var _early := EarlyClick.new()


func _init() -> void:
	mouse_entered.connect(_warm.bind(true))
	mouse_exited.connect(_warm.bind(false))
	add_child(_early)


## Stand on the roof of building `index`, whose top edge is `roof` in the view.
func stand_on(index: int, roof: Rect2) -> void:
	refresh(index)
	visible = not rooms.decrees.is_done(&"floors", _building)
	position = roof.position - Vector2(0.0, settings.next_floor)
	size = Vector2(roof.size.x, settings.next_floor)


## Look again at what can be paid for.
func refresh(index: int) -> void:
	_building = rooms.districts.buildings[index]
	_full = not rooms.layout_of(index).has_free()
	_wait = rooms.wait_of(rooms.decrees.money_cost(&"floors", _building), rooms.decrees.cost(&"floors", _building),
			economy.money_rate, economy.paperwork_rate)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if not _can_pay() and not rooms.decrees.is_sealed(_building):
			_early.press(_can_pay, pressed.emit)
		pressed.emit()


func _can_pay() -> bool:
	return rooms.decrees.can_afford(&"floors", _building) and not rooms.decrees.is_sealed(_building)


func _warm(on: bool) -> void:
	_hot = on
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, settings.next_floor_pale)
	var corners: Array[Vector2] = [r.position, Vector2(r.end.x, 0.0), r.end, Vector2(0.0, r.end.y)]
	for k in 4:
		draw_dashed_line(corners[k], corners[(k + 1) % 4], Color.WHITE, settings.open_width, settings.ghost_dash)
	var price := settings.next_floor_words % [roundi(rooms.decrees.money_cost(&"floors", _building)),
			roundi(rooms.decrees.cost(&"floors", _building))]
	var button := Vector2(settings.next_floor_button, r.size.y - 6.0)
	var is_sealed := rooms.decrees.is_sealed(_building)
	var can := _wait.share >= 1.0 and not is_sealed
	if is_sealed:
		price = settings.next_floor_sealed
	elif not can:
		if _wait.seconds < INF:
			price += "   " + settings.wait_text(_wait.seconds)
		button.x = settings.next_floor_button_wide
	button.x = minf(button.x, r.size.x - 12.0)
	PayButton.draw(self, Rect2(r.get_center() - button / 2.0 + Vector2(_early.shift(), 0.0), button), price, can, _hot,
			U.yellow if _full else settings.paper)
