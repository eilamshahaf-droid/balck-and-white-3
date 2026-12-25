class_name HousePainter
extends RefCounted
## Draws the house of the dollhouse view itself: the card and the roof, the bare places, the staircase, the rooms
## as RoomPictures took them, and the edges between them.

const U: UiSettings = preload("res://data/ui.tres")
const SHRINE: ShrineSettings = preload("res://data/shrine.tres")

var settings: DollhouseSettings
var shape: HouseShape
var rooms: Rooms
var pictures: RoomPictures
var shrine: Shrine
var head: Font

var _on: DollhouseView


func _init(on: DollhouseView) -> void:
	_on = on


func shell(layout: BuildingLayout) -> void:
	var house := shape.house()
	var card := house.grow(settings.slab_width / 2.0)
	var frame := card.grow(settings.frame_width)
	_on.draw_rect(Rect2(frame.position + settings.shadow_offset, frame.size), settings.shadow)
	_on.draw_rect(frame, settings.frame_dark)
	_on.draw_rect(frame.grow(-2.0), settings.frame_light)
	_on.draw_rect(card, settings.slab)
	var top := Rect2(frame.position - Vector2(settings.roof_eaves, settings.roof_height),
			Vector2(frame.size.x + settings.roof_eaves * 2.0, settings.roof_height))
	_on.draw_rect(Rect2(top.position + settings.shadow_offset * 0.5, top.size), settings.shadow)
	_on.draw_rect(top, settings.roof)
	_on.draw_line(top.position, top.position + Vector2(top.size.x, 0.0), settings.roof.lightened(0.18), 2.0)
	_on.next_floor.stand_on(_on.index, Rect2(frame.position.x, top.position.y, frame.size.x, 0.0))
	for y in layout.rows:
		var at := Vector2(frame.position.x - settings.number_radius - 8.0,
				shape.slot(Vector2i(0, y)).get_center().y)
		var wanted := y == 0 and _on.ghost != null and _on.ghost.ground == RoomKind.Ground.ON
		FloorNumber.draw(_on, at, str(y + 1), settings.number_radius, U.yellow if wanted else settings.slab, head)
	if rooms.layout_of(_on.index).cellar > 0:
		FloorNumber.draw(_on, Vector2(frame.position.x - settings.number_radius - 8.0, shape.cellar_rect().get_center().y),
				settings.cellar_mark, settings.number_radius, settings.cellar_mark_paper, head, settings.slab)


## A free place: a wall, its skirting and the floor.
func bare(cell: Vector2i) -> void:
	var r := shape.rect(cell)
	# Every second one from the other side, so they don't look like a pattern.
	if (cell.x + cell.y) % 2 == 1:
		r = Rect2(r.position, Vector2(-r.size.x, r.size.y))
	var picture := settings.bare_picture(cell)
	var whole := picture.get_size()   # drawn for a high floor: the wall loses its top
	var part := whole.x * r.size.y / absf(r.size.x)
	_on.draw_texture_rect_region(picture, r, Rect2(0.0, whole.y - part, whole.x, part))
	if not is_lit(cell):
		_on.draw_rect(shape.rect(cell), settings.first_people_pale)


## The bare places are pale, people and all, for there are many of them; not the one under
## the empty hand.
func is_lit(cell: Vector2i) -> bool:
	return cell == _on.hover and _on.ghost == null


## One flight of the staircase, a photograph like the rooms; the flight above goes back the
## other way.
func stairs(r: Rect2, level: int) -> void:
	_on.draw_rect(r, settings.stairs_wall)
	var picture := pictures.stairs(level)
	if picture == null:
		return
	if level % 2 == 1:
		r = Rect2(r.position, Vector2(-r.size.x, r.size.y))
	_on.draw_texture_rect(picture, r, false, Color(1.0, 1.0, 1.0, settings.stairs_alpha))


func room(piece: BuildingLayout.Piece) -> void:
	var cells := piece.cells()
	var picture := pictures.of_piece(piece)
	if picture:   # floor by floor, for the edges between them
		var box := RoomPictures.box_of(piece.kind)
		var high := picture.get_size().y / box.y
		for y in box.y:
			var r := shape.rect(piece.origin + Vector2i(0, y))
			r.size.x *= box.x
			var low := DraftPainter.lowered(r, Vector2(picture.get_size().x, high))
			_on.draw_texture_rect_region(picture, r, Rect2(0.0, (box.y - 1 - y + low) * high, picture.get_size().x, high * (1.0 - low)))
	if piece.kind.id == RoomPictures.SHRINE and shrine.yawns() > 0:
		_draw_yawn(piece)
	for cell in cells:
		if picture == null:
			_draw_unseen(shape.rect(cell), piece.kind.color)
		if not piece.runs():
			_on.draw_rect(shape.rect(cell), settings.closed_shade)
	for cell in cells:
		outline(cell, cells, settings.slab_width / 2.0 + settings.edge_width / 2.0, settings.edge_width,
				piece.kind.color)
	for cell in cells:
		outline(cell, cells)


## One place of a room whose picture is still being taken: sketched, so that nobody takes it for finished.
func _draw_unseen(r: Rect2, color: Color) -> void:
	_on.draw_rect(r, color.lerp(settings.slab, 0.7))
	var pencil_line := Color(color.darkened(0.35), 0.6)
	var foot := r.position.y + r.size.y * 0.86
	_on.draw_line(Vector2(r.position.x, foot), Vector2(r.end.x, foot), pencil_line, 2.0, true)
	var x := r.position.x + Ink.HATCH
	while x < r.end.x - r.size.y * 0.1:
		_on.draw_line(Vector2(x, r.end.y - 3.0), Vector2(x + r.size.y * 0.1, foot + 2.0), pencil_line, 1.5, true)
		x += Ink.HATCH * 1.6


## A yawn lies in the statue's open hand.
func _draw_yawn(piece: BuildingLayout.Piece) -> void:
	var box := RoomPictures.box_of(piece.kind)
	var r := shape.rect(piece.origin + Vector2i(0, box.y - 1)).merge(shape.rect(piece.origin + Vector2i(box.x - 1, 0)))
	var wide := r.size.x * SHRINE.yawn_in_room.z
	_on.draw_texture_rect(SHRINE.yawn, Rect2(r.position + r.size * Vector2(SHRINE.yawn_in_room.x, SHRINE.yawn_in_room.y)
			- Vector2.ONE * wide / 2.0, Vector2.ONE * wide), false)


## A line on every side of `cell` where its room ends, `inside` pixels in: the white card
## between the rooms, when nothing else is said.
func outline(cell: Vector2i, cells: Array[Vector2i], inside := 0.0, width := settings.slab_width,
		color := settings.slab) -> void:
	var r := shape.rect(cell)
	var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end,
			Vector2(r.position.x, r.end.y)]
	# Up in the house is up on the screen: the side toward +y is the top edge.
	var sides: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
	for k in 4:
		if cells.has(cell + sides[k]):
			continue
		var along := (corners[(k + 1) % 4] - corners[k]).normalized()
		var inward := along.orthogonal() * -inside
		# It stops at a corner of the room, and runs on where the room does.
		var before := 0.0 if cells.has(cell + sides[(k + 3) % 4]) else width / 2.0 - inside
		var after := 0.0 if cells.has(cell + sides[(k + 1) % 4]) else width / 2.0 - inside
		_on.draw_line(corners[k] - along * before + inward, corners[(k + 1) % 4] + along * after + inward,
				color, width)


## City Hall's tape over the room it shut.
func tapes(layout: BuildingLayout) -> void:
	for piece in layout.pieces:
		if piece.taped > 0.0 and not _on.away.has(piece):
			var places := RoomTape.cells_of(piece.kind)
			var r := shape.rect(piece.origin + places.position).merge(shape.rect(piece.origin + places.end - Vector2i.ONE))
			TapePrint.cross(_on, r, shape.bay().y * settings.tape_wide)
