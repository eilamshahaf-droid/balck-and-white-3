class_name TablePhotos
extends Control
## The rooms that leave the house in the room editor (the UI brief, "Building over old rooms").
## While the hand rests on old rooms with a new one, they lift, slide out and lie on the table
## as photographs, with what they give back under them; they go home when the hand moves on.
## After the click they stay for as long as it can be undone, with a yellow button across
## them, and then slide off the table.

signal undo_pressed

var settings: DollhouseSettings
var rooms: Rooms
var view: DollhouseView
var pictures: RoomPictures
## Where on the screen the photographs lie.
var table := Rect2()

var _out: Array[BuildingLayout.Piece] = []    # rooms on their way out or back
var _time := 0.0                              # how long they have been going, in seconds
var _kept: Array[BuildingLayout.Piece] = []   # rooms that are gone and can still come back
var _going: Array[BuildingLayout.Piece] = []  # and those that can't any more
var _off := 0.0                               # how far these are off the table, 0 to 1
var _undo := Button.new()

@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_undo.theme_type_variation = &"YellowButton"
	_undo.icon = settings.undo_texture
	_undo.focus_mode = Control.FOCUS_NONE
	_undo.rotation = deg_to_rad(-3.0)
	_undo.visible = false
	_undo.pressed.connect(func() -> void: undo_pressed.emit())
	add_child(_undo)


## Nothing is on the table any more (another house, or the editor closes).
func clear() -> void:
	_out = []
	_kept = []
	_going = []
	_time = 0.0
	view.away = []
	_undo.visible = false
	queue_redraw()


## Do photographs lie on the table.
func has_photos() -> bool:
	return not (_kept.is_empty() and _out.is_empty())


func _process(delta: float) -> void:
	if view.index < 0:
		return
	_look_at_undo()
	var wanted := view.going()
	if not wanted.is_empty() and wanted != _out:
		_out = wanted
		_time = 0.0
	var before := _time
	if not wanted.is_empty():
		_time = minf(_time + delta, _whole())
	elif not _out.is_empty():
		_time = maxf(minf(_time, _whole()) - delta, 0.0)
		if _time <= settings.photo_rest:
			_out = []
			_time = 0.0
	if not _going.is_empty():
		_off = minf(_off + delta / settings.photo_off, 1.0)
		if _off >= 1.0:
			_going = []
		queue_redraw()
	if _time != before:
		queue_redraw()
	view.away = _out if _time > settings.photo_rest else ([] as Array[BuildingLayout.Piece])
	_undo.visible = not _kept.is_empty() and _out.is_empty()
	if _undo.visible:
		var words := settings.undo_words % ceili(rooms.undo_left(view.index))
		if _undo.text != words:
			_undo.text = words
			_undo.reset_size()
			_undo.position = table.get_center() - _undo.size / 2.0 + Vector2(6.0, 4.0)


## The rooms that can be had back have changed: some just left, or came home, or it is too
## late for them.
func _look_at_undo() -> void:
	var now := rooms.undo_rooms(view.index)
	if now == _kept:
		return
	if not _kept.is_empty() and now.is_empty():
		if rooms.layout_of(view.index).pieces.has(_kept[0]):   # home again
			_out = _kept
			_time = _whole()
		else:
			_going = _kept
			_off = 0.0
	elif now == _out:   # they are here already
		_out = []
	_kept = now
	queue_redraw()


func _whole() -> float:
	return settings.photo_rest + settings.photo_lift + settings.photo_slide


func _draw() -> void:
	if view.index < 0:
		return
	for k in _going.size():
		_photo(_going[k], k, _going.size(), 1.0, 1.0, _off * (size.x - table.position.x + 60.0))
	if not _out.is_empty():
		var lift := clampf((_time - settings.photo_rest) / settings.photo_lift, 0.0, 1.0)
		var far := clampf((_time - settings.photo_rest - settings.photo_lift) / settings.photo_slide, 0.0, 1.0)
		if lift > 0.0:
			for k in _out.size():
				_photo(_out[k], k, _out.size(), lift, ease(far, -2.0))
			if far >= 1.0 and rooms.layout_of(view.index).pieces.has(_out[0]):
				_draw_back()
		return
	for k in _kept.size():
		_photo(_kept[k], k, _kept.size(), 1.0, 1.0)


## Room `piece`, photograph `k` of `count`: `far` of the way from its place in the house to the
## table, `aside` pixels off it.
func _photo(piece: BuildingLayout.Piece, k: int, count: int, lift: float, far: float, aside := 0.0) -> void:
	var box := Vector2(RoomPictures.box_of(piece.kind))
	var from := view.box_rect(piece)
	from.position += view.position
	var most := settings.photo_most * (settings.photo_many if count > 2 else 1.0)
	var small := minf(1.0, minf(most.x / from.size.x, most.y / from.size.y))
	var share := Vector2(0.5, 0.5) if count == 1 else Vector2(0.34, 0.3).lerp(Vector2(0.66, 0.7), k / (count - 1.0))
	var at := from.get_center().lerp(table.position + table.size * share, far) + Vector2(aside, 0.0)
	var lies := Transform2D(deg_to_rad((-4.0 if k % 2 == 0 else 3.0) * far),
			Vector2.ONE * lerpf(1.0 + settings.photo_grow * lift, small, far), 0.0, at)
	draw_set_transform_matrix(lies)
	var r := Rect2(-from.size / 2.0, from.size)
	var sheet := r.grow(settings.photo_edge * far)
	draw_rect(Rect2(sheet.position + Vector2(5, 8) * lift, sheet.size), settings.shadow)
	if far > 0.0:
		draw_rect(sheet, Color.WHITE)
		draw_rect(r, settings.stairs_wall)
	var picture := pictures.picture(piece.kind, piece.tenant)
	if picture:
		draw_texture_rect(picture, r, false)
	var bay := r.size / box
	var place := func(cell: Vector2i) -> Rect2:
		var c := cell - piece.origin
		return Rect2(r.position + Vector2(c.x, box.y - 1.0 - c.y) * bay, bay)
	if picture == null:
		for cell in piece.cells():
			draw_rect(place.call(cell), piece.kind.color)
	PegPeople.draw_room(self, piece, place, settings, pictures.people_of(piece.kind), null, lies)
	draw_set_transform(Vector2.ZERO)


## A scrap of tape under them: what comes back.
func _draw_back() -> void:
	var backs := rooms.backs(_out)
	var words := settings.photo_back % roundi(backs.x)
	if roundi(backs.y) > 0:
		words = settings.photo_back_paper % [roundi(backs.x), roundi(backs.y)]
	var wide := IconText.width(words, _number, settings.card_font) + 28.0
	draw_set_transform(Vector2(table.get_center().x - wide / 2.0, table.end.y + 6.0), deg_to_rad(-2.0))
	var scrap := Rect2(0.0, 0.0, wide, 34.0)
	Ink.paper(self, scrap, DollhouseView.U.tape_color)
	IconText.draw(self, Vector2(14.0, 23.0), words, _number, settings.card_font, DollhouseView.U.ink)
	draw_set_transform(Vector2.ZERO)
