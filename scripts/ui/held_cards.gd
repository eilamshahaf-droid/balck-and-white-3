class_name HeldCards
extends Control
## What City Hall holds: under the name of every closed office that keeps a kind of room from
## the player hangs its picture, with a strip of City Hall's printed red tape across it. Far
## away only the picture and the tape are left. When the block is won the tape tears and the
## card falls (Rooms has the kind from then on).

const S: UiSettings = preload("res://data/ui.tres")

@export var districts: Districts
@export var rooms: Rooms
@export var breaches: Breaches
@export var camera: Camera3D
@export var frame: DeskFrame
@export var petition: Petition
@export var editor: RoomEditor

var _hung := {}      # office index -> the RoomKind on its card
var _falling := {}   # and those coming down: office index -> 0..1
var _timer := 0.0
var _seen := Transform3D()

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _print: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	districts.layout_ready.connect(_hang)
	districts.block_changed.connect(_on_block_changed)


func _process(delta: float) -> void:
	_timer -= delta
	if _hung.is_empty() or _timer > 0.0 and camera.global_transform == _seen and _falling.is_empty():
		return
	_timer = S.refresh
	for office: int in _falling.keys():
		_falling[office] += delta / S.held_falls
		if _falling[office] >= 1.0:
			_falling.erase(office)
			_hung.erase(office)
	queue_redraw()


## What hangs at `office` now, or null.
func kind_at(office: int) -> RoomKind:
	return _hung.get(office) if not _falling.has(office) else null


func _hang() -> void:
	for office in districts.keys:
		if districts.held_at(office) != &"":
			_hung[office] = rooms.settings.kind(districts.held_at(office))


func _on_block_changed(block: int, _state: Districts.State) -> void:
	var office := districts.office_of(block)
	if not _hung.has(office) or _falling.has(office):
		return
	if FloatingNote.quiet:   # a city filed after that
		_hung.erase(office)
		queue_redraw()
	else:
		_falling[office] = 0.0


func _draw() -> void:
	_seen = camera.global_transform
	for office: int in _hung:
		var building := districts.buildings[office]
		if breaches.has_fixer(building):   # the pink card over it says more
			continue
		var edge := _edge_of(building)
		if edge.is_empty():
			continue
		var r := _card_at(edge, _hung[office])
		if not get_rect().intersects(r) or not _falling.has(office) and (frame.is_covered(r, null)
				or petition.visible and petition.get_rect().intersects(r)):
			continue
		_draw_card(r, edge, _hung[office], _falling.get(office, 0.0))


## The edge of the roof over the wall that faces the camera most: its middle, and how far on
## the screen it is to either end. Empty when it can't be seen.
func _edge_of(building: Node3D) -> PackedVector2Array:
	var half := BuildingBox.size_of(building) / 2.0
	var to_camera := (camera.global_position - building.global_position) * building.global_basis
	var side := Vector3(0.0, 0.0, signf(to_camera.z) * half.z)
	var along := Vector3(half.x, 0.0, 0.0)
	if absf(to_camera.x) / half.x > absf(to_camera.z) / half.z:
		side = Vector3(signf(to_camera.x) * half.x, 0.0, 0.0)
		along = Vector3(0.0, 0.0, half.z)
	var out := PackedVector2Array()
	for way: float in [0.0, -1.0, 1.0]:
		var p := building.global_transform * (side + along * way + Vector3.UP * half.y)
		if camera.is_position_behind(p):
			return PackedVector2Array()
		out.append(camera.unproject_position(p))
	return out


func _card_at(edge: PackedVector2Array, kind: RoomKind) -> Rect2:
	var wide := clampf(absf(edge[2].x - edge[1].x) * S.held_share, S.held_least, S.held_most)
	var picture := _picture_size(kind, wide)
	var tall := picture.y + S.held_edge * 2.0 + _tape_height(wide)
	if wide >= S.held_words_from:
		tall += S.held_line_tall * (1.0 if _corner_of(kind).x >= 0 else 2.0)
	return Rect2(edge[0] + Vector2(-wide / 2.0, S.held_string), Vector2(wide, tall))


func _picture_size(kind: RoomKind, wide: float) -> Vector2:
	var box := Vector2(RoomPictures.box_of(kind))
	var across := wide - S.held_edge * 2.0
	return Vector2(across, across * box.y / box.x * rooms.settings.floor_height / rooms.settings.bay_width)


static func _tape_height(wide: float) -> float:
	return S.held_tape if wide >= S.held_words_from else S.held_tape_small


## A place in the box round `kind` that is none of its own, from the top left; (-1, -1) for none.
static func _corner_of(kind: RoomKind) -> Vector2i:
	var box := RoomPictures.box_of(kind)
	for y in box.y:
		for x in box.x:
			if not kind.cells.has(Vector2i(x, box.y - 1 - y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _draw_card(r: Rect2, edge: PackedVector2Array, kind: RoomKind, fallen: float) -> void:
	var words := r.size.x >= S.held_words_from
	var drop := Vector2(0.0, S.held_drop * fallen * fallen)
	var turn := deg_to_rad(S.held_turn) * fallen
	if fallen == 0.0:
		for side: float in [0.25, 0.75]:
			var foot := Vector2(r.position.x + r.size.x * side, r.position.y)
			draw_line(Vector2(foot.x, edge[1].lerp(edge[2], 0.5 + (side - 0.5) * 0.5).y), foot, S.string_color, 2.0, true)
	var clear := Color(1.0, 1.0, 1.0, 1.0 - smoothstep(0.6, 1.0, fallen))
	draw_set_transform(r.get_center() + drop, turn)
	var card := Rect2(-r.size / 2.0, r.size)
	Ink.paper(self, card, S.note_paper * clear, S.ink * clear)
	var inner := Rect2(card.position + Vector2.ONE * S.held_edge, _picture_size(kind, r.size.x))
	var box := Vector2(RoomPictures.box_of(kind))
	var picture := editor.picture_of(kind)
	if picture:
		draw_texture_rect(picture, inner, false, clear)
	else:
		for cell in kind.cells:
			var place := inner.size / box
			draw_rect(Rect2(inner.position + Vector2(cell.x, box.y - 1.0 - cell.y) * place, place), kind.color * clear)
	var y := inner.end.y
	if words:
		var corner := _corner_of(kind)
		if corner.x >= 0:
			var place := inner.size / box
			_write_name(kind.title.replace(" ", "\n"), Rect2(inner.position + Vector2(corner) * place, place), clear)
		else:
			_write_name(kind.title, Rect2(card.position.x, y, card.size.x, S.held_line_tall), clear)
			y += S.held_line_tall
		_centred(_body, S.held_how, Vector2(0.0, card.end.y - 9.0), 16, S.ink * clear)
	_draw_tape(y + _tape_height(r.size.x) / 2.0 - 2.0, r.size.x, words, fallen)
	draw_set_transform(Vector2.ZERO)


## City Hall's tape at `y`, printed, straight and flat; torn in two once the card falls.
func _draw_tape(y: float, wide: float, words: bool, fallen: float) -> void:
	var tall := _tape_height(wide)
	var reach := wide / 2.0 + S.held_over
	if fallen > 0.0:
		for side: float in [-1.0, 1.0]:
			var half := Rect2(0.0 if side > 0.0 else -reach, y - tall / 2.0, reach, tall)
			half.position += Vector2(side * S.held_tear, -S.held_tear * 0.5) * fallen
			draw_rect(half, Color(S.red, 1.0 - fallen))
		return
	var tape := Rect2(-reach, y - tall / 2.0, reach * 2.0, tall)
	draw_rect(Rect2(tape.position + Vector2(1.0, 3.0), tape.size), S.paper_shadow)
	draw_rect(tape, S.red)
	var text := S.held_tape_words if words else S.held_tape_word
	var px := S.held_tape_font if words else S.held_tape_font_small
	while _print.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x > tape.size.x - 8.0:
		px -= 1
	_centred(_print, text, Vector2(0.0, y + px * 0.34), px, S.note_paper)


func _write_name(text: String, room: Rect2, clear: Color) -> void:
	var lines := text.split("\n")
	var px := S.held_name_font
	for line in lines:
		while px > 16 and _head.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x > room.size.x - 20.0:
			px -= 1
	var y := room.get_center().y - lines.size() * px * 0.5 + px * 0.82
	for line in lines:
		_centred(_head, line, Vector2(room.get_center().x, y), px, S.ink * clear)
		y += px


func _centred(font: Font, text: String, at: Vector2, px: int, color: Color) -> void:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
	draw_string(font, at - Vector2(wide / 2.0, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, color)
