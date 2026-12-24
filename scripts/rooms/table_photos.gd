class_name TablePhotos
extends Control
## The rooms that leave the house in the room editor (the UI brief, "Building over old rooms").
## While the hand rests on old rooms with a new one, they lift, slide out and lie on the table
## as photographs, with what they give back under them; they go home when the hand moves on.
## After the click they are clipped, small, to the upper right corner of the room that took their place, with
## Undo, for as long as it can be undone; a room only taken out lies in the hole it left. While the hand has
## another room they are put by.

signal undo_pressed

## Where a photograph lies: its middle, how large, how far turned.
class Pose:
	var at: Vector2
	var large: float
	var turned: float
	func _init(where: Vector2, size: float, degrees := 0.0) -> void:
		at = where
		large = size
		turned = deg_to_rad(degrees)

var settings: DollhouseSettings
var rooms: Rooms
var view: DollhouseView
var pictures: RoomPictures
## Where on the screen the photographs lie.
var table := Rect2()

var _out: Array[BuildingLayout.Piece] = []    # rooms on their way out or back
var _time := 0.0                              # how long they have been going, in seconds
var _kept: Array[BuildingLayout.Piece] = []   # rooms that are gone and can still come back
var _by: BuildingLayout.Piece                 # what stands in their place, or null: a hole
var _left_table := false                      # they lay on the table before the click
var _clipped := 0.0                           # how far they are where they stay, 0 to 1
var _going: Array[BuildingLayout.Piece] = []  # and those that can't come back any more, or just did
var _comes_home := false
var _off := 0.0                               # how far these are gone, 0 to 1
var _undo := Button.new()

@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_undo.theme_type_variation = &"YellowButton"
	_undo.icon = settings.undo_texture
	_undo.focus_mode = Control.FOCUS_NONE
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
	return not _out.is_empty()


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
			_comes_home = false
		queue_redraw()
	if _time != before:
		queue_redraw()
	var away := _out if _time > settings.photo_rest else ([] as Array[BuildingLayout.Piece])
	view.away = _going if _comes_home else away
	_undo.visible = not _kept.is_empty() and view.ghost == null   # what a room in the hand would do is said there
	if _time >= _whole():
		queue_redraw()   # what they give back can change
	if not _kept.is_empty():
		_clipped = minf(_clipped + delta / settings.photo_slide, 1.0)
		var words := settings.undo_words % ceili(rooms.undo_left(view.index))
		if _undo.text != words:
			_undo.text = words
			_undo.reset_size()
		_undo.position = _button_at()
		queue_redraw()   # the house may slide


## The rooms that can be had back have changed: some just left, or came home, or it is too
## late for them.
func _look_at_undo() -> void:
	var now := rooms.undo_rooms(view.index)
	if now == _kept:
		return
	if not _kept.is_empty() and now.is_empty():
		_going = _kept
		_comes_home = rooms.layout_of(view.index).pieces.has(_kept[0])
		_off = 0.0
	else:
		_left_table = now == _out
		_out = []
		_time = 0.0
		_clipped = 0.0
		_by = rooms.undone_by(view.index)
	_kept = now
	queue_redraw()


func _whole() -> float:
	return settings.photo_rest + settings.photo_lift + settings.photo_slide


func _draw() -> void:
	if view.index < 0:
		return
	for k in _going.size():
		var stays := _stays(_going, k)
		var ends := _at_home(_going[k], 0.0) if _comes_home else Pose.new(stays.at, 0.0)
		_photo(_going[k], stays, ends, ease(_off, -2.0), 0.0 if _comes_home else 1.0)
	if view.ghost == null:   # that is to be seen in the hole
		for k in _kept.size():
			var from := _on_table(_kept, k) if _left_table else _at_home(_kept[k], 0.0)
			_photo(_kept[k], from, _stays(_kept, k), ease(_clipped, -2.0), 1.0)
		if _by and _clipped >= 1.0 and not _kept.is_empty():
			_draw_clip(_corner() - Vector2(0.0, settings.clip_most.y / 2.0))
	if not _out.is_empty():
		var lift := clampf((_time - settings.photo_rest) / settings.photo_lift, 0.0, 1.0)
		var far := clampf((_time - settings.photo_rest - settings.photo_lift) / settings.photo_slide, 0.0, 1.0)
		if lift > 0.0:
			for k in _out.size():
				_photo(_out[k], _at_home(_out[k], lift), _on_table(_out, k), ease(far, -2.0), far)
			if far >= 1.0 and rooms.layout_of(view.index).pieces.has(_out[0]):
				_draw_back()


# --- Where they lie ---

func _box(piece: BuildingLayout.Piece) -> Rect2:
	var box := view.shape.room_box(piece)
	return Rect2(box.position + view.position, box.size)


func _at_home(piece: BuildingLayout.Piece, lift: float) -> Pose:
	return Pose.new(_box(piece).get_center(), 1.0 + settings.photo_grow * lift)


## Photograph `k` of `all` on the table.
func _on_table(all: Array[BuildingLayout.Piece], k: int) -> Pose:
	var most := settings.photo_most * (settings.photo_many if all.size() > 2 else 1.0)
	var share := Vector2(0.5, 0.5) if all.size() == 1 else Vector2(0.34, 0.3).lerp(Vector2(0.66, 0.7), k / (all.size() - 1.0))
	return Pose.new(table.position + table.size * share, _small(_box(all[k]).size, most), -4.0 if k % 2 == 0 else 3.0)


## The same while it can be undone: at the corner of the room that stands there now, or in its hole.
func _stays(all: Array[BuildingLayout.Piece], k: int) -> Pose:
	var box := _box(all[k])
	if _by == null:
		return Pose.new(box.get_center(), settings.photo_in_hole, -2.0 if k % 2 == 0 else 2.0)
	return Pose.new(_corner() + settings.clip_step * k, _small(box.size, settings.clip_most), 4.0 - 7.0 * k)


func _corner() -> Vector2:
	var box := _box(_by)
	return Vector2(box.end.x, box.position.y) + settings.clip_at


func _small(size_now: Vector2, most: Vector2) -> float:
	return minf(1.0, minf(most.x / size_now.x, most.y / size_now.y))


## Undo hangs under the photograph at the corner; in a hole it lies across it.
func _button_at() -> Vector2:
	if _by:
		return _corner() + Vector2(-_undo.size.x / 2.0, settings.clip_most.y / 2.0)
	var hole := _box(_kept[0])
	for piece in _kept:
		hole = hole.merge(_box(piece))
	return hole.get_center() - _undo.size / 2.0


## Room `piece`, `far` of the way from one place to another; `framed` is how white its paper's edge is.
func _photo(piece: BuildingLayout.Piece, from: Pose, to: Pose, far: float, framed: float) -> void:
	var box := Vector2(RoomPictures.box_of(piece.kind))
	var room := _box(piece).size
	var large := lerpf(from.large, to.large, far)
	if large <= 0.01:
		return
	var lies := Transform2D(lerpf(from.turned, to.turned, far), Vector2.ONE * large, 0.0, from.at.lerp(to.at, far))
	draw_set_transform_matrix(lies)
	var r := Rect2(-room / 2.0, room)
	var sheet := r.grow(settings.photo_edge * framed)
	draw_rect(Rect2(sheet.position + Vector2(5, 8), sheet.size), settings.shadow)
	if framed > 0.0:
		draw_rect(sheet, Color.WHITE)
		draw_rect(r, settings.stairs_wall)
	var picture := pictures.of_piece(piece)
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


## The paper clip that holds them, over their upper edge at `at`.
func _draw_clip(at: Vector2) -> void:
	for k in 2:
		var wide := 6.0 - 2.5 * k
		var up := 13.0 - 5.0 * k
		var down := 15.0 - 4.0 * k
		var line := PackedVector2Array([at + Vector2(wide, down - 8.0)])
		line.append_array([at + Vector2(wide, -up), at + Vector2(wide * 0.6, -up - 3.0), at + Vector2(-wide * 0.6, -up - 3.0),
				at + Vector2(-wide, -up), at + Vector2(-wide, down)])
		draw_polyline(line, settings.clip_color, 2.0, true)


## A scrap of tape under them: what comes back.
func _draw_back() -> void:
	var backs := rooms.backs(_out)
	var words := settings.photo_back % roundi(backs.x)
	if roundi(backs.y) > 0:
		words = settings.photo_back_paper % [roundi(backs.x), roundi(backs.y)]
	var wide := IconText.width(words, _number, settings.card_font) + 28.0
	draw_set_transform(Vector2(table.get_center().x - wide / 2.0, table.end.y - 40.0), deg_to_rad(-2.0))
	var scrap := Rect2(0.0, 0.0, wide, 34.0)
	Ink.paper(self, scrap, DollhouseView.U.tape_color)
	IconText.draw(self, Vector2(14.0, 23.0), words, _number, settings.card_font, DollhouseView.U.ink)
	draw_set_transform(Vector2.ZERO)
