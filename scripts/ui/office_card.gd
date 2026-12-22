class_name OfficeCard
extends Control
## A card the Office opens for something that is a commitment (OfficeCards): its words,
## "Not now" and one yellow button, which goes grey, the reason beside it, when it can't
## be had any more. The loan's ticket and the file's folder each draw their own paper.

const S: UiSettings = preload("res://data/ui.tres")

signal agreed
signal declined
## Its last movement is over.
signal finished

var _words := RichTextLabel.new()
var _yes := Button.new()
var _why := Label.new()


## The words from `at`, `wide` across; the buttons `foot` pixels above the lower edge.
func _lay(at: Vector2, wide: float, foot: float, yes: String) -> void:
	_words.theme_type_variation = &"CardText"
	_words.bbcode_enabled = true
	_words.scroll_active = false
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.position = at
	_words.size = Vector2(wide, 140.0)
	add_child(_words)
	var row := HBoxContainer.new()
	row.position = Vector2(at.x, size.y - foot - 40.0)
	row.size = Vector2(wide, 40.0)
	add_child(row)
	var no := Button.new()
	no.text = S.card_no
	no.theme_type_variation = &"TapeButton"
	no.pressed.connect(declined.emit)
	row.add_child(no)
	_why.theme_type_variation = &"PinkHeader"
	_why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_why.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_why)
	_yes.text = yes
	_yes.theme_type_variation = &"TapeButtonMain"
	_yes.pressed.connect(agreed.emit)
	row.add_child(_yes)


## Say `words`, and `why` it can't be had now ("" when it can).
func tell(words: String, why: String) -> void:
	if _words.text != words:
		_words.text = words
	_yes.disabled = why != ""
	_why.text = why


## It was agreed to: play it out, then `finished`.
func play_out() -> void:
	finished.emit()
