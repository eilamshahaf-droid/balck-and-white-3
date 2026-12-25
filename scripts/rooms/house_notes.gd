class_name HouseNotes
extends RefCounted
## What the dollhouse says to the hand: dashes round the room it is about, a yellow note with the reason,
## and the words of whoever lives there.

const U: UiSettings = preload("res://data/ui.tres")
const TEXT := 16

var settings: DollhouseSettings
var shape: HouseShape
var rooms: Rooms
var body: Font
var pen: Font

var _on: Control
var _box := StyleBoxFlat.new()


func _init(on: Control, how: DollhouseSettings) -> void:
	_on = on
	settings = how
	_box.bg_color = U.yellow
	_box.shadow_color = settings.shadow
	_box.shadow_size = 3
	_box.shadow_offset = Vector2(2, 3)


## A yellow note under `about` (over it where there is no room), never on it.
func say(about: Rect2, lines: Array[String]) -> void:
	var note := _rect_of(lines)
	note.position = Vector2(about.get_center().x - note.size.x / 2.0, about.end.y + 8.0)
	if note.end.y > _on.size.y:
		note.position.y = about.position.y - note.size.y - 8.0
	note.position.x = clampf(note.position.x, 0.0, maxf(_on.size.x - note.size.x, 0.0))
	_write(note, lines)


## On the upper edge of `about`: what a click there does, yellow when it pays at once.
func offer(about: Rect2, words: String, pays: bool) -> void:
	var paper := Rect2(Vector2.ZERO, Vector2(IconText.width(words, body, settings.offer_font) + 28.0, settings.offer_font + 18.0))
	paper.position = Vector2(about.get_center().x - paper.size.x / 2.0, about.position.y - paper.size.y * 0.8)
	paper.position.x = clampf(paper.position.x, 0.0, maxf(_on.size.x - paper.size.x, 0.0))
	Ink.button(_on, paper, U.yellow if pays else U.note_paper.lightened(0.5), false)
	IconText.draw(_on, paper.position + Vector2(14.0, settings.offer_font + 6.0), words, body, settings.offer_font, U.ink)


## What the tenants say to somebody who tries to take their room, by hand on a scrap over
## it (under it on the top floor), `off` to the side while it shakes. `whose` room it is.
func answer(whose: BuildingLayout.Piece, off := 0.0) -> void:
	var about := shape.box(whose.cells())
	var who := rooms.tenant_in(shape.index, whose)
	var letters := settings.tenant_font
	var card := Rect2(Vector2.ZERO, Vector2(pen.get_string_size(who.words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, letters).x,
			letters) + settings.tenant_pad * 2.0)
	card.position = Vector2(about.get_center().x - card.size.x / 2.0, about.position.y - card.size.y - 6.0)
	if card.position.y < 0.0:
		card.position.y = about.end.y + settings.strip_height + 6.0
	card.position.x = clampf(card.position.x, 0.0, maxf(_on.size.x - card.size.x, 0.0)) + off
	_on.draw_set_transform(card.get_center(), deg_to_rad(settings.tenant_tilt))
	card.position = -card.size / 2.0
	Ink.paper(_on, card, U.picket_paper, U.ink)
	_on.draw_string(pen, Vector2(card.position.x + settings.tenant_pad.x, letters * 0.3), who.words,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, letters, who.ink)
	_on.draw_set_transform(Vector2.ZERO)


## The card a shop hangs on its door while it is shut: why, over the middle of `room`.
func hang_shut(room: Rect2) -> void:
	var words: String = Economy.S.shut_words
	var card := Rect2(Vector2.ZERO, Vector2(pen.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, settings.shut_font).x,
			settings.shut_font) + settings.shut_pad * 2.0)
	card.position = (room.get_center() - card.size / 2.0).floor()
	_on.draw_line(Vector2(room.get_center().x, room.position.y + 4.0), Vector2(card.position.x + 10.0, card.position.y), U.ink, 1.5, true)
	_on.draw_line(Vector2(room.get_center().x, room.position.y + 4.0), Vector2(card.end.x - 10.0, card.position.y), U.ink, 1.5, true)
	Ink.paper(_on, card, U.picket_paper, U.ink)
	_on.draw_string(pen, card.position + Vector2(settings.shut_pad.x, card.size.y - settings.shut_pad.y - 2.0), words,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, settings.shut_font, U.ink)


## Dashes round all the places in `cells` as one shape.
func trace(cells: Array[Vector2i], edge: Color) -> void:
	for cell in cells:
		var r := shape.slot(cell)
		if not cells.has(cell + Vector2i(0, 1)):
			_dash(r.position, Vector2(r.end.x, r.position.y), edge)
		if not cells.has(cell + Vector2i(0, -1)):
			_dash(Vector2(r.position.x, r.end.y), r.end, edge)
		if not cells.has(cell + Vector2i(-1, 0)):
			_dash(r.position, Vector2(r.position.x, r.end.y), edge)
		if not cells.has(cell + Vector2i(1, 0)):
			_dash(Vector2(r.end.x, r.position.y), r.end, edge)


func _dash(from: Vector2, to: Vector2, color: Color) -> void:
	_on.draw_dashed_line(from, to, color, settings.ghost_width, settings.ghost_dash)


func _rect_of(lines: Array[String]) -> Rect2:
	var wide := 0.0
	for line in lines:
		wide = maxf(wide, IconText.width(line, body, TEXT))
	return Rect2(Vector2.ZERO, Vector2(wide, lines.size() * settings.note_line) + settings.note_pad * 2.0)


func _write(note: Rect2, lines: Array[String]) -> void:
	_on.draw_style_box(_box, note)
	for k in lines.size():
		IconText.draw(_on, note.position + settings.note_pad + Vector2(0.0, 16.0 + k * settings.note_line),
				lines[k], body, TEXT, U.ink)
