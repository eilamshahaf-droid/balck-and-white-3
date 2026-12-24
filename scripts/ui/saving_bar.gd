class_name SavingBar
extends Control
## The drawing that is built next, in words: on a scrap under the money in the city, which one, where and for how
## much. On the index card in the room editor the one the player saves up for (Pencil.saving_for), with the bar and
## the sum. A click shows its house.

## Show the house of building `index`.
signal asked(index: int)
## The hand is on it, or off it again (-1).
signal pointed(index: int)

const U: UiSettings = preload("res://data/ui.tres")
const FONT_SIZE := 16
const PAD := 14.0

var pencil: Pencil
## A scrap of its own, not lines on a card.
var on_tape := true

var _plan: Pencil.Plan
var _words := ""
var _hot := false

@onready var _font: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	visible = false
	size.y = U.money_row_high if on_tape else U.saving_height + U.saving_line
	mouse_entered.connect(_warm.bind(true))
	mouse_exited.connect(_warm.bind(false))


## Look again at what is saved for and what there is.
func refresh() -> void:
	_plan = pencil.saving_for
	if _plan == null and on_tape and not pencil.line.is_empty() and not pencil.is_asking(pencil.next()):
		_plan = pencil.next()
	visible = _plan != null
	if not visible:
		return
	var title := _plan.drawing.kind.title
	_words = U.saving_next % [title, _where(), roundi(pencil.price(_plan).x)] if on_tape else U.saving_words(title)
	var wide := _font.get_string_size(_words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, U.money_row_font if on_tape else FONT_SIZE).x
	if not on_tape:
		wide = maxf(wide, U.saving_bar.x + 10.0 + IconText.width(pencil.sum_so_far(_plan), _number, FONT_SIZE))
	size.x = PAD * 2.0 + wide
	queue_redraw()


## Its house: the number on the roof, or the address of one that has none yet.
func _where() -> String:
	var number := pencil.districts.number_of(_plan.index)
	return U.saving_number % number if number > 0 else pencil.districts.city.address_of(_plan.index)


## "$430 of $800".
static func sum_of(have: float, cost: float, sign_: String) -> String:
	return U.saving_of % [sign_, floori(have), "$" if sign_ == "$" else "", roundi(cost)]


func _warm(on: bool) -> void:
	_hot = on
	pointed.emit(_plan.index if on and _plan else -1)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT and _plan:
		accept_event()
		asked.emit(_plan.index)


func _draw() -> void:
	if _plan == null:
		return
	if on_tape:
		Ink.hang(self, Vector2(PAD * 2.0, 0.0), U.money_row_down)
		var face := Ink.button(self, Rect2(Vector2.ZERO, size), U.yellow if _hot else U.tape_color, _hot)
		draw_string(_font, Vector2(PAD, face.position.y + U.money_row_base), _words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, U.money_row_font, U.ink)
		return
	if _hot:
		draw_rect(Rect2(Vector2.ZERO, size), U.yellow)
	var y := U.saving_height / 2.0 + FONT_SIZE * 0.36
	draw_string(_font, Vector2(PAD, y), _words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, U.ink)
	y += U.saving_line
	draw_gauge(self, Vector2(PAD, y - FONT_SIZE * 0.36), pencil.wait(_plan).share)
	IconText.draw(self, Vector2(PAD + U.saving_bar.x + 10.0, y), pencil.sum_so_far(_plan), _number, FONT_SIZE, U.ink)


## The bar from `at`, the middle of its left end, `share` full.
static func draw_gauge(on: CanvasItem, at: Vector2, share: float) -> void:
	var bar := Rect2(at - Vector2(0.0, U.saving_bar.y / 2.0), U.saving_bar)
	on.draw_rect(bar, U.house_empty)
	on.draw_rect(Rect2(bar.position, bar.size * Vector2(share, 1.0)), U.saving_fill)
	on.draw_rect(bar, U.ink, false, 2.0)
