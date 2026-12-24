class_name HouseShape
extends RefCounted
## Where everything of the dollhouse is on the screen: its places, the edges of its floors and its
## cellar, as large as the view lets them be. DollhouseView and the painters ask it.

var settings: DollhouseSettings
var rooms: Rooms
## The building on show, or -1.
var index := -1
## How far the house is up, to show all of its cellar, 0 to 1.
var slid := 0.0

var _on: Control
var _is_held := false   # the house doesn't change its place now:
var _bay_now := Vector2.ZERO
var _strip_now := 0.0
var _house_now := Rect2()


func _init(on: Control) -> void:
	_on = on


## Every place on the wall asks for these, some hundreds of times in one drawing: keep them until `let_go`.
func hold() -> void:
	_bay_now = bay()
	_strip_now = strip()
	_house_now = house()
	_is_held = true


func let_go() -> void:
	_is_held = false


## The place at screen point `at`, or (-1, -1).
func cell_at(at: Vector2) -> Vector2i:
	if index < 0:
		return Vector2i(-1, -1)
	var layout := rooms.layout_of(index)
	var openings := house()
	var cellar := cellar_rect()
	if cellar.has_point(at):
		var place := ((at - cellar.position) / cellar.size * Vector2(layout.columns, layout.cellar)).floor()
		return Vector2i(mini(int(place.x), layout.columns - 1), -1 - mini(int(place.y), layout.cellar - 1))
	if not openings.has_point(at):
		return Vector2i(-1, -1)
	var local := (at - openings.position) / pitch()
	return Vector2i(mini(int(local.x), layout.columns - 1),
			layout.rows - 1 - mini(int(local.y), layout.rows - 1))


## Where the picture of the place `cell` is.
func rect(cell: Vector2i) -> Rect2:
	if cell.y < 0:
		var cellar := cellar_rect()
		var place := Vector2(bay().x, cellar.size.y / maxi(rooms.layout_of(index).cellar, 1))
		return Rect2(cellar.position + Vector2(cell.x, -1 - cell.y) * place, place)
	return Rect2(house().position
			+ Vector2(cell.x, rooms.layout_of(index).rows - 1 - cell.y) * pitch(), bay())


## The place `cell` with the edge of the floor under it.
func slot(cell: Vector2i) -> Rect2:
	return rect(cell).grow_individual(0.0, 0.0, 0.0, strip() if cell.y >= 0 else 0.0)


## The place `cell` as high as a floor: people are as tall in the cellar as anywhere.
func place_of_people(cell: Vector2i) -> Rect2:
	var r := rect(cell)
	return r.grow_individual(0.0, bay().y - r.size.y, 0.0, 0.0)


## The edge of the floor under `bays` places from `cell` on.
func strip_rect(cell: Vector2i, bays: int) -> Rect2:
	var place := rect(cell)
	return Rect2(place.position.x, place.end.y, place.size.x * bays, strip())


## All the places in `cells`, with the edges of their floors.
func box(cells: Array[Vector2i]) -> Rect2:
	var out := slot(cells[0])
	for cell in cells:
		out = out.merge(slot(cell))
	return out


## Where the photograph of `piece` leaves the house: in the middle of the room, all its floors
## one on another.
func room_box(piece: BuildingLayout.Piece) -> Rect2:
	var places := RoomPictures.box_of(piece.kind)
	var whole := rect(piece.origin).merge(rect(piece.origin + places - Vector2i.ONE))
	var room := bay() * Vector2(places)
	return Rect2(whole.get_center() - room / 2.0, room)


## The openings of the house and the edges of its floors, in the middle of the view.
func house() -> Rect2:
	if _is_held:
		return _house_now
	var layout := rooms.layout_of(index)
	var area := pitch() * Vector2(layout.columns, layout.rows)
	var row := bay().y * settings.cellar_high
	var under := street() + row * cellar_shown()
	var at := (_on.size + Vector2(0.0, settings.next_floor_room - under) - area) / 2.0
	at.y -= slid * row * (layout.cellar - cellar_shown())
	return Rect2(at.floor(), area)


## All of the cellar.
func cellar_rect() -> Rect2:
	var layout := rooms.layout_of(index)
	var openings := house()
	return Rect2(openings.position.x, openings.end.y + settings.frame_width + settings.pavement + settings.cellar_frame,
			openings.size.x, floorf(bay().y * settings.cellar_high) * layout.cellar)


## One place on the screen, in the shape the rooms are furnished in: its picture only.
func bay() -> Vector2:
	if _is_held:
		return _bay_now
	var layout := rooms.layout_of(index)
	var shape := rooms.settings.bay_width / rooms.settings.floor_height
	var free := _on.size.x - settings.gutter - settings.frame_width * 2.0
	var tall := (high() - street() - layout.rows * strip()) / (layout.rows + cellar_shown() * settings.cellar_high)
	var wide := minf(settings.bay_most, minf(free / layout.columns, tall * shape))
	return Vector2(wide, wide / shape).floor()


## From one place to the next, the edge of the floor and all.
func pitch() -> Vector2:
	return bay() + Vector2(0.0, strip())


## How high the edge of a floor is: in a house of many low floors there is no room for names.
func strip() -> float:
	if _is_held:
		return _strip_now
	var each := storey(cellar_shown())
	return settings.strip_height if each - settings.strip_height >= settings.strip_floor else settings.slab_width


## The height of a floor and its edge when `below` rows of the cellar show.
func storey(below: float) -> float:
	return (high() - street()) / (rooms.layout_of(index).rows + below * settings.cellar_high)


## The rows of the cellar that show when the house stands as it should.
func cellar_shown() -> float:
	var all := rooms.layout_of(index).cellar
	return settings.cellar_peek if all > 0 and is_peeking() else float(all)


## Is there no height for all of the cellar under floors that can be read.
func is_peeking() -> bool:
	return rooms.layout_of(index).cellar > 0 and storey(rooms.layout_of(index).cellar) < settings.cellar_floor_least


## The height of the pavement and all else that isn't a room between the house and the bottom.
func street() -> float:
	return settings.pavement + settings.cellar_frame * 2.0 if rooms.layout_of(index).cellar > 0 else 0.0


## The height there is for the floors, under the pale one on the roof.
func high() -> float:
	return _on.size.y - settings.next_floor_room - settings.frame_width * 2.0
