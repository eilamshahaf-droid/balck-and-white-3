class_name IconText
extends RefCounted
## Words with little pictures between them: "+2{person}  +20{pull}". A name in braces is
## drawn as its picture (UiIcon), as high as the words around it; "{no_post}" leaves a gap in red dashes (MissingSign), and "{~330}"
## strikes out the words themselves, "{#8}" is the plate of house number 8, in red where nothing else is said: it got dearer.

const S: UiSettings = preload("res://data/ui.tres")
const PICTURES := {
	"paper": UiIcon.Kind.PAPERWORK, "coin": UiIcon.Kind.MONEY, "rep": UiIcon.Kind.REP,
	"pull": UiIcon.Kind.PULL, "person": UiIcon.Kind.PERSON, "skilled": UiIcon.Kind.SKILLED,
	"missing": UiIcon.Kind.MISSING, "missing_skilled": UiIcon.Kind.MISSING_SKILLED,
	"post": UiIcon.Kind.POST, "laundry": UiIcon.Kind.LAUNDRY, "arrow": UiIcon.Kind.ARROW,
	"house": UiIcon.Kind.HOUSE, "fixer": UiIcon.Kind.FIXER, "pencil": UiIcon.Kind.PENCIL, "tick": UiIcon.Kind.TICK,
	"hand": UiIcon.Kind.HAND, "eye": UiIcon.Kind.EYE,
	"shut_eye": UiIcon.Kind.SHUT_EYE, "clock": UiIcon.Kind.CLOCK, "candle": UiIcon.Kind.CANDLE,
	"school": UiIcon.Kind.SCHOOL, "health": UiIcon.Kind.HEALTH,
}
const PHOTOS: Array[UiIcon.Kind] = [UiIcon.Kind.MONEY, UiIcon.Kind.REP]


## How wide `text` comes out.
static func width(text: String, font: Font, tall: int) -> float:
	return _run(null, Vector2.ZERO, text, font, tall, Color.WHITE)


## Write `text` with its baseline at `at`; returns where it ends.
static func draw(on: CanvasItem, at: Vector2, text: String, font: Font, tall: int, ink: Color, strike := S.red) -> float:
	return at.x + _run(on, at, text, font, tall, ink, strike)


## The same, so that it ends at `at`; returns where it starts.
static func draw_back(on: CanvasItem, at: Vector2, text: String, font: Font, tall: int, ink: Color) -> float:
	var from := at.x - width(text, font, tall)
	draw(on, Vector2(from, at.y), text, font, tall, ink)
	return from


static func _run(on: CanvasItem, at: Vector2, text: String, font: Font, tall: int, ink: Color, strike := S.red) -> float:
	var x := at.x
	var parts := text.split("{")
	for k in parts.size():
		var words := parts[k]
		var end := words.find("}")
		var picture := words.left(maxi(end, 0)).trim_prefix("no_")
		if k > 0 and PICTURES.has(picture):
			var kind: UiIcon.Kind = PICTURES[picture]
			var box := S.icon(kind).get_size() * tall * (
					S.icon_photo / S.icon(kind).get_height() if PHOTOS.has(kind) else S.icon_scale)
			if on:
				var r := Rect2(Vector2(x + S.icon_space, at.y - tall * 0.36 - box.y / 2.0), box)
				if words.begins_with("no_"):
					MissingSign.draw_gap(on, kind, r)
				else:
					UiIcon.draw_on(on, kind, r)
			x += box.x + S.icon_space * 2.0
			words = words.substr(end + 1)
		elif k > 0 and words.begins_with("#") and end > 0:
			var plate := Rect2(x + S.icon_space, at.y - tall * 1.1, font.get_string_size(words.substr(1, end - 1),
					HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall).x + 14.0, tall * 1.5)
			if on:
				HousePlate.draw_on(on, plate, words.substr(1, end - 1), false, tall)
			x += plate.size.x + S.icon_space * 2.0
			words = words.substr(end + 1)
		elif k > 0 and words.begins_with("~") and end > 0:
			var struck := words.substr(1, end - 1)
			var wide := font.get_string_size(struck, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall).x
			if on:
				on.draw_string(font, Vector2(x, at.y), struck, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall, ink)
				on.draw_line(Vector2(x - 2.0, at.y - tall * 0.3), Vector2(x + wide + 2.0, at.y - tall * 0.36), strike, 2.0, true)
			x += wide
			words = words.substr(end + 1)
		if words != "":
			if on:
				on.draw_string(font, Vector2(x, at.y), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall, ink)
			x += font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall).x
	return x - at.x
