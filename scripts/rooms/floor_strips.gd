class_name FloorStrips
extends RefCounted
## The edges of the dollhouse's floors: strips of pale wood with the names of the rooms and what they
## give (RoomWords); the one under the hand is yellow and says more.

const U: UiSettings = preload("res://data/ui.tres")
const TEXT := 16
const PAD := 7.0   # from a strip's end to its words

var settings: DollhouseSettings
var shape: HouseShape
var words: RoomWords
var rooms: Rooms
var pencil: Pencil
var head: Font
var number: Font

var _on: Control


func _init(on: Control) -> void:
	_on = on


## The edges of the floors: a piece of wood under every room, with its name on its widest floor.
func draw(layout: BuildingLayout, away: Array[BuildingLayout.Piece]) -> void:
	for y in layout.rows:
		var x := 0
		while x < layout.columns:
			var piece := layout.piece_at(Vector2i(x, y))
			if piece and away.has(piece):
				piece = null
			var draft := _draft_at(layout, Vector2i(x, y))
			var bays := 1
			while (piece or draft) and x + bays < layout.columns and (draft or layout.piece_at(Vector2i(x + bays, y)) == piece) \
					and _draft_at(layout, Vector2i(x + bays, y)) == draft:
				bays += 1
			var r := shape.strip_rect(Vector2i(x, y), bays)
			_on.draw_rect(r, settings.pencil_wood if draft else settings.strip_wood)
			_on.draw_line(Vector2(r.position.x, r.end.y - 1.0), r.end - Vector2(0.0, 1.0), settings.strip_edge, 2.0)
			_on.draw_line(Vector2(r.end.x, r.position.y), r.end, settings.strip_edge, 1.5)
			if piece and piece.taped > 0.0 and bays == 1 and name_row(piece.kind).y == y - piece.origin.y:
				write(r, "", Tapes.loss_of(piece), true, U.red)   # no room for more
			elif piece and name_row(piece.kind).y == y - piece.origin.y:
				write(r, words.name_of(piece), words.brief_of(piece, layout), not piece.runs() or piece.lacking,
						U.red if piece.taped > 0.0 else U.good if words.helps(piece) else U.ink)
			elif draft:
				_write_draft(r, draft, y - draft.origin.y)
			x += bays


## A ring of blue pen round the name of `piece`, as somebody draws one: not quite closed and not quite straight.
func ring(piece: BuildingLayout.Piece) -> void:
	var row := name_row(piece.kind)
	var r := shape.strip_rect(piece.origin + Vector2i(row.x, row.y), row.z)
	var wide := minf(_wide(head, words.name_of(piece)), r.size.x - PAD * 2.0)
	var middle := Vector2(r.position.x + PAD + wide / 2.0, r.get_center().y)
	var half := Vector2(wide / 2.0, r.size.y / 2.0) + settings.ring_past
	var line := PackedVector2Array()
	for k in 41:
		var turn := deg_to_rad(-200.0 + 380.0 * k / 40.0)
		line.append(middle + Vector2(cos(turn), sin(turn)) * half * (1.0 + 0.09 * (k / 40.0 - 0.5)))
	_on.draw_polyline(line, U.note_paper, 6.0, true)
	_on.draw_polyline(line, U.blue, 3.0, true)


func _draft_at(layout: BuildingLayout, cell: Vector2i) -> BuildingLayout.Piece:
	var drawing := layout.drawing_at(cell)
	return drawing if drawing else layout.remembered_at(cell)


## The strip under the room at `origin`, yellow, as long as `title` and `more` need.
func draw_hot(kind: RoomKind, origin: Vector2i, title: String, more: String) -> void:
	var row := name_row(kind)
	if origin.y < 0:   # no wood between the cellar's rows: under all of it
		row = Vector3i(0, 0, RoomPictures.box_of(kind).x)
	draw_hot_at(shape.strip_rect(origin + Vector2i(row.x, row.y), row.z), title, more)


func draw_hot_at(r: Rect2, title: String, more: String) -> void:
	r.size.y = settings.strip_height
	var wide := _wide(head, title) + PAD * 2.0
	if more != "":
		wide += IconText.width(more, number, settings.strip_font) + PAD * 2.0
	r.size.x = maxf(r.size.x, wide)
	r.position = r.position.clamp(Vector2.ZERO, Vector2(maxf(_on.size.x - r.size.x, 0.0), _on.size.y))
	_on.draw_rect(Rect2(r.position + Vector2(2, 3), r.size), settings.shadow)
	_on.draw_rect(r, U.yellow)
	_on.draw_rect(r, U.ink, false, 1.5)
	write(r, title, more, true)


## `title` at the left of the strip `r` and `brief` at its right; where both don't fit the
## brief goes, or with `matters` words of the title.
func write(r: Rect2, title: String, brief: String, matters: bool, ink := U.ink, title_ink := U.ink) -> void:
	if r.size.y < settings.strip_height:
		return
	var y := r.get_center().y + TEXT * 0.36
	var room := r.size.x - PAD * 2.0
	var wide := IconText.width(brief, number, settings.strip_font) if brief != "" else 0.0
	if wide > 0.0 and (matters or _wide(head, title) + PAD * 2.0 + wide <= room):
		IconText.draw_back(_on, Vector2(r.end.x - PAD, y), brief, number, settings.strip_font, ink)
		room -= wide + PAD
	while title.contains(" ") and _wide(head, title) > room:
		title = _shorter(title)
	_on.draw_string(head, Vector2(r.position.x + PAD, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, title_ink)


## `title` with a word less: "Office" for a small one, but "Mail" for its room.
func _shorter(title: String) -> String:
	var last := title.get_slice(" ", title.get_slice_count(" ") - 1)
	return title.left(title.rfind(" ")) if settings.says_little(last) else title.substr(title.find(" ") + 1)


## The strip `r` under floor `row` of a pencilled room: its name in grey and, while it
## has no ticket yet that says it (HousePlan), its price, which goes under another floor of the room where the two have no place side by side.
func _write_draft(r: Rect2, draft: BuildingLayout.Piece, row: int) -> void:
	var kind := draft.kind
	var price := "$%d" % roundi(rooms.money_of(kind)) if pencil.place_of(draft) < 0 and not pencil.is_old(draft) else ""
	var its_row := name_row(kind)
	var room := shape.strip_rect(draft.origin + Vector2i(its_row.x, its_row.y), its_row.z).size.x - PAD * 3.0
	var price_row := its_row.y
	if _wide(head, kind.title) + IconText.width(price, number, settings.strip_font) > room \
			and RoomPictures.box_of(kind).y > 1:
		price_row = RoomPictures.box_of(kind).y - 1 if its_row.y == 0 else 0
	write(r, kind.title if row == its_row.y else "", price if row == price_row else "", true, U.ink,
			settings.pencil_name)


## Where the name of a room of `kind` goes: from its corner, the first place of its widest
## floor (the lowest of them), and in z how many places that floor has.
static func name_row(kind: RoomKind) -> Vector3i:
	var best := Vector3i(0, 0, 0)
	for c in kind.cells:
		if kind.cells.has(c - Vector2i(1, 0)):
			continue
		var bays := 1
		while kind.cells.has(c + Vector2i(bays, 0)):
			bays += 1
		if bays > best.z or bays == best.z and c.y < best.y:
			best = Vector3i(c.x, c.y, bays)
	return best


func _wide(font: Font, line: String) -> float:
	return IconText.width(line, font, TEXT)
