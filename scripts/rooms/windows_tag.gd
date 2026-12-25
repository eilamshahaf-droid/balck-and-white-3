class_name WindowsTag
extends Control
## "The windows": a tag beside the house in the planner, on the floor of the room that filled its last free place, while
## nothing hangs at its front yet (Sills). A click goes to the front of the house. It goes with that, when the house is
## left, and when a place is free again; nothing else ever reminds the player of the windows.

signal pressed

const S: DollhouseSettings = preload("res://data/dollhouse.tres")
const UI: UiSettings = preload("res://data/ui.tres")

var rooms: Rooms
var sills: Sills

var _index := -1
var _row := 0            # the floor of the last room
var _wall := Vector2.ZERO   # where its string ends, on the mat
var _pictures := SillPictures.new()

@onready var _type: Font = get_theme_font(&"font", &"Label")


func _ready() -> void:
	size = S.windows_size
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	visible = false
	add_child(_pictures)
	_pictures.taken.connect(queue_redraw)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


## `piece` was put into house `index`, which the player is in.
func look(index: int, piece: BuildingLayout.Piece) -> void:
	if _is_wanted(index):
		_index = index
		_row = maxi(piece.origin.y, 0)
		visible = true


func put_away() -> void:
	_index = -1
	visible = false


## Hang beside the house drawn by `shape` at `corner` on the mat, on that floor or the next one down where none of
## `taken` lies; over `bottom`, and else under the house. Where somebody `speaks` it waits until they have.
func stand(shape: HouseShape, corner: Vector2, taken: Array[Rect2], bottom: float, speaks: Rect2) -> void:
	if _index >= 0 and not _is_wanted(_index):
		put_away()
	if not visible:
		return
	var house := Rect2(corner + shape.house().position, shape.house().size)
	var step := shape.pitch().y
	var middle := corner.y + shape.rect(Vector2i(0, _row)).get_center().y
	var r := Rect2(Vector2(house.end.x + S.windows_beside, middle - size.y / 2.0), size)
	while r.end.y <= bottom and taken.any(func(other: Rect2) -> bool: return other.grow(S.button_gap / 2.0).intersects(r)):
		r.position.y += step
	_wall = Vector2(house.end.x, clampf(r.get_center().y, house.position.y, house.end.y))
	if r.end.y > bottom:
		r.position = Vector2(house.end.x - size.x, house.end.y + S.button_gap)
		_wall = Vector2(r.get_center().x, house.end.y)
	position = r.position
	var waits := speaks.intersects(r)
	modulate.a = 0.0 if waits else 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE if waits else Control.MOUSE_FILTER_STOP


func _is_wanted(index: int) -> bool:
	return rooms.layout_of(index).free_cells() == 0 and sills.is_open(index) and sills.windows_of(index).is_empty()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


func _draw() -> void:
	var hot := Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
	var wall := _wall - position
	Ink.tie(self, wall.clamp(Vector2.ZERO, size), wall)
	var r := Ink.button(self, Rect2(Vector2.ZERO, size), UI.yellow if hot else UI.help_kraft, hot)
	var picture := _pictures.picture(sills.settings.kinds[0])
	if picture:
		draw_texture_rect(picture, Rect2(r.position + S.windows_picture.position, S.windows_picture.size), false)
	draw_string(_type, Vector2(r.position.x + S.windows_picture.end.x + 10.0, r.get_center().y + 7.0), S.windows_words,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, UI.ink)
