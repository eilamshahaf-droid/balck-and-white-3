class_name NeedFlags
extends Control
## A picket sign on the roof of every building of yours with something missing, the worst
## thing first: a closed room (and what for) or homes without their mail room. For all rooms short of workers there
## is one sign, over the one where they would bring the most, and never over a man of City Hall's; the others say so
## under the hand (BuildingTooltip). Of the buildings with nothing in them only the next one to plan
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
var _short_rooms := 0   # so many lack workers, in all houses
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
	if hot and hot != _hot and not frame.open.has_asked(hot):   # it slid under a resting hand
		hot = null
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
		var card := _card_of(building, foot)
		if _is_asking(building) and card.has_area():
			card = card.merge(_key_on(card, building))
		if card.has_point(at - foot if _is_folded(building) else (at - foot).rotated(-deg_to_rad(S.picket_tilt))):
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
	if building == _hot:
		return false
	return frame.is_high and _lacks[building] in [BUILDERS, Economy.Lack.NEEDS, Economy.Lack.WORKERS] \
			or _lacks[building] == Economy.Lack.WORKERS and _is_on_man(building)


## Would the sign on `building` lie on a man of City Hall's, or on anybody's ring.
func _is_on_man(building: Node3D) -> bool:
	var top := _foot_of(building)
	if camera.is_position_behind(top):
		return false
	var foot := camera.unproject_position(top)
	var card := _card_of(building, foot)
	card.position += foot
	return frame.is_on_man(card) or frame.signs.heads.rings.any(card.intersects)


## And that is only its number.
func _is_plate(building: Node3D) -> bool:
	return frame.is_high and _lacks[building] == Economy.Lack.ROOMS and not _is_asking(building)


## Is it folded: while another paper is open; an invitation, and what homes lack, until it is looked at.
func _is_folded(building: Node3D) -> bool:
	return frame.posts.stays(building, POST, _should_fold(building))


func _should_fold(building: Node3D) -> bool:
	if frame.is_open() or _is_plate(building):
		return true
	if _is_asking(building):
		return _is_far(building) or frame.open.by_hand or not frame.open.is_at(building)
	return _lacks[building] == Economy.Lack.NEEDS and not frame.open.is_at(building)


## Can the words on its sign be read from here.
func _is_near(building: Node3D) -> bool:
	return camera.global_position.distance_to(building.global_position) < S.sign_words_until


## So far away, or where its words would lie on another sign, a question is only its picture, and so is it as long as the man
## in the cellar has something to ask first, or somebody hangs from the hand: he has papers of his own at the doors.
func _is_far(building: Node3D) -> bool:
	return _crowded.has(building) or hand.held != null or hand.carried != null or frame.favour.favour.is_waiting() and frame.favour.favour.urged_left > 0.0 or camera.global_position.distance_to(building.global_position) > S.ask_words_until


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
		if _is_asking(building) and (signs[building].intersects(frame.favour.tag()) or signs.keys().any(func(other: Node3D) -> bool:
				return other != building and signs[other].intersects(signs[building]))):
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
		var room := _jobs_room(districts.index_of(building))
		r = Rect2(Vector2(-room.x / 2.0, -S.picket_stick - 6.0), room)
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
			return _jobs_words(index)
		Economy.Lack.NEEDS:
			return " ".join(economy.words.missing_pictures(index).map(func(kind: UiIcon.Kind) -> String:
				return "{no_%s}" % IconText.PICTURES.find_key(kind)))
		Economy.Lack.ROOMS:
			return S.picket_plan_fold % districts.number_of(index)
	return S.picket_closed


func _look() -> void:
	var before := _lacks
	_lacks = {}
	var short: Dictionary[Node3D, float] = {}   # those with nothing worse than empty jobs -> what filling them brings
	var had_jobs := before.values().has(Economy.Lack.WORKERS)
	_short_rooms = 0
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
		_short_rooms += economy.lacks.short_rooms(index)
		if lack == Economy.Lack.WORKERS:
			short[building] = economy.lacks.gain_of(index, economy.lacks.best_short(index))
			continue
		if lack != Economy.Lack.NONE and (lack != Economy.Lack.ROOMS or index == to_plan or districts.asks(index)):
			_lacks[building] = lack
			if before.get(building, Economy.Lack.NONE) != lack:
				raised.emit(building, lack)
	if not short.is_empty():
		var best: Node3D = short.keys().reduce(func(a: Node3D, b: Node3D) -> Node3D: return b if short[b] > short[a] else a)
		for building in short:   # it doesn't jump to another house for a little more
			if before.get(building, Economy.Lack.NONE) == Economy.Lack.WORKERS and short[building] * S.picket_jobs_stay >= short[best]:
				best = building
		_lacks[best] = Economy.Lack.WORKERS
		if not had_jobs:
			raised.emit(best, Economy.Lack.WORKERS)
	if _lacks != before or _lacks.values().has(BUILDERS) or not short.is_empty():   # what these say changes with the money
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
				var hot := building == frame.open.building and hand.held == null and hand.carried == null
				_draw_key_on(Ink.button(self, r, S.yellow if hot else Color.WHITE, hot))
			else:
				HandSign.draw_line_on(self, r, _asks_with(building), building == frame.open.building)
				_draw_key(_key_on(r, building))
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
	var leans := Transform2D(deg_to_rad(S.picket_tilt), foot)   # what lies under all paper doesn't know how this one leans
	if stands.length() > 1.0:   # a string over the house in front, to the roof it is about
		Ink.tie_under(self, leans * stands, foot)
	Ink.picket(self, leans * stands, leans * head)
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
	_draw_key(_key_on(card, building))


## Where the key of the house hangs that is given to you, on the paper `card` of `building`: it sticks out of it.
func _key_on(card: Rect2, building: Node3D) -> Rect2:
	if not _is_folded(building):
		return _key(card.end - Vector2(S.ask_key_in, S.ask_key_tall * (0.55 if _host_of(building) else 0.35)), S.ask_key_tall)
	if _is_far(building):
		return _key(Vector2(card.get_center().x, card.position.y + 5.0), card.size.y - 10.0)
	return _key(Vector2(card.end.x - 2.0, card.end.y - S.ask_key_fold * 0.45), S.ask_key_fold)


## It from `at` on its thread, `tall` high.
func _key(at: Vector2, tall: float) -> Rect2:
	var shape := S.ask_key.get_size() * (tall / S.ask_key.get_height())
	return Rect2(at - Vector2(shape.x / 2.0, 0.0), shape)


func _draw_key(r: Rect2) -> void:
	draw_texture_rect(S.ask_key, r, false)


## The same alone on the paper `r`.
func _draw_key_on(r: Rect2) -> void:
	_draw_key(_key(Vector2(r.get_center().x, r.position.y + 5.0), r.size.y - 10.0))


## The card of the sign under the hand, which stands at `foot`, on the post there; beside the sign of a man who walks past, or
## the tag of the one in the cellar, on the nearer side of it.
func _hot_card(foot: Vector2) -> Rect2:
	var line := HOT_LINE if _lacks[_hot] == Economy.Lack.NEEDS else 0.0   # it says two
	var r := Rect2(foot - Vector2(S.house_on_sign.x / 2.0 + 14.0, S.picket_stick + S.house_on_sign.y + 26.0 + line),
			S.house_on_sign + Vector2(28.0, 52.0 + line))
	if frame.posts.shares(_hot, POST):
		return frame.posts.at(_hot, POST, r, foot)
	for man: Rect2 in frame.signs.taken() + ([frame.favour.tag()] as Array[Rect2]):
		if r.intersects(man):
			var goes_left := r.get_center().x < man.get_center().x and man.position.x - r.size.x > S.frame_edge
			r.position.x = man.position.x - r.size.x - S.frame_gap if goes_left else man.end.x + S.frame_gap
			break
	return r


## The sign under the hand: yellow, with the house on it.
func _draw_hot(foot: Vector2, building: Node3D) -> void:
	var card := _hot_card(foot)
	Ink.picket(self, foot, Vector2(foot.x, card.end.y))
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


## Whom its room lacks where they would bring the most and what that is, and how many other rooms want some too.
func _draw_short(card: Rect2, index: int) -> void:
	var at := card.position + Vector2(S.picket_jobs_pad, S.picket_jobs_line - 2.0)
	IconText.draw(self, at, _jobs_words(index), _font, S.picket_font, S.ink)
	if _short_rooms > 1:
		draw_string(get_theme_font(&"font", &"Label"), at + Vector2(0.0, S.picket_jobs_line), _others(), HORIZONTAL_ALIGNMENT_LEFT,
				-1.0, S.picket_font, S.ink)


func _jobs_words(index: int) -> String:
	var room := economy.lacks.best_short(index)
	return economy.words.jobs_line(index, room) if room else ""   # somebody has just come


func _others() -> String:
	return S.picket_jobs_other if _short_rooms == 2 else S.picket_jobs_others % (_short_rooms - 1)


func _jobs_room(index: int) -> Vector2:
	var wide := IconText.width(_jobs_words(index), _font, S.picket_font)
	if _short_rooms > 1:
		wide = maxf(wide, get_theme_font(&"font", &"Label").get_string_size(_others(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.picket_font).x)
	return Vector2(wide + S.picket_jobs_pad * 2.0, S.picket_jobs_line * (2 if _short_rooms > 1 else 1) + S.picket_jobs_pad)


## What its homes lack, post, laundry or both, and how many don't come for that.
func _draw_needs(card: Rect2, building: Node3D) -> void:
	var index := districts.index_of(building)
	MissingSign.draw(self, card, economy.words.missing_pictures(index), economy.lacks.staying_away(index) if _is_near(building) else 0)
