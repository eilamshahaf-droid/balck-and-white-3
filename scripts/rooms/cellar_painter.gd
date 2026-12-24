class_name CellarPainter
extends RefCounted
## Draws the cellar of the headquarters under its dollhouse: the pavement, brick in the light of
## a bare bulb, and on the wall in chalk the rooms that are meant to go there (RoomKind.cellar),
## each a button. What stands about goes when a room comes; a room brings its own light.

const U: UiSettings = preload("res://data/ui.tres")
const TEXT := 16

var settings: DollhouseSettings
var rooms: Rooms
var number: Font
var head: Font
## Who may stand there (Favour).
var guest: CellarGuest

var _on: CanvasItem
var _place: Callable   # a place -> where its picture is
var _swing := 0.0      # how far the bulb hangs aside, 1 to 0


func _init(on: CanvasItem, place: Callable) -> void:
	_on = on
	_place = place
	guest = CellarGuest.new(on, place)


## The bulb swings a little: the planner was opened.
func swing() -> void:
	(_on as Node).create_tween().tween_method(func(far: float) -> void:
		_swing = sin(far * TAU * settings.bulb_swings) * (1.0 - far)
		_on.queue_redraw(), 0.0, 1.0, settings.bulb_seconds)


## The chalk room of building `index` at the place `cell`, or null.
func chalk_at(index: int, cell: Vector2i) -> RoomKind:
	for id: StringName in rooms.settings.cellar_chalk:
		var kind := rooms.settings.kind(id)
		if kind.cells.has(cell - rooms.settings.cellar_chalk[id]) and _is_chalked(index, kind):
			return kind
	return null


## Is the outline of `kind` on the wall: its places are free, and it can or will be had here.
func _is_chalked(index: int, kind: RoomKind) -> bool:
	return rooms.layout_of(index).fits(kind, rooms.settings.cellar_chalk[kind.id]) \
			and (rooms.is_locked(kind) or rooms.why_not_another(index, kind) == "")


## The pavement over all of the `cellar`, and its walls, for building `index`; `hot` is the chalk
## room under the hand.
func draw(index: int, cellar: Rect2, hot: RoomKind) -> void:
	var layout := rooms.layout_of(index)
	var street := Rect2(cellar.position.x - settings.pavement_over, cellar.position.y - settings.cellar_frame - settings.pavement,
			cellar.size.x + settings.pavement_over * 2.0, settings.pavement)
	var frame := cellar.grow(settings.cellar_frame)
	_on.draw_rect(Rect2(frame.position + settings.shadow_offset, frame.size), settings.shadow)
	_on.draw_rect(frame, settings.cellar_edge)
	_on.draw_rect(Rect2(street.position + Vector2(0.0, 4.0), street.size), settings.shadow)
	_on.draw_rect(street, settings.pavement_color)
	_on.draw_rect(Rect2(street.position, Vector2(street.size.x, 3.0)), settings.pavement_color.lightened(0.45))
	var small := _scale(_place.call(Vector2i(0, -1)))
	_on.draw_set_transform(cellar.position, 0.0, Vector2.ONE * small)
	_on.draw_texture_rect(settings.cellar_bricks, Rect2(Vector2.ZERO, cellar.size / small), true)
	_on.draw_set_transform(Vector2.ZERO)
	var is_lit := layout.piece_at(rooms.settings.cellar_bulb) == null and layout.drawing_at(rooms.settings.cellar_bulb) == null
	if is_lit:
		_on.draw_texture_rect(settings.cellar_light, cellar, false)
	else:
		_on.draw_rect(cellar, settings.cellar_dark)
	for id: StringName in rooms.settings.cellar_chalk:
		if _is_chalked(index, rooms.settings.kind(id)):
			_draw_chalk(index, cellar, rooms.settings.kind(id), hot)
	for k in settings.cellar_things.size():
		_draw_thing(layout, settings.cellar_things[k], rooms.settings.cellar_spots[k])
	if is_lit:
		_draw_bulb()
	guest.draw(index)


func _draw_chalk(index: int, cellar: Rect2, kind: RoomKind, hot: RoomKind) -> void:
	var first: bool = rooms.settings.cellar_chalk.keys()[0] == kind.id
	var closed := rooms.is_locked(kind)
	var chalk := Color(settings.chalk, 1.0 if kind == hot else settings.chalk_faint if closed else settings.chalk.a)
	_on.draw_texture_rect(settings.chalk_later if closed else settings.chalk_first if first else settings.chalk_second,
			cellar, false, chalk)
	var words := _words_of(kind)
	var origin := rooms.settings.cellar_chalk[kind.id]
	var row := rooms.settings.cellar_words[kind.id]
	var room: Rect2 = _place.call(origin + Vector2i(row.x, row.y))
	room.size.x *= row.z
	if closed:
		room = _place.call(origin + Vector2i(0, RoomPictures.box_of(kind).y - 1))
		var px := roundi(room.size.y * 0.45)
		_on.draw_string(head, room.get_center() + Vector2(-px * 0.25, px * 0.36), words[0], HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, chalk)
		return
	var y := room.get_center().y - (words.size() - 1) * TEXT * 0.7 + TEXT * 0.36
	for k in words.size():
		var font := number if k == words.size() - 1 and k > 0 else head
		var wide := font.get_string_size(words[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT).x
		var left := minf(room.get_center().x - wide / 2.0, room.end.x - wide - settings.chalk_inside)
		if first and k == words.size() - 1 and guest.is_here(index):   # he rubbed out what it costs
			var share := guest.written(index)
			if share == 0.0:
				guest.draw_smear(Vector2(left + wide / 2.0, y + (k - 0.25) * TEXT * 1.4), room.size.x * 0.62)
			words[k] = words[k].left(ceili(words[k].length() * share))
		_on.draw_string(font, Vector2(left, y + k * TEXT * 1.4), words[k],
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, chalk)


## Its name over two lines where they are short, and its price.
func _words_of(kind: RoomKind) -> PackedStringArray:
	if rooms.is_locked(kind):
		return ["?"]
	var money := roundi(rooms.money_of(kind))
	var price := settings.chalk_free if money == 0 else "$%d" % money
	return [kind.title, settings.chalk_later_words % price if rooms.is_too_dear(kind) else price]


## Something that stands on the floor of the place `spot`, or hangs over it, while no room is there.
func _draw_thing(layout: BuildingLayout, picture: Texture2D, spot: Vector3) -> void:
	var cell := Vector2i(floori(spot.x), floori(spot.y))
	if not layout.is_free(cell):
		return
	var r: Rect2 = _place.call(cell)
	var size := picture.get_size() * _scale(r)
	_on.draw_texture_rect(picture, Rect2(Vector2(r.position.x + r.size.x * fposmod(spot.x, 1.0) - size.x / 2.0,
			r.position.y + (r.size.y - size.y) * spot.z), size), false)


func _draw_bulb() -> void:
	var r: Rect2 = _place.call(rooms.settings.cellar_bulb)
	var size := settings.cellar_bulb_picture.get_size() * _scale(r)
	_on.draw_set_transform(Vector2(r.get_center().x, r.position.y), _swing * deg_to_rad(settings.bulb_degrees))
	_on.draw_texture_rect(settings.cellar_bulb_picture, Rect2(Vector2(-size.x / 2.0, 0.0), size), false)
	_on.draw_set_transform(Vector2.ZERO)


## The pictures are drawn for a place so wide.
func _scale(r: Rect2) -> float:
	return r.size.x / settings.cellar_drawn_for
