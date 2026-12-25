class_name WishCards
extends Control
## What the neighbours of every closed block want (Wishes), on a card of their own over its office:
## white and written by hand, the picture of the thing, what it takes from here, the houses that
## sign anyway and those that wait, and at its corner what City Hall holds there. That is the open paper of the
## office (OpenPaper), beside it with who asks and why; a click on it opens the petition. Until then only the picture stands
## on the roof as a pin, with a tick once they have it. The pins pop up one after another when the wishes are
## written; one whose office is out of sight waits at the edge until it was seen. The rooms on them are photographed first,
## while the banner still hangs.

const S: UiSettings = preload("res://data/ui.tres")
const TEXT := 16

@export var wishes: Wishes
@export var help: WishHelp
@export var districts: Districts
@export var pull: Pull
@export var breaches: Breaches
@export var plots: Plots
@export var held: HeldCards
@export var plot_papers: PlotPapers
@export var petition: Petition
@export var party: BlockParty
@export var economy: Economy
@export var camera: Camera3D
@export var hand: GodHand
@export var frame: DeskFrame

var _age := INF                          # seconds since the first card came; below 0 none has
var _unseen: Array[int] = []             # blocks whose card was not on the screen yet
var _tag := Rect2()    # where the yellow one with its name lies, beside the open card or on top of it,
var _tag_words := PackedStringArray()
var _shown: Dictionary[int, Rect2] = {}  # block -> where its card lies, without its corner
var _nods := -1                          # the block whose card nods,
var _nod_left := 0.0                     # and how long it still does
var _timer := 0.0
var _seen := Transform3D()
var _hot := -1
var _blank := true

@onready var _pen: Font = get_theme_font(&"font", &"Handwriting")
@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wishes.written.connect(func() -> void:
		_age = -1.0
		_unseen.assign(wishes.all.keys())
		_ask_for_pictures())
	wishes.granted.connect(func(_block: int) -> void: _timer = 0.0)
	frame.turned.connect(func() -> void: _timer = 0.0)
	hand.papers.append(func(at: Vector2) -> Node3D:
		var block := block_at(at)
		return _office(block) if block >= 0 else null)


func _process(delta: float) -> void:
	if wishes.all.is_empty() and _blank:
		return
	if _age >= 0.0:
		_age += delta
	elif not party.is_on() and economy.in_city and not held.editor.is_picturing():   # the banner first
		_age = 0.0
	var hot := _under_hand()
	_timer -= delta
	_nod_left = maxf(_nod_left - delta, 0.0)
	if _timer > 0.0 and _nod_left <= 0.0 and hot == _hot and camera.global_transform == _seen and _age > _all_up():
		return
	_timer = S.refresh
	_hot = hot
	queue_redraw()


## Seconds until the last of them has popped up.
func _all_up() -> float:
	return wishes.all.size() * S.wish_step + S.wish_pop


## Have every room that will be on a card or a petition photographed.
func _ask_for_pictures() -> void:
	for block in wishes.all:
		for id: StringName in [wishes.of(block).kind.room, held.kind_at(districts.office_of(block))]:
			if held.rooms.settings.kind(id):
				held.editor.picture_of(held.rooms.settings.kind(id))


## The card of `block` nods a few times: here is somebody who would sign.
func nod(block: int) -> void:
	_nods = block
	_nod_left = S.wish_nods.y
	_timer = 0.0


## Does a card say how `block` stands: then nothing else over its office does.
func speaks_for(block: int) -> bool:
	return _age >= 0.0 and wishes.of(block) != null


## The block whose card is at `at`, or -1.
func block_at(at: Vector2) -> int:
	for block in _shown:
		if _shown[block].has_point(at):
			return block
	return -1


## Does a card lie over `building`'s roof.
func is_over(building: Node3D) -> bool:
	return _shown.keys().any(func(block: int) -> bool: return _office(block) == building)


## The picture of what `kind` asks for, over `r` on any paper `on`.
func draw_picture(on: CanvasItem, r: Rect2, kind: WishKind) -> void:
	if kind.picture:
		_draw_cut(on, r, kind.picture)
		return
	match kind.sort:
		WishKind.Sort.ROOMS:
			on.draw_rect(r, S.note_paper)
			_draw_rooms(on, r, held.rooms.settings.kind(kind.room), kind.count)
		WishKind.Sort.LAWN:
			plot_papers.draw_picture(on, r, plots.settings.kinds[0], PlotPictures.ALL)   # the empty one is a prize
		WishKind.Sort.FULL_HOUSE:
			_draw_cut(on, r, S.wish_full_picture)
		WishKind.Sort.WORD:
			_draw_cut(on, r, S.wish_word_picture)


## A big blue tick over `r`: they have it.
static func draw_tick(on: CanvasItem, r: Rect2) -> void:
	var line := PackedVector2Array([r.position + r.size * Vector2(0.28, 0.52), r.position + r.size * Vector2(0.45, 0.8),
			r.position + r.size * Vector2(0.75, 0.2)])
	on.draw_polyline(line, S.note_paper, r.size.y * 0.2, true)
	on.draw_polyline(line, S.blue, r.size.y * 0.12, true)


func _office(block: int) -> Node3D:
	return districts.buildings[districts.office_of(block)]


## The block whose card, or one of whose houses, is under the hand, or whose card that opened; or -1.
func _under_hand() -> int:
	if frame.is_taken() or not economy.in_city:
		return -1
	var block := block_at(get_local_mouse_position())
	if block < 0 and hand.pointed_part and districts.index_of(hand.pointed_part) >= 0:
		block = districts.block_of(districts.index_of(hand.pointed_part))
	if frame.open.by_hand and frame.open.is_at(frame.open.building) and districts.is_key(districts.index_of(frame.open.building)):
		block = districts.block_of(districts.index_of(frame.open.building))
	return block


# --- Where they lie ---

func _draw() -> void:
	_seen = camera.global_transform
	_blank = wishes.all.is_empty()
	_shown.clear()
	frame.posts.begin(RoofPosts.Rank.WISH)
	if _age < 0.0:
		return
	var k := 0
	for block in _near_first():
		var pop := clampf((_age - k * S.wish_step) / S.wish_pop, 0.0, 1.0)
		k += 1
		if pop > 0.0:
			_lay(block, pop)
	for block in _shown:   # no string over a card
		_draw_string(block)
	for block in _shown:   # the one under the hand over all others
		if block != _hot:
			_draw_card(block)
	if _shown.has(_hot):
		_draw_card(_hot)
		if _is_card(_hot):
			_draw_tag(_hot)
	draw_set_transform(Vector2.ZERO)


## The blocks with a wish; the nearest to the camera hang where they belong, the others make way.
func _near_first() -> Array[int]:
	var blocks: Array[int] = wishes.all.keys()
	var eye := camera.global_position
	blocks.sort_custom(func(a: int, b: int) -> bool:
		return _office(a).global_position.distance_squared_to(eye) < _office(b).global_position.distance_squared_to(eye))
	return blocks


func _lay(block: int, pop: float) -> void:
	var office := _office(block)
	if breaches.has_fixer(office) or frame.is_quiet(office) or frame.bars.is_over(office) or held.is_falling():
		return
	var top := office.global_position + Vector3.UP * BuildingBox.size_of(office).y / 2.0
	var r := Rect2()
	if EdgeLabel.is_out(camera, top):
		if not _unseen.has(block) or frame.is_open():
			return
		r = _clear(EdgeLabel.place(camera, frame, S.wish_small + Vector2(S.edge_arrow * 3.0, 0.0), top))
	else:
		_unseen.erase(block)
		if _is_card(block):
			_lay_card(block, office)
			return
		var roof := camera.unproject_position(top)
		r = frame.posts.at(office, RoofPosts.Rank.WISH, _clear(frame.open.pin(roof, S.wish_small)), roof)
	if frame.is_covered(r, null) or frame.is_on_paper(r) or _age > _all_up() and (frame.is_high and not pull.can_choose() or frame.is_crowded(r)):
		return
	if not EdgeLabel.is_out(camera, top):
		frame.posts.hang(office, RoofPosts.Rank.WISH, r)
	_shown[block] = Rect2(r.get_center() - r.size * pop / 2.0, r.size * pop)


## Is the paper of its office open: the whole card.
func _is_card(block: int) -> bool:
	return frame.open.is_at(_office(block)) and frame.open.by_hand and not breaches.has_fixer(_office(block))


## The card, what sticks out of its corner and its tag, beside the office: next to each other, or the tag on top.
func _lay_card(block: int, office: Node3D) -> void:
	var out := Vector2(S.wish_prize.x + S.wish_prize_at.x, -S.wish_prize_at.y) if held.holds(districts.office_of(block)) else Vector2.ZERO
	var card := S.wish_card + out
	_find_words(block)
	var tag := _tag_room(block)
	var side_by_side := Vector2(card.x + S.wish_gap + tag.x, maxf(card.y, tag.y))
	var on_top := Vector2(maxf(card.x, tag.x), tag.y + S.wish_gap + card.y)
	var whole := frame.open.place(office, side_by_side, on_top)
	var at := whole.position
	if whole.size.is_equal_approx(on_top):
		_tag = Rect2(at + Vector2((whole.size.x - tag.x) / 2.0, 0.0), tag)
		at += Vector2((whole.size.x - card.x) / 2.0, tag.y + S.wish_gap)
	else:   # the card is the one next to the office
		var is_left := frame.open.marks.bounds_of(office).get_center().x > whole.get_center().x
		_tag = Rect2(Vector2(at.x if is_left else at.x + card.x + S.wish_gap, at.y + (whole.size.y - tag.y) / 2.0), tag)
		at += Vector2(tag.x + S.wish_gap if is_left else 0.0, (whole.size.y - card.y) / 2.0)
	_shown[block] = Rect2(at + Vector2(0.0, out.y), S.wish_card)


func _size_of(block: int) -> Vector2:
	return S.wish_card if _is_card(block) else S.wish_small


func _inside(r: Rect2) -> Rect2:
	r.position.y = maxf(r.position.y, frame.top_over(r))
	r.position.x = clampf(r.position.x, S.frame_edge, frame.forms.clear_to(r.position.y, r.end.y) - S.frame_edge - r.size.x)
	return r


## Card `r` moved the shortest way off those that lie there already and the signs on lawns.
func _clear(r: Rect2) -> Rect2:
	if not _hits(r):
		return r
	var best := r
	var least := INF
	for other in _shown.values() + plot_papers.sign_rects() + [frame.outline.clear]:
		var o := _with_corner(other)
		var own := _with_corner(r)
		var over := r.position.y - own.position.y
		for at: Vector2 in [Vector2(o.position.x - S.wish_gap - own.size.x, r.position.y), Vector2(o.end.x + S.wish_gap, r.position.y),
				Vector2(r.position.x, o.position.y - S.wish_gap - r.size.y), Vector2(r.position.x, o.end.y + S.wish_gap + over)]:
			var there := _inside(Rect2(at, r.size))
			var far := there.position.distance_squared_to(r.position)
			if far < least and not _hits(there):
				least = far
				best = there
	return best


func _hits(r: Rect2) -> bool:
	return plot_papers.covers(_with_corner(r)) or frame.outline.is_on(_with_corner(r)) or _shown.values().any(
			func(other: Rect2) -> bool: return _with_corner(other).intersects(_with_corner(r)))


## Card `r` with the picture that sticks out of its corner.
func _with_corner(r: Rect2) -> Rect2:
	return r if r.size.x < S.wish_card.x else r.merge(Rect2(_corner_of(r), S.wish_prize))


func _corner_of(r: Rect2) -> Vector2:
	return Vector2(r.end.x, r.position.y) + S.wish_prize_at


# --- What they say ---

func _draw_string(block: int) -> void:
	var office := _office(block)
	var top := office.global_position + Vector3.UP * BuildingBox.size_of(office).y / 2.0
	if not _is_card(block) and not EdgeLabel.is_out(camera, top):
		_draw_tail(_shown[block], frame.posts.foot_of(office, RoofPosts.Rank.WISH, camera.unproject_position(top)))


## What neighbours want is said, not hung up: the card `r` is a bubble with its tail toward `foot`.
func _draw_tail(r: Rect2, foot: Vector2) -> void:
	var from := Vector2(clampf(foot.x, r.position.x + S.wish_tail, r.end.x - S.wish_tail), r.end.y - 2.0)
	if foot.y < r.position.y:
		from.y = r.position.y + 2.0
	var tail := PackedVector2Array([from - Vector2(S.wish_tail * 0.4, 0.0), from + (foot - from).limit_length(S.wish_tail_long),
			from + Vector2(S.wish_tail * 0.4, 0.0)])
	draw_colored_polygon(tail, S.note_paper.lightened(0.5))
	draw_polyline(tail, S.ink, 2.5, true)


func _draw_card(block: int) -> void:
	var r := _shown[block]
	var office := _office(block)
	var top := office.global_position + Vector3.UP * BuildingBox.size_of(office).y / 2.0
	var far := EdgeLabel.is_out(camera, top)
	var whole := S.wish_small + Vector2(S.edge_arrow * 3.0, 0.0) if far else _size_of(block)
	# While it pops up it is drawn small as a whole.
	var down := 0.0
	if _is_card(block):
		draw_set_transform(Vector2.ZERO)
		frame.open.draw_tip(self, r, office, S.yellow)
	if block == _nods and _nod_left > 0.0:
		down = absf(sin(_nod_left / S.wish_nods.y * PI * S.wish_nods.z)) * S.wish_nods.x
	draw_set_transform(r.position + Vector2(0.0, down), 0.0, Vector2.ONE * r.size.x / whole.x)
	var card := Rect2(Vector2.ZERO, whole)
	var wish := wishes.of(block)
	card = Ink.button(self, card, S.yellow if block == _hot else S.note_paper.lightened(0.5), block == _hot)
	if whole != S.wish_card:
		var alone := Rect2(Vector2.ONE * 5.0, S.wish_small - Vector2.ONE * 10.0)
		draw_picture(self, alone, wish.kind)
		if wish.is_true:
			draw_tick(self, alone)
		if far:
			EdgeLabel.draw_arrow(self, camera, Vector2(whole.x - S.edge_arrow * 1.7, whole.y / 2.0), top, S.ink)
		return
	var picture := Rect2(S.wish_edge, S.wish_edge, whole.x - S.wish_edge * 2.0, S.wish_picture)
	draw_picture(self, picture, wish.kind)
	if wish.is_true:
		draw_tick(self, picture)
	else:
		_draw_price(help.price(block), picture.end + Vector2(3.0, -4.0))
	var px := S.wish_name_font
	var title := wish.kind.title if wish.is_true else wishes.says(block).title
	while _pen.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x > whole.x - 10.0:
		px -= 1
	draw_string(_pen, Vector2(0.0, picture.end.y + 27.0), title, HORIZONTAL_ALIGNMENT_CENTER, whole.x, px, S.blue)
	_draw_houses(block, Vector2(whole.x / 2.0, whole.y - S.wish_house.y - 8.0))
	if held.holds(districts.office_of(block)):
		_draw_prize(districts.office_of(block), r.size.x / whole.x)


## What it takes, with its lower right corner at `foot`.
func _draw_price(words: String, foot: Vector2) -> void:
	var wide := IconText.width(words, _number, TEXT) + 14.0
	var r := Rect2(foot - Vector2(wide, 25.0), Vector2(wide, 25.0))
	draw_rect(r, S.note_paper.lightened(0.5))
	draw_rect(r, S.ink, false, 1.5)
	IconText.draw(self, r.position + Vector2(7.0, 18.0), words, _number, TEXT, S.ink)


## A small house for every house of `block`: full once it has signed, pale while it will sign
## anyway, dashed while it waits for the wish.
func _draw_houses(block: int, top: Vector2) -> void:
	var n := districts.block_members(block).size()
	var joined := districts.joined_in(block)
	# Many make themselves small, so that the card keeps an edge.
	var part := minf((S.wish_card.x - S.wish_houses_edge * 2.0) / (n * (S.wish_house.x + 4.0) - 4.0), 1.0)
	var step := (S.wish_house.x + 4.0) * part
	var s := S.wish_house * part
	for k in n:
		var at := top + Vector2((k - n / 2.0) * step + 2.0 * part, S.wish_house.y - s.y)
		var shape := PackedVector2Array([at + Vector2(0.0, s.y), at + Vector2(0.0, s.y * 0.35), at + Vector2(s.x / 2.0, 0.0),
				at + Vector2(s.x, s.y * 0.35), at + s])
		var waits := k >= maxi(joined, wishes.anyway(block)) and not wishes.of(block).is_true
		if not waits:
			draw_colored_polygon(shape, S.freedom if k < joined else S.wish_signs)
		shape.append(shape[0])
		if waits:
			for side in shape.size() - 1:
				draw_dashed_line(shape[side], shape[side + 1], S.ink, 1.5, 2.5)
		else:
			draw_polyline(shape, S.ink, 1.5, true)


## What the player gets with the block, stuck on the corner a little askew. (`zoom` is what the
## card is drawn at.)
func _draw_prize(office: int, zoom: float) -> void:
	var card := _shown[districts.block_of(office)]
	var middle := _corner_of(card) + S.wish_prize / 2.0
	draw_set_transform(middle, deg_to_rad(S.wish_prize_turn), Vector2.ONE * zoom)
	var r := Rect2(-S.wish_prize / 2.0, S.wish_prize)
	Ink.paper(self, r, S.note_paper.lightened(0.5), S.ink)
	var picture := Rect2(r.position + Vector2.ONE * 4.0, Vector2(r.size.x - 8.0, r.size.y - 26.0))
	held.draw_held(self, office, picture)
	draw_string(_body, Vector2(r.position.x, r.end.y - 6.0), S.wish_prize_word, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, TEXT, S.ink)


## What the tag of the open card says: who asks, and what for.
func _find_words(block: int) -> void:
	var wish := wishes.of(block)
	_tag_words = ((S.wish_heard % wish.kind.heard) if wish.is_true else S.wish_anyway % wishes.says(block).once).split("\n")
	var why := pull.why_not(block)
	if why != "":
		_tag_words.append(BuildingTooltip.sentence(why))


func _tag_room(block: int) -> Vector2:
	var wide := _head.get_string_size(districts.block_name(block), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 21).x
	for line in _tag_words:
		wide = maxf(wide, _body.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x)
	return Vector2(wide + 54.0, 42.0 + _tag_words.size() * 23.0)


func _draw_tag(block: int) -> void:
	draw_set_transform(Vector2.ZERO)
	var r := _tag
	var room := r.size
	var right := r.get_center().x > _shown[block].get_center().x
	# Its pointed end, with the eyelet, toward the card; on top of it there is none.
	var is_on_top := r.end.y <= _shown[block].position.y
	var tip := 0.0 if is_on_top else 20.0
	var shape := PackedVector2Array([Vector2(tip, 0.0), Vector2(room.x, 0.0), room, Vector2(tip, room.y),
			Vector2(0.0, room.y * 0.74), Vector2(0.0, room.y * 0.26)])
	if not right:
		for k in shape.size():
			shape[k].x = room.x - shape[k].x
	draw_colored_polygon(Transform2D(0.0, r.position + Vector2(2.0, 4.0)) * shape, S.paper_shadow)
	shape = Transform2D(0.0, r.position) * shape
	draw_colored_polygon(shape, S.yellow)
	shape.append(shape[0])
	draw_polyline(shape, S.ink, 1.5, true)
	if not is_on_top:
		draw_circle(Vector2(r.position.x + 12.0 if right else r.end.x - 12.0, r.get_center().y), 4.0, S.ink, true, -1.0, true)
	var x := r.position.x + (24.0 if is_on_top else 32.0 if right else 16.0)
	draw_string(_head, Vector2(x, r.position.y + 29.0), districts.block_name(block), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 21, S.ink)
	for k in _tag_words.size():
		draw_string(_body, Vector2(x, r.position.y + 54.0 + k * 23.0), _tag_words[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, S.ink)


## `n` rooms of `kind` side by side, as large as fits over `r`.
func _draw_rooms(on: CanvasItem, r: Rect2, kind: RoomKind, n: int) -> void:
	var box := Vector2(RoomPictures.box_of(kind))
	var shape := Vector2(box.x * held.rooms.settings.bay_width, box.y * held.rooms.settings.floor_height)
	var room := Vector2((r.size.x - (n - 1) * 6.0) / n, r.size.y)
	shape *= minf(room.x / shape.x, room.y / shape.y)
	for k in n:
		held.draw_room(on, kind, Rect2(Vector2(r.position.x + k * (room.x + 6.0) + (room.x - shape.x) / 2.0,
				r.get_center().y - shape.y / 2.0), shape))


## `picture` over all of `r`, cut to its shape.
static func _draw_cut(on: CanvasItem, r: Rect2, picture: Texture2D) -> void:
	var shape := picture.get_size()
	var cut := r.size * minf(shape.x / r.size.x, shape.y / r.size.y)
	on.draw_texture_rect_region(picture, r, Rect2((shape - cut) / 2.0, cut))
