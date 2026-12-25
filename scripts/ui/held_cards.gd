class_name HeldCards
extends Control
## What City Hall holds: over every closed office that keeps a kind of room from the player (or the
## Fixer's envelope, or the empty lawn of its block, Plots) stands a pin with its picture and a red foot, until the
## Fixer has opened it; how far he is fills the foot. They go up when the player is to choose a block.
## What it is and how to get it says the tag of that office (BuildingTooltip), and a click on the pin of a block that can't be won
## yet flies to the one before it. When the block is won the pin grows to a card, City Hall's tape tears and the card falls,
## while the desk's other papers step back (Rooms has the kind from then on). Once the neighbours
## have written what they want (WishCards) it is a corner of their card.

const S: UiSettings = preload("res://data/ui.tres")
const NAME_GAP := 14.0   # round a name
const LAWN := &"lawn"

@export var districts: Districts
@export var pull: Pull
@export var rooms: Rooms
@export var breaches: Breaches
@export var camera: Camera3D
@export var frame: DeskFrame
@export var petition: Petition
@export var editor: RoomEditor
@export var mission: MissionCard
@export var hand: GodHand
@export var plot_papers: PlotPapers   # has the picture of the lawn
@export var wish_cards: WishCards
@export var step_back: Array[CanvasItem]   # while a card falls

var _hung: Dictionary[int, StringName] = {}   # office index -> what its card shows: a kind of room, the envelope or the lawn
var _shown := {}     # and those on the screen: office index -> Rect2
var _in_sight: Dictionary[int, bool] = {}   # and those that would stand there if nothing more urgent did
var _falling := {}   # and those coming down: office index -> 0..1
var _timer := 0.0
var _seen := Transform3D()

@onready var _head: Font = get_theme_font(&"font", &"Heading")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	districts.layout_ready.connect(_hang)
	districts.block_changed.connect(func(block: int, _state: Districts.State) -> void: _let_go(districts.office_of(block)))
	hand.papers.append(_building_at)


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
			_clear_desk(not _falling.is_empty())
	queue_redraw()


## The office whose card is at `at`, or null: the hand on the card is the hand on the office.
func _building_at(at: Vector2) -> Node3D:
	for office: int in _shown:
		if _shown[office].has_point(at) and not _falling.has(office):
			return districts.buildings[office]
	return null


## Is the pin of `office` there to be seen, or would be if nothing else hung on its roof.
func is_up(office: int) -> bool:
	return holds(office) and mission.asks_for_block()


## The name of what hangs at `office`.
func title_at(office: int) -> String:
	return _title(_hung.get(office, &""))


## The kind of room that hangs there, or the envelope or the lawn.
func kind_at(office: int) -> StringName:
	return _hung.get(office, &"")


## Is a card coming down.
func is_falling() -> bool:
	return not _falling.is_empty()


## Where a card hangs on the screen that `r` would lie on; an empty one for none.
func under(r: Rect2) -> Rect2:
	for card: Rect2 in _shown.values():
		if card.intersects(r):
			return card
	return Rect2()


## Where the card of building `office` hangs on the screen; an empty one when it can't be seen.
func rect_of(office: int) -> Rect2:
	return _shown.get(office, Rect2())


## Is the hand on the card of office `building`.
func is_on_card(building: Node3D) -> bool:
	return rect_of(districts.index_of(building)).has_point(get_local_mouse_position())


## The card falling is the prize: nothing lies over it.
func _clear_desk(on: bool) -> void:
	for paper in step_back:
		QuietDesk.set_solid(paper, 0.0 if on else 1.0)


func _hang() -> void:
	for office in districts.keys:
		if districts.held_at(office) != &"":
			_hung[office] = districts.held_at(office)
		elif districts.has_plot(districts.block_of(office)):
			_hung[office] = LAWN


func _is_held(office: int) -> bool:
	return districts.held_at(office) != &"" or _hung[office] == LAWN and not districts.was_won(districts.block_of(office))


## The kind of room `what` is, or null for the envelope and the lawn.
func _kind(what: StringName) -> RoomKind:
	return rooms.settings.kind(what)


func _title(what: StringName) -> String:
	if what == LAWN:
		return S.held_lawn
	return _kind(what).title if _kind(what) else S.held_envelope


## How many bays and floors the picture of `what` covers; no room as many as one place.
func _box_of(what: StringName) -> Vector2i:
	return RoomPictures.box_of(_kind(what)) if _kind(what) else Vector2i.ONE


## The card of `office` comes down, if there is one.
func _let_go(office: int) -> void:
	if not _hung.has(office) or _falling.has(office):
		return
	if FloatingNote.quiet or not _in_sight.has(office):   # a city filed after that, or out of sight
		_hung.erase(office)
		queue_redraw()
	else:
		_falling[office] = 0.0
		_clear_desk(true)


func _draw() -> void:
	_seen = camera.global_transform
	_shown.clear()
	_in_sight.clear()
	frame.posts.begin(RoofPosts.Rank.HOLDS)
	if not mission.asks_for_block() or mission.shrine.is_news and mission.shrine.is_here():   # that house first
		return
	for office: int in _falling:
		var edge := edge_of(districts.buildings[office])
		if not edge.is_empty():
			_in_sight[office] = true
			_shown[office] = _card_at(edge, office)
			_draw_card(_shown[office], office, _falling[office])
	for office in _hung:
		var building := districts.buildings[office]
		if _falling.has(office) or not _is_held(office):   # a city that was filed after that
			continue
		var top := building.global_position + Vector3.UP * BuildingBox.size_of(building).y / 2.0
		if breaches.has_fixer(building) or frame.is_quiet(building) or EdgeLabel.is_out(camera, top):   # these say more
			continue
		var roof := camera.unproject_position(top)
		var r := frame.posts.at(building, RoofPosts.Rank.HOLDS, frame.open.pin(roof), roof)
		if r.end.y > roof.y and r.position.y <= frame.top_over(r):   # far off, up under the strip
			continue
		if frame.is_high and not pull.can_choose() or frame.is_crowded(r):   # from high up they are for choosing a block
			continue
		if frame.is_covered(r, building) or plot_papers.covers(r) or frame.is_on_paper(r):
			continue
		_in_sight[office] = true
		if frame.bars.is_over(building) or wish_cards.speaks_for(districts.block_of(office)):   # these come first
			continue
		_shown[office] = r
		frame.posts.hang(building, RoofPosts.Rank.HOLDS, r)
		var foot := frame.posts.foot_of(building, RoofPosts.Rank.HOLDS, roof)
		if frame.outline.paper().has_point(foot):   # behind the words that lie over that roof
			foot.y = minf(foot.y, maxf(r.end.y, frame.outline.paper().position.y))
		_draw_pin(r, foot, building, office)


## Its picture alone, on a foot of City Hall's red, which fills as the Fixer opens the office.
func _draw_pin(r: Rect2, roof: Vector2, building: Node3D, office: int) -> void:
	Ink.stick(self, r, roof)
	if frame.open.is_at(building) or r.has_point(get_local_mouse_position()):
		draw_rect(r.grow(4.0), S.yellow)
	r = Ink.button(self, r, S.note_paper.lightened(0.5), r.has_point(get_local_mouse_position()))
	draw_held(self, office, Rect2(r.position + Vector2.ONE * 3.0, r.size - Vector2(6.0, 6.0 + S.pin_foot)))
	var foot := Rect2(r.position.x, r.end.y - S.pin_foot, r.size.x, S.pin_foot)
	if not districts.is_key_open(office):
		draw_bound(self, Rect2(r.position, r.size - Vector2(0.0, S.pin_foot)))
	draw_rect(foot, S.red)
	if districts.is_key_open(office) or breaches.bar_of(building) > 0.0:
		foot.size.x *= 1.0 if districts.is_key_open(office) else breaches.bar_of(building)
		draw_rect(foot, S.ink)
	draw_rect(r, S.ink, false, 2.0)


## The edge of the roof over the wall that faces the camera most: its middle, and how far on
## the screen it is to either end; or the line so many metres `down` that wall. Empty when it
## can't be seen.
func edge_of(building: Node3D, down := 0.0) -> PackedVector2Array:
	var half := BuildingBox.size_of(building) / 2.0
	var to_camera := (camera.global_position - building.global_position) * building.global_basis
	var side := Vector3(0.0, 0.0, signf(to_camera.z) * half.z)
	var along := Vector3(half.x, 0.0, 0.0)
	if absf(to_camera.x) / half.x > absf(to_camera.z) / half.z:
		side = Vector3(signf(to_camera.x) * half.x, 0.0, 0.0)
		along = Vector3(0.0, 0.0, half.z)
	var out := PackedVector2Array()
	for way: float in [0.0, -1.0, 1.0]:
		var p := building.global_transform * (side + along * way + Vector3.UP * (half.y - down))
		if camera.is_position_behind(p):
			return PackedVector2Array()
		out.append(camera.unproject_position(p))
	return out


func _card_at(edge: PackedVector2Array, office: int) -> Rect2:
	var what := _hung[office]
	var wide := clampf(absf(edge[2].x - edge[1].x) * S.held_share, _least_width(what), S.held_most)
	var picture := _picture_size(what, wide)
	var tall := picture.y + S.held_edge * 2.0
	if _corner_of(_kind(what)).x < 0:
		tall += S.held_line_tall
	return Rect2(edge[0] + Vector2(-wide / 2.0, S.held_string), Vector2(wide, tall))


func _picture_size(what: StringName, wide: float) -> Vector2:
	var box := Vector2(_box_of(what))
	var across := wide - S.held_edge * 2.0
	return Vector2(across, across * box.y / box.x * rooms.settings.floor_height / rooms.settings.bay_width)


## Room for the first word of its name, in the empty corner of its picture if it has one.
func _least_width(what: StringName) -> float:
	var word := _head.get_string_size(_title(what).get_slice(" ", 0), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x
	var places := _box_of(what).x if _corner_of(_kind(what)).x >= 0 else 1
	return maxf(S.held_least, (word + NAME_GAP) * places + S.held_edge * 2.0)


## A place in the box round `kind` that is none of its own, from the top left; (-1, -1) for none.
static func _corner_of(kind: RoomKind) -> Vector2i:
	if kind == null:
		return Vector2i(-1, -1)
	var box := RoomPictures.box_of(kind)
	for y in box.y:
		for x in box.x:
			if not kind.cells.has(Vector2i(x, box.y - 1 - y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## The card on its way down.
func _draw_card(r: Rect2, office: int, fallen: float) -> void:
	var what := _hung[office]
	var kind := _kind(what)
	var drop := Vector2(0.0, S.held_drop * fallen * fallen)
	var turn := deg_to_rad(S.held_turn) * fallen
	var clear := Color(1.0, 1.0, 1.0, 1.0 - smoothstep(0.6, 1.0, fallen))
	draw_set_transform(r.get_center() + drop, turn)
	var card := Rect2(-r.size / 2.0, r.size)
	Ink.paper(self, card, S.note_paper * clear, S.ink * clear)
	var inner := Rect2(card.position + Vector2.ONE * S.held_edge, _picture_size(what, r.size.x))
	var box := Vector2(_box_of(what))
	_draw_what(self, what, inner, clear)
	var y := inner.end.y
	var corner := _corner_of(kind)
	if corner.x >= 0:
		var place := inner.size / box
		_write_name(_title(what).replace(" ", "\n"), Rect2(inner.position + Vector2(corner) * place, place), clear)
	else:
		_write_name(_title(what), Rect2(card.position.x, y, card.size.x, S.held_line_tall), clear)
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:   # City Hall's tape comes off to all sides
		var arm := card.size / 2.0 * way.abs() + Vector2.ONE * S.held_over * way.abs() + way.orthogonal().abs() * S.bound_tape
		var strip := Rect2(card.get_center() + way * card.size / 4.0 - arm / 2.0, arm)
		strip.position += way * S.held_tear * fallen
		draw_rect(strip, Color(S.red, 1.0 - fallen))
	draw_set_transform(Vector2.ZERO)


## What office `office` holds, as large as fits over `room` on any paper `on`.
func draw_held(on: CanvasItem, office: int, room: Rect2) -> void:
	var what := _hung[office]
	var shape := _picture_size(what, room.size.x)
	shape *= minf(1.0, room.size.y / shape.y)
	_draw_what(on, what, room if what == LAWN else Rect2(room.get_center() - shape / 2.0, shape), Color.WHITE)


## Does `office` hold something still.
func holds(office: int) -> bool:
	return _hung.has(office) and not _falling.has(office) and _is_held(office)


func _draw_what(on: CanvasItem, what: StringName, r: Rect2, clear: Color) -> void:
	var kind := _kind(what)
	if what == LAWN:
		plot_papers.draw_picture(on, r, null, PlotPictures.ALL, clear)
	elif kind == null:
		_draw_envelope(on, r, clear)
	else:
		draw_room(on, kind, r, clear)


## The photograph of a room of `kind` over `r`, or its shape while that is being taken.
func draw_room(on: CanvasItem, kind: RoomKind, r: Rect2, clear := Color.WHITE) -> void:
	var picture := editor.picture_of(kind)
	if picture:
		on.draw_texture_rect(picture, r, false, clear)
		return
	var box := Vector2(RoomPictures.box_of(kind))
	var place := r.size / box
	for cell in kind.cells:
		on.draw_rect(Rect2(r.position + Vector2(cell.x, box.y - 1.0 - cell.y) * place, place), kind.color * clear)


## A fat brown envelope, shut, over `room`.
func _draw_envelope(on: CanvasItem, room: Rect2, clear: Color) -> void:
	on.draw_rect(room, S.house_empty * clear)
	var r := room.grow_individual(-room.size.x * 0.14, -room.size.y * 0.2, -room.size.x * 0.14, -room.size.y * 0.2)
	on.draw_rect(r, S.envelope_paper * clear)
	var tip := r.get_center() + Vector2(0.0, r.size.y * 0.12)
	on.draw_colored_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), tip]),
			S.envelope_paper.darkened(0.12) * clear)
	on.draw_polyline(PackedVector2Array([r.position, tip, Vector2(r.end.x, r.position.y)]), S.ink * clear, 2.0, true)
	on.draw_rect(r, S.ink * clear, false, 2.0)


## City Hall has it: its red tape crosswise round `room` of any paper `on`, and its dark seal where the two cross.
static func draw_bound(on: CanvasItem, room: Rect2) -> void:
	var middle := room.get_center()
	var wide := minf(S.bound_tape, room.size.y * 0.2)
	on.draw_rect(Rect2(room.position.x - 1.0, middle.y - wide / 2.0, room.size.x + 2.0, wide), S.red)
	on.draw_rect(Rect2(middle.x - wide / 2.0, room.position.y - 1.0, wide, room.size.y + 2.0), S.red)
	var seal := minf(S.bound_seal, room.size.y * 0.24)
	on.draw_circle(middle, seal, S.seal_color, true, -1.0, true)
	on.draw_circle(middle, seal, S.ink, false, 1.5, true)
	var hall := seal * 0.62   # a gable on three columns
	on.draw_colored_polygon(PackedVector2Array([middle + Vector2(-hall, -hall * 0.25), middle + Vector2(0.0, -hall * 0.95),
			middle + Vector2(hall, -hall * 0.25)]), S.note_paper)
	for k: float in [-0.65, 0.0, 0.65]:
		on.draw_rect(Rect2(middle + Vector2((k - 0.14) * hall, -hall * 0.15), Vector2(0.28, 0.75) * hall), S.note_paper)
	on.draw_rect(Rect2(middle + Vector2(-hall, hall * 0.65), Vector2(2.0, 0.25) * hall), S.note_paper)


## Its first word alone where there is no room for more.
func _write_name(text: String, room: Rect2, clear: Color) -> void:
	var lines := text.split("\n")
	for line in lines:
		if _head.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x > room.size.x - NAME_GAP:
			lines = PackedStringArray([text.replace("\n", " ").get_slice(" ", 0)])
			break
	var px := S.held_name_font
	for line in lines:
		while px > 16 and _head.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x > room.size.x - NAME_GAP:
			px -= 1
	var y := room.get_center().y - lines.size() * px * 0.5 + px * 0.82
	for line in lines:
		_centred(_head, line, Vector2(room.get_center().x, y), px, S.ink * clear)
		y += px


func _centred(font: Font, text: String, at: Vector2, px: int, color: Color) -> void:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
	draw_string(font, at - Vector2(wide / 2.0, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, color)
