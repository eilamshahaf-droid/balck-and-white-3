class_name WishNote
extends Control
## The wish of the block being won that asks for one certain house (HouseRule), beside the house in the room editor:
## its picture and its name in blue pen, and one line with the next thing to do in this very house. The rooms that
## line speaks of have a ring of the same pen round their names (`about`, FloorStrips). When the house has it, a big
## tick, and how many names sign.

const U: UiSettings = preload("res://data/ui.tres")

var settings: DollhouseSettings
var wishes: Wishes
var pull: Pull
var cards: WishCards   # for the picture

## The rooms its line speaks of.
var about: Array[BuildingLayout.Piece] = []

var _asked := -1     # the block whose petition opened this house
var _granted := -1   # the one that got it while the player is in here
var _signs := 0      # so many names waited for it
var _block := -1
var _line := ""

@onready var _pen: Font = get_theme_font(&"font", &"Handwriting")
@onready var _body: Font = get_theme_font(&"font", &"Label")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = settings.wish_size
	visible = false
	wishes.granted.connect(func(block: int) -> void:
		if block == _block and is_visible_in_tree():
			_granted = block
			_signs = wishes.waiting(block))


## Another house was opened, for the wish of `block` or for none (-1).
func begin(block := -1) -> void:
	_asked = block
	_granted = -1


## Look again at building `index`.
func refresh(index: int) -> void:
	_block = _granted if _granted >= 0 else _find()
	visible = _block >= 0 and not wishes.districts.is_gift(index)
	about.clear()
	if not visible:
		return
	_line = ""
	if _granted >= 0:
		_line = settings.wish_signs % _signs if _signs != 1 else settings.wish_signs_one
	else:
		var todo := wishes.rule.todo(wishes.of(_block).kind, index)
		_line = todo.words
		about = todo.about
	queue_redraw()


## The block it speaks for: the one it was opened for, or the one the homes pull at.
func _find() -> int:
	for block: int in [_asked, pull.target] + pull.targets:
		var wish := wishes.of(block)
		if wish and not wish.is_true and wish.kind.sort == WishKind.Sort.HOUSE:
			return block
	return -1


func _draw() -> void:
	Ink.paper(self, Rect2(Vector2.ZERO, size), U.note_paper.lightened(0.5), settings.paper_edge)
	var wish := wishes.of(_block)
	if wish == null:
		return
	var picture := Rect2(Vector2.ONE * settings.wish_edge, settings.wish_picture)
	cards.draw_picture(self, picture, wish.kind)
	if _granted >= 0:
		WishCards.draw_tick(self, picture)
	var x := picture.end.x + 14.0
	var wide := size.x - x - settings.wish_edge
	var title := _pen.get_multiline_string_size(wish.kind.title, HORIZONTAL_ALIGNMENT_LEFT, wide, settings.wish_font).y
	draw_multiline_string(_pen, Vector2(x, 30.0), wish.kind.title, HORIZONTAL_ALIGNMENT_LEFT, wide, settings.wish_font, 2, U.blue)
	draw_multiline_string(_body, Vector2(x, 26.0 + title), _line, HORIZONTAL_ALIGNMENT_LEFT, wide, 18, 2, U.ink)
