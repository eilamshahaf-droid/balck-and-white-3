class_name HouseCards
extends Control
## The photographs under "One house comes along. Which?" (HouseChoice): the houses the player worked on longest, cut open as
## in the planner, for that is how they are known, with number, street and what they bring. The one whose house is in the
## hand is yellow and is the button that takes it.

const S: AlongSettings = preload("res://data/along.tres")
const U: UiSettings = preload("res://data/ui.tres")
const EDGE := 10.0
const TEXT := 20

## The house in the hand, or -1.
var over := -1:
	set(now):
		if now != over:
			over = now
			queue_redraw()

var _houses: Array[int] = []
var _rooms: Rooms
var _economy: Economy
var _pictures: RoomPictures

@onready var _marker: Font = get_theme_font(&"font", &"Heading")
@onready var _type: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")
@onready var _pen: Font = get_theme_font(&"font", &"Handwriting")


## Of `houses`, the one worked on longest first.
func _init(houses: Array[int], rooms: Rooms, economy: Economy, pictures: RoomPictures) -> void:
	_houses = houses
	_rooms = rooms
	_economy = economy
	_pictures = pictures


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pictures.taken.connect(func(_id: StringName) -> void: queue_redraw())
	resized.connect(queue_redraw)


## Where the photograph of the `k`th of them lies.
func place(k: int) -> Rect2:
	var room := S.card_size + Vector2(0.0, S.card_grows if _houses[k] == over else 0.0)
	return Rect2(Vector2(S.cards_at.x + k * (S.card_size.x + S.cards_gap), size.y - S.cards_at.y - room.y), room)


## What all of them take of the screen.
func area() -> Rect2:
	return place(0).merge(place(_houses.size() - 1))


## The house whose photograph is at `at`, or -1.
func house_at(at: Vector2) -> int:
	for k in _houses.size():
		if place(k).has_point(at):
			return _houses[k]
	return -1


func has(house: int) -> bool:
	return _houses.has(house)


func _draw() -> void:
	for k in _houses.size():
		var r := place(k)
		draw_set_transform(r.get_center(), deg_to_rad(S.card_tilts[k % S.card_tilts.size()]))
		_draw_card(Rect2(-r.size / 2.0, r.size), _houses[k], _houses[k] == over)
		if k == 0 and _houses.size() > 1:
			_draw_note(Vector2(r.size.x / 2.0 - S.card_note.x, -r.size.y / 2.0 - S.card_note.y * 0.7))
	draw_set_transform(Vector2.ZERO)


func _draw_card(r: Rect2, house: int, hot: bool) -> void:
	r = Ink.button(self, r, U.yellow if hot else Color.WHITE, hot)
	var photo := Rect2(r.position + Vector2(EDGE, EDGE), Vector2(r.size.x - EDGE * 2.0, S.card_photo))
	draw_rect(photo, S.card_sky)
	_draw_house(photo, _rooms.layout_of(house))
	draw_rect(photo, U.ink, false, 1.5)
	var y := photo.end.y + 8.0
	var tile := Rect2(photo.position.x, y, 28.0, 26.0)
	draw_rect(tile, U.taken_gold)
	draw_rect(tile, U.ink, false, 1.5)
	draw_string(_number, Vector2(tile.position.x, y + 20.0), str(_rooms.districts.number_of(house)), HORIZONTAL_ALIGNMENT_CENTER, tile.size.x, 18, U.ink)
	draw_string(_marker, Vector2(tile.end.x + 8.0, y + 21.0), _rooms.districts.city.address_of(house), HORIZONTAL_ALIGNMENT_LEFT,
			photo.end.x - tile.end.x - 8.0, TEXT, U.ink)
	IconText.draw(self, Vector2(photo.position.x + 2.0, y + 52.0), S.card_brings % [_economy.living_in(house), pull_of(house, _economy)], _number, TEXT, U.ink)
	if hot:
		var band := Rect2(photo.position.x, r.end.y - EDGE - 32.0, photo.size.x, 32.0)
		draw_rect(band, U.ink)
		draw_string(_type, band.position + Vector2(0.0, 23.0), S.take, HORIZONTAL_ALIGNMENT_CENTER, band.size.x, TEXT, Color.WHITE)


## What house `index` pulls in the next district.
static func pull_of(index: int, economy: Economy) -> int:
	return roundi(economy.sum_of(index).points * economy.S.came_pull)


## `layout` with its front off, on the ground of `photo`, as large as goes in.
func _draw_house(photo: Rect2, layout: BuildingLayout) -> void:
	var shape := _rooms.settings.bay_width / _rooms.settings.floor_height
	var high := minf((photo.size.y - S.card_roof - 6.0) / layout.rows, (photo.size.x - EDGE * 2.0) / (layout.columns * shape))
	var bay := Vector2(high * shape, high)
	var foot := Vector2(photo.get_center().x - bay.x * layout.columns / 2.0, photo.end.y)
	for y in layout.rows:
		for x in layout.columns:
			var there := _bay(foot, bay, Vector2i(x, y))
			if layout.is_stairs(Vector2i(x, y)):
				draw_rect(there, _pictures.settings.stairs_wall)
				var flight := _pictures.stairs(y)
				if flight:
					draw_texture_rect(flight, there, false)
			else:
				draw_texture_rect_region(_pictures.settings.bare_picture(Vector2i(x, y)), there, _wall_part(there, Vector2i(x, y)))
	for piece in layout.pieces:
		if piece.origin.y >= 0:   # the cellar is under the street
			_draw_room(foot, bay, piece)
	for y in layout.rows:
		draw_line(foot + Vector2(0.0, -bay.y * y), foot + Vector2(bay.x * layout.columns, -bay.y * y), U.ink, 1.5)
	var walls := Rect2(foot - Vector2(0.0, bay.y * layout.rows), bay * Vector2(layout.columns, layout.rows))
	draw_rect(walls, U.ink, false, 1.5)
	draw_rect(Rect2(walls.position - Vector2(3.0, S.card_roof), Vector2(walls.size.x + 6.0, S.card_roof)), S.card_roof_color)


## The lower part of the picture of a bare place: it was drawn for a high floor.
func _wall_part(there: Rect2, cell: Vector2i) -> Rect2:
	var whole := _pictures.settings.bare_picture(cell).get_size()
	var high := whole.x * there.size.y / there.size.x
	return Rect2(0.0, whole.y - high, whole.x, high)


func _draw_room(foot: Vector2, bay: Vector2, piece: BuildingLayout.Piece) -> void:
	var picture := _pictures.of_piece(piece)
	for cell in piece.cells():
		var there := _bay(foot, bay, cell)
		if picture == null:
			draw_rect(there, piece.kind.color)
			continue
		var box := RoomPictures.box_of(piece.kind)
		var part := picture.get_size() / Vector2(box)
		var c := cell - piece.origin
		draw_texture_rect_region(picture, there, Rect2(Vector2(c.x, box.y - 1 - c.y) * part, part))
	for cell in piece.cells():   # a wall wherever the room ends
		if not piece.cells().has(cell - Vector2i(1, 0)):
			var there := _bay(foot, bay, cell)
			draw_line(there.position, Vector2(there.position.x, there.end.y), U.ink, 1.5)


func _bay(foot: Vector2, bay: Vector2, cell: Vector2i) -> Rect2:
	return Rect2(foot + Vector2(cell.x * bay.x, -(cell.y + 1) * bay.y), bay)


func _draw_note(at: Vector2) -> void:
	var note := Rect2(at, S.card_note)
	Ink.paper(self, note, Color.WHITE, U.ink)
	draw_string(_pen, at + Vector2(0.0, note.size.y * 0.7), S.card_longest, HORIZONTAL_ALIGNMENT_CENTER, note.size.x, TEXT, U.ask_ink)
