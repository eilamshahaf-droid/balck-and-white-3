class_name MissingSign
extends RefCounted
## What a house's homes lack, on the sign over its roof (NeedFlags): the washing that isn't on the
## line, the letter that didn't come, in the red dashes of the missing people; under it in words what is missing and how many
## people stay away because of it.

const S: UiSettings = preload("res://data/ui.tres")
const DASH := 4.0
const LINE := 20.0
const SHIRT := 26.0   # how wide one is
const PEG := 7.0
const MARGIN := 8.0


## Draw the `lacking` ones over `card`, in words too when it says how many stay `away`.
static func draw(on: Control, card: Rect2, lacking: Array[UiIcon.Kind], away: int) -> void:
	var written := LINE * 2.0 + 4.0 if away > 0 else 0.0
	var room := Rect2(card.position, card.size - Vector2(0.0, written)).grow(-MARGIN)
	var part := room.size.x / maxi(lacking.size(), 1)
	for k in lacking.size():
		var r := Rect2(room.position + Vector2(part * k, 0.0), Vector2(part, room.size.y))
		if lacking[k] == IconText.PICTURES["laundry"]:
			_draw_washing(on, r)
		else:
			_draw_letter(on, r)
	if away <= 0:
		return
	var lines := MissingSign.words(lacking, away)
	_write(on, lines[0], Vector2(card.get_center().x, card.end.y - LINE - 9.0), &"Label")
	_write(on, lines[1], Vector2(card.get_center().x, card.end.y - 9.0), &"Number")


## The gap where one `kind` of them is missing, over `r` in a line of words.
static func draw_gap(on: CanvasItem, kind: UiIcon.Kind, r: Rect2) -> void:
	if kind == IconText.PICTURES["laundry"]:
		on.draw_line(Vector2(r.position.x - 2.0, r.position.y), Vector2(r.end.x + 2.0, r.position.y), S.ink, 1.5, true)
		_draw_shirt(on, r)
	else:
		_draw_letter(on, r)


## "no mail:" and "3 stay away".
static func words(lacking: Array[UiIcon.Kind], away: int) -> PackedStringArray:
	var names := PackedStringArray(lacking.map(func(kind: UiIcon.Kind) -> String:
		return S.picket_no % S.picket_lacking.get(String(IconText.PICTURES.find_key(kind)), "")))
	return [", ".join(names) + ":", S.picket_away % [away, "s" if away == 1 else ""]]


## A line with as many shirts as fit.
static func _draw_washing(on: Control, r: Rect2) -> void:
	var sag := r.size.y * 0.12
	var line := PackedVector2Array()
	for k in 9:
		var t := k / 8.0
		line.append(Vector2(lerpf(r.position.x, r.end.x, t), r.position.y + sag * 4.0 * t * (1.0 - t)))
	on.draw_polyline(line, S.ink, 1.5, true)
	var count := maxi(floori(r.size.x / (SHIRT * 1.5)), 1)
	for k in count:
		var x := lerpf(r.position.x, r.end.x, (k + 0.5) / count)
		_draw_shirt(on, Rect2(x - SHIRT / 2.0, r.position.y + sag * 0.9, SHIRT, r.size.y - sag))


static func _draw_shirt(on: CanvasItem, r: Rect2) -> void:
	var out := PackedVector2Array()
	for p: Vector2 in [Vector2(0.3, 0.0), Vector2(0.42, 0.14), Vector2(0.58, 0.14), Vector2(0.7, 0.0), Vector2(1.0, 0.28),
			Vector2(0.86, 0.46), Vector2(0.76, 0.38), Vector2(0.76, 1.0), Vector2(0.24, 1.0), Vector2(0.24, 0.38),
			Vector2(0.14, 0.46), Vector2(0.0, 0.28), Vector2(0.3, 0.0)]:
		out.append(r.position + p * r.size)
	_dash(on, out)
	for x: float in [0.3, 0.7]:   # its pegs
		var peg := r.position + Vector2(x * r.size.x, 0.0)
		on.draw_line(peg - Vector2(0.0, PEG / 2.0), peg + Vector2(0.0, PEG / 2.0), S.kraft_edge, 3.0)


static func _draw_letter(on: CanvasItem, r: Rect2) -> void:
	var tall := minf(r.size.y, r.size.x * 0.64)
	var box := Rect2(r.get_center() - Vector2(tall / 0.64, tall) / 2.0, Vector2(tall / 0.64, tall))
	_dash(on, PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end,
			Vector2(box.position.x, box.end.y), box.position]))
	_dash(on, PackedVector2Array([box.position, box.get_center() + Vector2(0.0, tall * 0.1), Vector2(box.end.x, box.position.y)]))


static func _dash(on: CanvasItem, line: PackedVector2Array) -> void:
	for k in line.size() - 1:
		on.draw_dashed_line(line[k], line[k + 1], S.red, 1.8, DASH)


static func _write(on: Control, text: String, middle: Vector2, look: StringName) -> void:
	var font := on.get_theme_font(&"font", look)
	IconText.draw(on, middle - Vector2(IconText.width(text, font, S.picket_font) / 2.0, 0.0), text, font, S.picket_font, S.ink)
