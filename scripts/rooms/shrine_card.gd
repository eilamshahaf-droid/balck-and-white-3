class_name ShrineCard
extends Control
## The Shrine's own sheet in the room editor, on the god's lavender paper: what whoever lives in
## that house does for you, and how many candles that is now.

const U: UiSettings = preload("res://data/ui.tres")
const S: ShrineSettings = preload("res://data/shrine.tres")
const LEFT := 16.0
const HIGH := 122.0

var shrine: Shrine
var wide := 200.0

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(wide, HIGH)
	visible = false


## Look again; building `index` is on the mat.
func refresh(index: int) -> void:
	visible = shrine.districts.is_gift(index)
	if visible:
		queue_redraw()


func _draw() -> void:
	Ink.paper(self, Rect2(Vector2.ZERO, size), U.god_paper, U.god_ink)
	draw_string(_head, Vector2(LEFT, 28.0), S.card_title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, U.ink)
	var lines := S.card_words.split("\n")
	for k in lines.size():
		draw_string(_body, Vector2(LEFT, 52.0 + 20.0 * k), lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, U.ink)
	var rate := roundi(shrine.a_minute)
	IconText.draw(self, Vector2(LEFT, 106.0), S.card_rate % [rate, rate], _number, 20, U.ink)
