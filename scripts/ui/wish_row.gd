class_name WishRow
extends Control
## On the minutes: a small photograph of everything the blocks still closed want (Wishes), with a word or two
## under it and a blue tick once they have it. A click on one goes to their office.

signal asked(block: int)

const S: UiSettings = preload("res://data/ui.tres")
const TEXT := 16

var wishes: Wishes
var cards: WishCards

var _blocks: Array[int] = []
var _hot := -1   # the one under the hand


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS   # the slip opens under the hand
	custom_minimum_size.y = S.wish_row_card.y + 8.0
	mouse_exited.connect(_point.bind(-1))


func refresh() -> void:
	_blocks.assign(wishes.all.keys())
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_point(range(_blocks.size()).filter(func(k: int) -> bool: return _card(k).has_point(event.position)).reduce(
				func(_was: int, k: int) -> int: return k, -1))
	if _hot >= 0 and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		asked.emit(_blocks[_hot])


func _point(k: int) -> void:
	if k != _hot:
		_hot = k
		queue_redraw()


func _card(k: int) -> Rect2:
	var wide := minf(S.wish_row_card.x, (size.x + S.wish_row_gap) / _blocks.size() - S.wish_row_gap)
	return Rect2(k * (wide + S.wish_row_gap), 4.0, wide, S.wish_row_card.y)


func _draw() -> void:
	var pen := get_theme_font(&"font", &"Handwriting")
	for k in _blocks.size():
		var wish := wishes.of(_blocks[k])
		if wish == null:
			continue
		var r := Ink.button(self, _card(k), S.yellow if k == _hot else S.note_paper.lightened(0.5), k == _hot)
		var picture := Rect2(r.position + Vector2.ONE * 5.0, Vector2(r.size.x - 10.0, r.size.y - 32.0))
		cards.draw_picture(self, picture, wish.kind)
		if wish.is_true:
			WishCards.draw_tick(self, picture)
		draw_string(pen, Vector2(r.position.x, r.end.y - 8.0), wish.kind.short, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, TEXT, S.blue)
