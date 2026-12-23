class_name SavingBar
extends Control
## What the money is saved up for: the first room in the line (Pencil), as its shape, a bar
## and the time it still takes. On a scrap of tape under the money in the city, and on the
## index card in the room editor. A click opens the house it is drawn in.

## Show the house of the first in line.
signal asked(index: int)

const U: UiSettings = preload("res://data/ui.tres")
const FONT_SIZE := 16
const PAD := 14.0

var pencil: Pencil
var dollhouse: DollhouseSettings = load("res://data/dollhouse.tres")
var treasury: Treasury
var faith: Faith
## Lying on tape of its own.
var on_tape := true

var _wait: Rooms.Wait
var _words := ""
var _hot := false

@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	visible = false
	size.y = U.saving_height
	custom_minimum_size.y = U.saving_height
	mouse_entered.connect(_warm.bind(true))
	mouse_exited.connect(_warm.bind(false))


## Look again at what waits and what there is.
func refresh() -> void:
	visible = not pencil.line.is_empty()
	if not visible:
		return
	_wait = pencil.wait()
	_words = _say()
	size.x = PAD * 2.0 + U.saving_shape + U.saving_bar.x + 10.0 + _wide() + (U.saving_paper if _wait.for_paper else 0.0)
	queue_redraw()


func _say() -> String:
	if _wait.seconds < INF:
		return dollhouse.wait_text(_wait.seconds)
	var kind := pencil.line[0].drawing.kind
	if _wait.for_paper:
		return U.saving_of % ["", floori(faith.belief_pool), "", roundi(pencil.rooms.paperwork_of(kind))]
	return U.saving_of % ["$", floori(treasury.money), "$", roundi(kind.money)]


func _wide() -> float:
	return _number.get_string_size(_words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x


func _warm(on: bool) -> void:
	_hot = on
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT and visible:
		accept_event()
		asked.emit(pencil.line[0].index)


func _draw() -> void:
	if _wait == null:
		return
	var r := Rect2(Vector2.ZERO, size)
	if on_tape:
		draw_rect(Rect2(Vector2(2.0, 3.0), size), U.paper_shadow)
	if on_tape or _hot:
		draw_rect(r, U.yellow if _hot else U.tape_color)
	var middle := size.y / 2.0
	RoomSigns.draw_shape(self, pencil.line[0].drawing.kind, Rect2(PAD - 3.0, 0.0, U.saving_shape, size.y), 12.0)
	var x := PAD + U.saving_shape
	if _wait.for_paper:
		var picture := U.icon(UiIcon.Kind.PAPERWORK)
		var tall := picture.get_size() * (U.saving_paper - 4.0) / picture.get_size().y
		draw_texture_rect(picture, Rect2(Vector2(x, middle - tall.y / 2.0), tall), false)
		x += U.saving_paper
	var bar := Rect2(Vector2(x, middle - U.saving_bar.y / 2.0), U.saving_bar)
	draw_rect(bar, U.house_empty)
	draw_rect(Rect2(bar.position, bar.size * Vector2(_wait.share, 1.0)), U.saving_fill)
	draw_rect(bar, U.ink, false, 2.0)
	draw_string(_number, Vector2(bar.end.x + 10.0, middle + FONT_SIZE * 0.36), _words, HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, FONT_SIZE, U.ink)
