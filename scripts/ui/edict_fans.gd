class_name EdictFans
extends Control
## The decrees that wait (Edicts), at the lower left beside the miracle: a fan of their three cards for each block, its office's board
## on it. A click flies to the block and lays the cards out (EdictCards). It never moves, blinks or counts; where there are
## more than fit beside what is said in the middle, the rest come as these are answered.

const U: UiSettings = preload("res://data/ui.tres")
const D: DistrictSettings = preload("res://data/districts.tres")

@export var edicts: Edicts
@export var cards: EdictCards
@export var party: BlockParty
@export var economy: Economy
@export var shrine_hand: ShrineHand

var _s: EdictSettings
var _hot := -1
var _blocks: Array[int] = []   # the ones with a fan


func _ready() -> void:
	_s = edicts.settings
	visible = false
	edicts.changed.connect(_look)
	cards.visibility_changed.connect(_look)
	get_viewport().size_changed.connect(_look)
	shrine_hand.visibility_changed.connect(_look)
	cards.pictures.taken.connect(queue_redraw)
	mouse_exited.connect(_point.bind(-1))


## So much of the screen they take; empty while there are none.
func taken() -> Rect2:
	return get_rect() if visible else Rect2()


func _look() -> void:
	visible = not edicts.waiting.is_empty() and not cards.visible
	if not visible:
		_point(-1)
		return
	var left := (shrine_hand.taken().end.x if shrine_hand.visible else 0.0) + _s.fan_gap + U.frame_edge
	var screen := get_viewport_rect().size
	_blocks = edicts.waiting.slice(0, maxi(1, int((screen.x * _s.fans_until - left) / (_s.fan.x + _s.fan_gap))))
	size = Vector2(_blocks.size() * (_s.fan.x + _s.fan_gap) - _s.fan_gap, _s.fan.y + _s.fan_rises)
	position = Vector2(left, screen.y - size.y)
	queue_redraw()


func _process(_delta: float) -> void:
	if visible:
		modulate.a = 0.0 if party.is_on() else 1.0


func _point(at: int) -> void:
	if at == _hot:
		return
	_hot = at
	Pointer.ask(self, at >= 0)
	queue_redraw()


func _fan(n: int) -> Rect2:
	return Rect2(Vector2(n * (_s.fan.x + _s.fan_gap), _s.fan_rises), _s.fan)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var at := -1
		for n in _blocks.size():
			if _fan(n).grow_side(SIDE_TOP, _s.fan_rises).has_point((event as InputEventMouse).position):
				at = n
		_point(at)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _hot >= 0 and economy.in_city:
			cards.go_to(_blocks[_hot])


func _draw() -> void:
	for n in _blocks.size():
		_draw_fan(n)


func _draw_fan(n: int) -> void:
	var r := _fan(n)
	r.position.y -= _s.fan_rises if n == _hot else 0.0
	for k in 3:
		var edict := k as Edicts.Edict
		var foot := Vector2(r.get_center().x + (k - 1) * 34.0, r.position.y + _s.fan_card.y / 2.0 + absf(k - 1) * 5.0)
		draw_set_transform(foot, deg_to_rad((k - 1) * 10.0))
		var card := Rect2(-_s.fan_card / 2.0, _s.fan_card)
		Ink.paper(self, card, U.yellow if n == _hot else U.god_paper, U.god_ink)
		EdictCards.draw_picture(self, Rect2(card.position + Vector2(5.0, 5.0), Vector2(_s.fan_card.x - 10.0, _s.fan_card.x * 0.72)),
				cards.pictures.picture(edict, mini(edicts.level(edict) + 1, Edicts.LEVELS)))
	draw_set_transform(Vector2.ZERO)
	var font := get_theme_font(&"font", &"Number")
	var words := edicts.districts.block_name(_blocks[n]).to_upper()
	var wide := maxf(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 20.0, _s.fan.x)
	var board := Rect2(r.get_center().x - wide / 2.0, r.end.y - 26.0, wide, 24.0)
	draw_rect(board, D.key_board_yours)
	draw_rect(board, U.ink, false, 1.5)
	draw_string(font, Vector2(board.position.x, board.end.y - 6.0), words, HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 16, D.key_label_color)
