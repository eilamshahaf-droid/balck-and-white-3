class_name NeedFlags
extends Control
## A picket sign on the roof of every building of yours with something missing, the worst
## thing first: a closed room (and what for), homes without their mail room, a shop or an
## office short of workers. Of the buildings with nothing in them only the next one to plan
## has a sign, while there is money for it, and before all others the headquarters until its
## first rooms are there. What homes lack it says in words with how many stay away for it, from far
## only in a picture (MissingSign). A sign is a button: under the hand it is yellow
## and shows the house, and a click opens its rooms. A house of a free block that asked for you
## has a written sign over the neighbour on its roof (Askers) until a room stands in it: one of
## its own if it has a character (HouseTenant). That opens by itself when no other paper does, or on its
## own sign, and is folded to one line of handwriting otherwise, from far to a small picture. Where builders repeat a plan (Pencil) it says
## how many rooms are up, and what the next one waits for. While a paper is open on the desk a
## sign is folded to one short line (DeskFrame).

## A sign went up over `building`, or the one there says something else now.
signal raised(building: Node3D, lack: Economy.Lack)

const HOT_LINE := 20.0
const BUILDERS := -1   # nothing is missing: somebody is at it
const POST := RoofPosts.Rank.WANTS
const S: UiSettings = preload("res://data/ui.tres")

@export var districts: Districts
@export var economy: Economy
@export var camera: Camera3D
@export var hand: GodHand
@export var rooms: Rooms
@export var frame: DeskFrame
@export var party: BlockParty
@export var pencil: Pencil
@export var tapes: Tapes

var _lacks := {}   # building -> Economy.Lack, or BUILDERS
var _crowded: Array[Node3D] = []   # those that ask whose words would lie on another sign
var _hot: Node3D   # its sign is under the hand
var _seen := Transform3D()

@onready var _font: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	economy.changed.connect(_look)
	hand.papers.append(_building_at)
	pencil.changed.connect(_look)
	frame.appeals.started.connect(_look.unbind(3))   # what City Hall appeals for falls silent at once
	frame.appeals.answered.connect(_look.unbind(2))
	frame.turned.connect(queue_redraw)


func _process(_delta: float) -> void:
	if _lacks.is_empty():
		return
	var hot := _building_at(get_viewport().get_mouse_position())
	if hot != _hot or camera.global_transform != _seen:
		_hot = hot
		queue_redraw()


## Is there a sign on `building` (for the tests).
func is_flagged(building: Node3D) -> bool:
	return _lacks.has(building)


## Can the sign on `building` be seen now.
func is_seen(building: Node3D) -> bool:
	return _lacks.has(building) and not EdgeLabel.is_out(camera, _foot_of(building))


## Is its sign under the hand, which says it all.
func is_hot(building: Node3D) -> bool:
	return building != null and building == _hot


## Does the sign under the hand lie over label `r` of another building than its own.
func covers(r: Rect2, building: Node3D) -> bool:
	return is_instance_valid(_hot) and _hot != building and _lacks.has(_hot) \
			and _hot_card(camera.unproject_position(_foot_of(_hot))).intersects(r)


## Where the signs of all buildings but `one` are on the screen.
func cards_but(one: Node3D) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for building: Node3D in _lacks:
		var top := _foot_of(building)
		if building != one and not camera.is_position_behind(top) and not _waits(building):
			var foot := camera.unproject_position(top)
			var card := _card_of(building, foot)
			if card.has_area():
				out.append(Rect2(card.position + foot, card.size))
	return out


## The building whose sign is at `at`, or null: the one under the hand is bigger, and first.
func _building_at(at: Vector2) -> Node3D:
	if hand.held or hand.carried:
		return null   # with somebody on it the hand opens nothing
	if is_instance_valid(_hot) and _lacks.has(_hot):
		var foot := camera.unproject_position(_foot_of(_hot))
		if _hot_card(foot).merge(Rect2(foot, Vector2.ZERO)).has_point(at):
			return _hot
	for building: Node3D in _lacks:
		var top := _foot_of(building)
		if camera.is_position_behind(top):
			continue
		var foot := camera.unproject_position(top)
		if _waits(building):
			continue
		if _card_of(building, foot).has_point((at - foot).rotated(-deg_to_rad(S.picket_tilt))):
			return building
	return null


## Does `building` ask you in: nothing stands in it yet.
func _is_asking(building: Node3D) -> bool:
	return _lacks[building] == Economy.Lack.ROOMS and districts.asks(districts.index_of(building))


func _asks_with(building: Node3D) -> String:
	return Along.S.heard_words if districts.index_of(building) == districts.heard else S.ask_words


## Who asks at `building`, when they have a sign of their own, or null.
func _host_of(building: Node3D) -> HouseTenant:
	var who := rooms.tenant_of(districts.index_of(building))
	return who if who and who.has_sign() else null


## How large the sign of a house that asks is, unfolded.
func _sign_size(building: Node3D) -> Vector2:
	if _host_of(building):
		return S.sign_near
	return HandSign.size_of(self, _asks_with(building), S.ask_font)


## From high up only what stands still for want of money or papers, and what asks to be planned, has a sign.
func _waits(building: Node3D) -> bool:
	return frame.is_high and building != _hot and _lacks[building] in [BUILDERS, Economy.Lack.NEEDS, Economy.Lack.WORKERS]


## And that is only its number.
func _is_plate(building: Node3D) -> bool:
	return frame.is_high and _lacks[building] == Economy.Lack.ROOMS and not _is_asking(building)


## Is it folded: while another paper is open; an invitation, and what homes lack, until it is looked at.
func _is_folded(building: Node3D) -> bool:
	return frame.posts.stays(building, POST, _should_fold(building))


func _should_fold(building: Node3D) -> bool:
	if frame.is_open() or _is_plate(building):
		return true
	if _is_asking(building):   # whoever hangs from the hand has papers of his own at the doors
		return _is_far(building) or hand.held != null or hand.carried != null or frame.open.by_hand or not frame.open.is_at(building)
	return _lacks[building] == Economy.Lack.NEEDS and not frame.open.is_at(building)


## Can the words on its sign be read from here.
func _is_near(building: Node3D) -> bool:
	return camera.global_position.distance_to(building.global_position) < S.sign_words_until


## So far away, or where its words would lie on another sign, a question is only its picture.
func _is_far(building: Node3D) -> bool:
	return _crowded.has(building) or camera.global_position.distance_to(building.global_position) > S.ask_words_until


func _find_crowded() -> void:
	_crowded.clear()
	var signs: Dictionary[Node3D, Rect2] = {}
	for building: Node3D in _lacks:
		var top := _foot_of(building)
		var foot := camera.unproject_position(top)
		if not camera.is_position_behind(top) and not _waits(building) and get_rect().has_point(foot):
			if _is_asking(building):
				signs[building] = frame.open.pin(foot, HandSign.line_size(self, _asks_with(building)))
			else:
				var card := _card_alone(building, foot)
				signs[building] = Rect2(card.position + foot, card.size)
	for building in signs:
		if _is_asking(building) and signs.keys().any(func(other: Node3D) -> bool:
				return other != building and signs[other].intersects(signs[building])):
			_crowded.append(building)


## Where its sign stands: on the roof, or over the head of the neighbour who holds it.
func _foot_of(building: Node3D) -> Vector3:
	return Askers.head_on(building) if _is_asking(building) else building.global_position \
			+ Vector3.UP * BuildingBox.size_of(building).y / 2.0


## The card of the sign on `building`, from its `foot` on the screen: where it hangs on the post there.
func _card_of(building: Node3D, foot: Vector2) -> Rect2:
	var alone := _card_alone(building, foot)
	return Rect2(frame.posts.at(building, POST, Rect2(alone.position + foot, alone.size), foot).position - foot, alone.size) \
			if alone.has_area() else alone


## The same with nothing else there: lower on its stick, or hanging to one side, where the whole of it wouldn't show.
func _card_alone(building: Node3D, foot: Vector2) -> Rect2:
	if _is_folded(building):
		if not get_rect().has_point(foot):
			return Rect2()
		if _is_asking(building):
			var line := frame.open.pin(foot, S.ask_key_paper if _is_far(building) else HandSign.line_size(self, _asks_with(building)))
			return Rect2(line.position - foot, line.size)
		if _is_plate(building):
			var plate := frame.open.pin(foot, S.plate_size + Vector2.ONE * S.high_plate * 2.0)
			return Rect2(plate.position - foot, plate.size)
		var folded := frame.fold(_fold_words(building), foot)
		return Rect2(folded.position - foot, folded.size)
	var r := Rect2(Vector2(-S.picket_card.x / 2.0, -S.picket_stick - 6.0), S.picket_card)
	if _lacks[building] == Economy.Lack.ROOMS:
		r = Rect2(Vector2(-S.picket_plan.x / 2.0, -S.picket_stick - 6.0 - _hidden_by(building, foot)), S.picket_plan)
		r.position.x += _off_roofs(Rect2(r.position + foot, r.size), building)
	if _is_asking(building):
		var card := _sign_size(building)
		r = Rect2(Vector2(-card.x / 2.0, -card.y - S.ask_up), card)
		if _host_of(building):
			r.position.y += card.y * S.sign_grip
	elif _lacks[building] == BUILDERS:
		r = Rect2(Vector2(-S.picket_built.x / 2.0, -S.picket_stick - 6.0), S.picket_built)
	elif _lacks[building] == Economy.Lack.NEEDS and _is_near(building):
		r = Rect2(Vector2(-S.picket_lacks.x / 2.0, -S.picket_stick - 6.0), S.picket_lacks)
	elif _lacks[building] == Economy.Lack.WORKERS:
		r = Rect2(Vector2(-S.picket_short.x / 2.0, -S.picket_stick - 6.0), S.picket_short)
	if not get_rect().has_point(foot):
		return r
	# A sign lies over the hands that hold it: only what is under it must stay clear.
	var clear := Vector2(foot.x, maxf(foot.y, r.end.y + foot.y + S.frame_gap + 1.0))
	var kept := frame.inside(Rect2(r.position + foot, r.size), clear)
	return Rect2(kept.position - foot, r.size)


## What the sign on `building` says when it is folded.
func _fold_words(building: Node3D) -> String:
	var index := districts.index_of(building)
	match _lacks[building]:
		BUILDERS:
			return S.picket_rooms % _pair(pencil.built_in(index))
		Economy.Lack.WORKERS:
			return _more_words(index)
		Economy.Lack.NEEDS:
			return " ".join(economy.words.missing_pictures(index).map(func(kind: UiIcon.Kind) -> String:
				return "{no_%s}" % IconText.PICTURES.find_key(kind)))
		Economy.Lack.ROOMS:
			return S.picket_plan_fold % districts.number_of(index)
	return S.picket_closed


func _look() -> void:
	var before := _lacks
	_lacks = {}
	var to_plan := economy.next_to_plan()
	for building in districts.planned_buildings():
		var index := districts.index_of(building)
		if tapes.on.has(index):
			continue   # the scrap on City Hall's tape comes first
		if pencil.has_builders(index) and not frame.is_quiet(building):
			_lacks[building] = BUILDERS
			continue
		var lack := Economy.Lack.ROOMS if index == to_plan else economy.lacks.lack_of(index)
		if districts.asks(index) and party.is_on() or frame.is_quiet(building):
			continue   # first the party, or City Hall's appeal, then the question
		if lack != Economy.Lack.NONE and (lack != Economy.Lack.ROOMS or index == to_plan or districts.asks(index)):
			_lacks[building] = lack
			if before.get(building, Economy.Lack.NONE) != lack:
				raised.emit(building, lack)
	if _lacks != before or _lacks.values().has(BUILDERS):   # what these say changes with the money
		queue_redraw()


func _draw() -> void:
	_seen = camera.global_transform
	_find_crowded()
	frame.posts.begin(POST)
	for building: Node3D in _lacks:
		var top := _foot_of(building)
		var foot := camera.unproject_position(top)
		if building == _hot:
			_draw_hot(foot, building)
			frame.posts.hang(building, POST, _hot_card(foot))
		elif not camera.is_position_behind(top) and not _waits(building) and not _is_covered(building, foot):
			_draw_picket(foot, _lacks[building], building)
			var card := _card_of(building, foot)
			if card.has_area():
				frame.posts.hang(building, POST, Rect2(card.position + foot, card.size))


func _is_covered(building: Node3D, foot: Vector2) -> bool:
	var card := _card_of(building, foot)
	return frame.is_covered(Rect2(card.position + foot, card.size), building)


func _draw_picket(foot: Vector2, lack: int, building: Node3D) -> void:
	if _is_folded(building):
		var r := _card_of(building, foot)
		if not r.has_area():
			return
		r.position += foot
		if _is_asking(building):
			DeskFrame.tie(self, r, foot)
			if _is_far(building):
				_draw_key_on(Ink.button(self, r, S.yellow if building == frame.open.building else Color.WHITE, building == frame.open.building))
			else:
				HandSign.draw_line_on(self, r, _asks_with(building), building == frame.open.building)
				_hang_key(Vector2(r.end.x - 2.0, r.end.y - S.ask_key_fold * 0.45), S.ask_key_fold)
		elif _is_plate(building):
			DeskFrame.tie(self, r, foot)
			var hot := building == frame.open.building
			HousePlate.draw_on(self, Ink.button(self, r, S.yellow if hot else Color.WHITE, hot).grow(-S.high_plate),
					str(districts.number_of(districts.index_of(building))))
		else:
			DeskFrame.draw_fold(self, r, _fold_words(building), foot, r.has_point(get_local_mouse_position()), true)
		return
	if _is_asking(building):
		draw_set_transform(foot, deg_to_rad(S.picket_tilt))
		_draw_asking(_card_of(building, foot), S.picket_paper, building)
		draw_set_transform(Vector2.ZERO)
		return
	draw_set_transform(foot, deg_to_rad(S.picket_tilt))
	var card := _card_of(building, foot)
	var head := Vector2(card.get_center().x, card.position.y + 6.0)
	var stands := Vector2(head.x, -_hidden_by(building, foot)) if lack == Economy.Lack.ROOMS else Vector2.ZERO   # behind that one
	if stands.length() > 1.0:   # a string over the house in front, to the roof it is about
		Ink.tie(self, stands, Vector2.ZERO)
	draw_line(stands, head, S.kraft_edge, 7.0, true)
	draw_line(stands, head, S.picket_wood, 5.0, true)
	Ink.button(self, card, S.picket_paper)
	var middle := card.get_center()
	match lack:
		Economy.Lack.NEEDS: _draw_needs(card, building)
		Economy.Lack.WORKERS: _draw_short(card, districts.index_of(building))
		Economy.Lack.ROOMS: _draw_plan(middle, districts.index_of(building))
		BUILDERS: _draw_built(card, districts.index_of(building))
		_:
			_write(middle - Vector2(0.0, 3.0), S.picket_closed)
			if lack == Economy.Lack.MONEY:
				_write(middle + Vector2(0.0, 16.0), "no $")
			else:
				_write(middle + Vector2(-10.0, 16.0), "no")
				UiIcon.draw_on(self, UiIcon.Kind.PAPERWORK,
						Rect2(middle + Vector2(3.0, 2.0), Vector2.ONE * 18.0))
	draw_set_transform(Vector2.ZERO)


## What is written on the sign of whoever asks, and the key of the house on its edge; those with no sign of their own write
## it by hand.
func _draw_asking(card: Rect2, paper: Color, building: Node3D) -> void:
	var host := _host_of(building)
	if host:
		draw_texture_rect(host.sign_near, card, false)
	else:
		HandSign.draw(self, card, paper, _asks_with(building), S.ask_font, districts.index_of(building))
	_hang_key(card.end - Vector2(S.ask_key_in, S.ask_key_tall * (0.55 if host else 0.35)), S.ask_key_tall)


## The key of a house that is given to you, from `at` on its thread, `tall` high.
func _hang_key(at: Vector2, tall: float) -> void:
	var shape := S.ask_key.get_size() * (tall / S.ask_key.get_height())
	draw_texture_rect(S.ask_key, Rect2(at - Vector2(shape.x / 2.0, 0.0), shape), false)


## The same alone on the paper `r`.
func _draw_key_on(r: Rect2) -> void:
	var tall := r.size.y - 10.0
	_hang_key(Vector2(r.get_center().x, r.position.y + 5.0), tall)


## The card of the sign under the hand, which stands at `foot`, on the post there; beside the sign of a man who walks past, on
## the nearer side of it.
func _hot_card(foot: Vector2) -> Rect2:
	var line := HOT_LINE if _lacks[_hot] == Economy.Lack.NEEDS else 0.0   # it says two
	var r := Rect2(foot - Vector2(S.house_on_sign.x / 2.0 + 14.0, S.picket_stick + S.house_on_sign.y + 26.0 + line),
			S.house_on_sign + Vector2(28.0, 52.0 + line))
	if frame.posts.shares(_hot, POST):
		return frame.posts.at(_hot, POST, r, foot)
	for man: Rect2 in frame.signs.taken():
		if r.intersects(man):
			var goes_left := r.get_center().x < man.get_center().x and man.position.x - r.size.x > S.frame_edge
			r.position.x = man.position.x - r.size.x - S.frame_gap if goes_left else man.end.x + S.frame_gap
			break
	return r


## The sign under the hand: yellow, with the house on it.
func _draw_hot(foot: Vector2, building: Node3D) -> void:
	var card := _hot_card(foot)
	draw_line(foot, Vector2(foot.x, card.end.y), S.kraft_edge, 7.0, true)
	draw_line(foot, Vector2(foot.x, card.end.y), S.picket_wood, 5.0, true)
	Ink.button(self, card, S.yellow, true)
	if _is_asking(building):
		var board := _sign_size(building)
		_draw_asking(Rect2(Vector2(card.get_center().x - board.x / 2.0, maxf(card.position.y - board.y + S.ask_over, 0.0)),
				board), S.yellow, building)
	elif _lacks[building] == Economy.Lack.ROOMS:
		_draw_plan(Vector2(card.get_center().x, card.position.y + 20.0), districts.index_of(building))
	elif _lacks[building] == Economy.Lack.NEEDS:
		var lines := MissingSign.words(economy.words.missing_pictures(districts.index_of(building)),
				economy.lacks.staying_away(districts.index_of(building)))
		for k in lines.size():
			var wide := IconText.width(lines[k], _font, S.picket_font)
			IconText.draw(self, Vector2(card.get_center().x - wide / 2.0, card.position.y + 26.0 + HOT_LINE * k), lines[k],
					_font, S.picket_font, S.ink)
	else:
		_write(Vector2(card.get_center().x, card.position.y + 26.0), (S.picket_rooms % _pair(pencil.built_in(
				districts.index_of(building))) if _lacks[building] == BUILDERS else S.picket_look))
	HousePicture.draw(self, Rect2(Vector2(card.position.x + 14.0, card.end.y - 14.0 - S.house_on_sign.y), S.house_on_sign),
			rooms.layout_of(districts.index_of(building)))


## Which house it is that wants to be planned, round `middle`.
func _draw_plan(middle: Vector2, index: int) -> void:
	var wide := _font.get_string_size(S.picket_empty, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.picket_font).x
	var all := S.plate_size.x + S.frame_gap + wide
	HousePlate.draw_on(self, Rect2(middle - Vector2(all, S.plate_size.y) / 2.0, S.plate_size), str(districts.number_of(index)))
	_write(middle + Vector2((all - wide) / 2.0, 6.0), S.picket_empty)


## How far over its `foot` the house in front of `building` hides the roof: the stick is so much longer.
func _hidden_by(building: Node3D, foot: Vector2) -> float:
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, _foot_of(building) + Vector3.UP * 0.5, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(ray)
	var front := BuildingBox.building_of(hit.collider) if hit else null
	if front == null or front == building:
		return 0.0
	return clampf(foot.y - frame.outline.marks.bounds_of(front).position.y, 0.0, S.picket_reach)


## How far to the side the sign `r` of `building` goes so as not to stand on the roof of another house of yours.
func _off_roofs(r: Rect2, building: Node3D) -> float:
	var roofs: Array[Rect2] = []
	for other in districts.planned_buildings():
		var top := other.global_position + Vector3.UP * BuildingBox.size_of(other).y / 2.0
		if other != building and not camera.is_position_behind(top):
			var middle := camera.unproject_position(top)
			roofs.append(Rect2(middle, Vector2.ZERO).grow(S.picket_off_roof * middle.distance_to(camera.unproject_position(top + camera.global_basis.x))))
	for share: float in [0.0, 0.6, -0.6, 1.0, -1.0, 1.5, -1.5]:
		var there := Rect2(r.position + Vector2(share * r.size.x, 0.0), r.size)
		if not roofs.any(there.intersects):
			return share * r.size.x
	return 0.0


func _write(at: Vector2, words: String) -> void:
	IconText.draw(self, at - Vector2(IconText.width(words, _font, S.picket_font) / 2.0, 0.0), words, _font, S.picket_font, S.ink)


## How many rooms of its plan are up, and the price the next one waits for.
func _draw_built(card: Rect2, index: int) -> void:
	var short := pencil.is_short_for(index)
	_write(card.get_center() + Vector2(0.0, -4.0 if short else 6.0), S.picket_rooms % _pair(pencil.built_in(index)))
	if short:
		var wait := pencil.wait()
		var cost := pencil.price()
		var price := S.picket_next_paper % roundi(cost.y) if wait.for_paper else S.picket_next % roundi(cost.x)
		var wide := IconText.width(price, _font, S.picket_font)
		IconText.draw(self, card.get_center() + Vector2(-wide / 2.0, 17.0), price, _font, S.picket_font, S.ink)


static func _pair(n: Vector2i) -> Array[int]:
	return [n.x, n.y]


## Its room with too few workers, a dashed one beside it, and how many are missing.
func _draw_short(card: Rect2, index: int) -> void:
	var room := economy.lacks.short_room(index)
	if room == null:   # somebody has just come
		return
	var foot := card.position + Vector2(card.size.x / 2.0, card.size.y - 24.0)
	var wide := 0.0
	for c in room.kind.cells:
		wide = maxf(wide, (c.x + 1) * S.picket_shape)
	for c in room.kind.cells:
		var cell := Rect2(foot + Vector2(c.x * S.picket_shape - wide - 6.0, -(c.y + 1) * S.picket_shape),
				Vector2.ONE * S.picket_shape)
		draw_rect(cell, room.kind.color)
		draw_rect(cell, S.ink, false, 1.2)
	Ink.missing_peg(self, foot + Vector2(16.0, 0.0), S.picket_shape * 2.6, S.ink)
	_write(Vector2(foot.x, card.end.y - 6.0), _more_words(index))


## What its first room without all its people would earn with them.
func _more_words(index: int) -> String:
	var room := economy.lacks.short_room(index)
	return economy.words.more_line(index, room) if room else ""


## What its homes lack, post, laundry or both, and how many don't come for that.
func _draw_needs(card: Rect2, building: Node3D) -> void:
	var index := districts.index_of(building)
	MissingSign.draw(self, card, economy.words.missing_pictures(index), economy.lacks.staying_away(index) if _is_near(building) else 0)
