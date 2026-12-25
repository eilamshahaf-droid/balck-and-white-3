class_name InspectorSigns
extends Control
## The sign over every man of City Hall's in the street, with his head on it and what he
## wears: from where the player looks he is a few pixels tall. Glove and arrow say that he can
## be lifted, and the sign, or the white ring round him, is the handle; at a door he stands
## in a dark doorway. When something flies off his head it flies off the sign too, and when he
## gives up the sign falls over. Out of sight another one waits at the edge of the screen: only his head and
## which way he is, and a click leads there; one on each side, for whoever is at his door first, with "+2" for the
## others. At its
## foot hangs the number of the house he is after, which stands out on its roof while the hand is on
## him. Those who stand together share a card (NearCards), and rings that would lie on each other are one. One who passes for a neighbour has none of that until he stands at a door: only his name on
## tape, and that is typed; it is the handle to lift him by. Whoever sleeps (Yawns) has a lavender frame, and
## how long he still does in place of the number.
## From high up they are only heads on small cards (HeadCards) once the player knows how to lift one: a click on a card
## flies there, his ring lifts him as ever, and under the hand the card of one man is his whole sign again.

const S: UiSettings = preload("res://data/ui.tres")
const HEAD := Vector3(0.0, 2.2, 0.0)

@export var inspectors: Inspectors
@export var camera: Camera3D
@export var hand: GodHand
@export var appeals: Appeals
@export var mission: MissionCard
@export var districts: Districts
@export var numbers: HouseNumbers
@export var frame: DeskFrame
@export var yawns: Yawns

var _wore := {}   # Inspector -> Inspector.Wear when last seen
var _falling := FallingPapers.new()
var _blank := true
var _spots: Dictionary[Inspector, Rect2] = {}   # where their signs stand now,
var _on_post := {}   # and those that hang on the post of the house they are at (used as a set)
## What they have instead of signs from high up, and where everybody's rings are.
var heads: HeadCards
var _near: NearCards   # and what those who stand together have from near
var _seen: Array[Inspector] = []   # whoever has a ring now

var _is_small := false   # they have that now
var _grown: Inspector    # and he is the one under the hand, with his whole sign
var _far: Array[Array] = []   # those out of sight, each side of the screen by itself, the first to be at his door first


func _ready() -> void:
	heads = HeadCards.new(frame, camera)
	_near = NearCards.new(frame, camera, heads)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.handles.append(_man_at)
	hand.papers.append(_far_inspector_at)
	hand.papers.append(_head_at)
	hand.tapped.connect(_on_tapped)
	inspectors.sent_home.connect(_on_sent_home)


func _process(delta: float) -> void:
	_falling.go_on(delta)
	for inspector in inspectors.out:
		var now := inspector.wears()
		var before: Inspector.Wear = _wore.get(inspector, now)
		if now != before and now == Inspector.Wear.BARE and before != Inspector.Wear.NEIGHBOUR:
			_drop_hat(inspector, before)
		_wore[inspector] = now
	var busy := not inspectors.out.is_empty() or appeals.clerk != null or not _falling.is_empty()
	if not busy:
		_wore.clear()
	if busy or not _blank:
		_find_grown()
		_place_signs()
		_light_number()
		queue_redraw()


## The sign of the man under the hand, or on whose card it is, grows from high up; it stays while the hand is on it.
func _find_grown() -> void:
	_is_small = frame.is_high and mission.knows_lifting()
	var mouse := get_local_mouse_position()
	var before := _grown
	_grown = null
	if not _is_small or hand.held or hand.carried:
		return
	if is_instance_valid(before) and heads.card_of(before) and _spots.has(before) and Rect2(_spots[before].position, S.alert_grab).has_point(mouse):
		_grown = before
		return
	var card := heads.card_at(mouse)
	if card:
		_grown = card.men[0] if card.men.size() == 1 else null
	else:
		var man := hand.hovered as Inspector
		_grown = man if man and heads.card_of(man) else null


## A quick click on whom the hand could lift goes closer, from high up.
func _on_tapped(body: Node3D) -> void:
	var man := body as Inspector
	if man and _is_small and not man is Clerk and not man.is_hiding():
		hand.rig.show_place(man.global_position, false)


## Somebody on the card at `at` that isn't grown, or null.
func _head_at(at: Vector2) -> Node3D:
	var card := heads.card_at(at) if _is_small else null
	return card.men[0] if card and is_instance_valid(card.men[0]) and card.men[0] != _grown else null


## The house whoever is under the hand goes to is marked on its roof.
func _light_number() -> void:
	var man := hand.held as Inspector if hand.held is Inspector else hand.hovered as Inspector
	if man == null:
		man = _far_inspector_at(get_local_mouse_position()) as Inspector
	numbers.light(districts.index_of(man.building) if man and inspectors.out.has(man) and not man.is_hiding() else -1)


func _draw() -> void:
	_blank = inspectors.out.is_empty() and appeals.clerk == null and _falling.is_empty()
	UnderPaper.add(self, _draw_rings)
	for group in _far:
		if not frame.hanging.shows(group[0]) and not yawns.hides(group[0]):
			_draw_far(group[0], _edge_sign_of(group[0]), group.size() - 1)
	for inspector in inspectors.out:
		if inspector.is_hiding() and inspector.is_walking() and _is_seen(inspector):
			_draw_name(inspector)
	if _is_small:
		_draw_heads()
	else:
		for man in _seen:
			if _spots.has(man):
				_draw_man(man)
		_near.draw(self, hand.hovered, _write_plate, _clock())
		for card in _near.cards:
			if card.men.any(_has_z):
				_draw_z(Vector2(card.rect.end.x, card.rect.position.y))
	for man in inspectors.out:
		if is_instance_valid(man.taxi) and not man.visible:
			_draw_rider(man)
	_falling.draw(self)


## Over the taxi he sits in: his head and the house he is after, but no glove and no ring, as nobody can lift him now.
func _draw_rider(man: Inspector) -> void:
	var roof := man.taxi.global_position + Vector3.UP * man.taxi.high
	if EdgeLabel.is_out(camera, roof):
		return
	var foot := camera.unproject_position(roof)
	var room := Vector2(S.high_head + 8.0, S.high_head + S.high_foot + 4.0)
	var r := frame.inside(Rect2(foot - Vector2(room.x / 2.0, room.y + S.high_stick), room), foot)
	HeadCards.draw_pole(self, Vector2(foot.x, r.end.y), foot, S.high_pole)
	HeadCards.draw_card(self, r, [S.head_of(man.wears())], Color.WHITE, S.red, false)
	_write_plate(man, Rect2(Vector2(r.get_center().x, r.end.y) - S.head_plate * Vector2(0.5, 0.35), S.head_plate), "", 16)


## Everybody's card, and on top of them the whole sign of the one under the hand.
func _draw_heads() -> void:
	var mouse := get_local_mouse_position()
	for card in heads.cards:
		for man in card.men:
			HeadCards.draw_stick(self, camera, card.rect, heads.foot_of(man))
	for card in heads.cards:
		if card.men == [_grown]:
			continue
		var faces: Array[Texture2D] = []
		var gone: Array[int] = []
		for man in card.men:
			if man.gives_up():
				gone.append(faces.size())
			faces.append(S.head_of(man.wears()))
		var all_gone := gone.size() == faces.size()
		var paper := S.gone_paper if all_gone else S.god_paper if card.men.all(func(man: Inspector) -> bool: return man.is_asleep) else Color.WHITE
		HeadCards.draw_card(self, card.rect, faces, paper, S.muted if all_gone else S.red, card.rect.has_point(mouse) and _grown == null, gone)
		_write_plates(card)
		if card.men.any(_has_z):
			_draw_z(Vector2(card.rect.end.x, card.rect.position.y))
	if _grown:
		var r := _spots[_grown]
		_draw_sign(_grown, S.clerk_sign if _grown is Clerk else S.sign_of(_grown.wears(), _grown.arrived), r)
		if _has_z(_grown):
			_draw_z(Vector2(r.position.x + S.alert_grab.x, r.position.y))


## Under the heads on `card` the house they are after, one plate for all who are after the same.
func _write_plates(card: HeadCards.Card) -> void:
	var from := 0
	for k in card.men.size():
		if k + 1 < card.men.size() and HeadCards.are_alike(card.men[k], card.men[k + 1]):
			continue
		if HeadCards.has_plate(card.men[k]):
			var foot := Vector2(card.rect.position.x + 4.0 + S.high_head * (from + k + 1) / 2.0, card.rect.end.y)
			_write_plate(card.men[k], Rect2(foot - S.head_plate * Vector2(0.5, 0.35), S.head_plate), "", 16)
		from = k + 1


## Does he sleep, or would he if the god's yawn fell now.
func _has_z(man: Inspector) -> bool:
	return man.is_asleep or yawns.state in [Yawns.State.HELD, Yawns.State.FALLING] and yawns.reaches(man)


## The sign over him.
func _draw_man(inspector: Inspector) -> void:
	var r := _spots[inspector]
	var lean := _lean(inspector)
	if lean != 0.0:   # the ring of the yawn runs past it
		draw_set_transform_matrix(Transform2D(0.0, _foot_of(inspector)) * Transform2D(lean, Vector2.ZERO) * Transform2D(0.0, -_foot_of(inspector)))
	_draw_sign(inspector, S.clerk_sign if inspector is Clerk else S.sign_of(inspector.wears(), inspector.arrived), r)
	if _has_z(inspector):
		_draw_z(Vector2(r.position.x + S.alert_grab.x, r.position.y))
	draw_set_transform(Vector2.ZERO)


## How far his sign leans while the god's yawn runs out over the streets, away from its middle.
func _lean(inspector: Inspector) -> float:
	if yawns.state != Yawns.State.FALLING or not yawns.reaches(inspector):
		return 0.0
	var since := yawns.clock - Yawns.S.opens_mouth
	var side := signf(camera.unproject_position(inspector.global_position).x - camera.unproject_position(yawns.at).x)
	return sin(clampf(since / (Yawns.S.night_at - Yawns.S.opens_mouth), 0.0, 1.0) * PI) * S.sign_leans * side


## Two letters that rise from the corner of his sign.
func _draw_z(corner: Vector2) -> void:
	var font := get_theme_font(&"font", &"Heading")
	var time := Time.get_ticks_msec() / 1000.0 / Yawns.S.z_seconds
	for k in 2:
		var tall := [30, 20][k] as int
		var at := corner + [Vector2(-8.0, 8.0), Vector2(14.0, -8.0)][k] as Vector2 + Vector2(0.0, sin(TAU * (time - k * 0.25)) * 3.0)
		draw_string_outline(font, at, "z", HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall, 9, S.god_ink)
		draw_string(font, at, "z", HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall, Color.WHITE)


## The ring round everybody's feet; one for those whose rings would half lie on each other, and over them that of the man
## under the hand.
func _draw_rings(low: CanvasItem) -> void:
	var drawn: Array[Vector2] = []
	var flat := Vector2(1.0, HeadCards.flatness(camera))
	for man in _seen:
		var at := heads.foot_of(man) / flat
		if man != hand.hovered and not drawn.any(func(other: Vector2) -> bool: return other.distance_to(at) < _ring()):
			drawn.append(at)
			if man.gives_up():
				draw_ring_on(low, camera, man.global_position, false, S.gone_paper, S.gone_ring)
			else:
				draw_ring_on(low, camera, man.global_position, false, Color.WHITE, _ring())
	var caught := hand.hovered as Inspector
	if caught and _seen.has(caught):
		draw_ring_on(low, camera, caught.global_position, true, Color.WHITE, _ring())


## How large the ring round everybody is now.
func _ring() -> float:
	return S.high_ring if _is_small else S.alert_ring


## The ring on the ground at `foot` round somebody the hand can lift: thick and yellow while a press would
## take him; else white for City Hall's men, and gold for the player's own.
static func draw_ring_on(on: CanvasItem, from: Camera3D, foot: Vector3, caught: bool, color := Color.WHITE, radius := S.alert_ring) -> void:
	on.draw_set_transform(from.unproject_position(foot), 0.0, Vector2(1.0, HeadCards.flatness(from)))
	var wide := S.caught_ring_width if caught else S.alert_ring_width
	on.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(S.ink, 1.0 if caught else 0.45), wide + (4.0 if caught else 2.0), true)
	on.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, S.way_color if caught else color, wide, true)
	on.draw_set_transform(Vector2.ZERO)


func _draw_sign(inspector: Inspector, texture: Texture2D, r: Rect2) -> void:
	var hot: bool = hand.hovered == inspector or _far_inspector_at(get_local_mouse_position()) == inspector
	var foot := _foot_of(inspector)
	if _on_post.has(inspector) or Vector2(r.get_center().x, r.end.y).distance_to(foot) > 1.0:   # not right over him
		var from := Vector2(r.get_center().x, r.position.y + S.alert_grab.y - 4.0)
		if _on_post.has(inspector):
			var house := inspector.building
			foot = frame.posts.foot_of(house, RoofPosts.Rank.MAN, camera.unproject_position(
					house.global_position + Vector3.UP * BuildingBox.size_of(house).y / 2.0))
		HeadCards.draw_pole(self, foot + (from - foot).rotated(_lean(inspector)), foot, S.alert_pole)
		if hot:
			draw_rect(Rect2(r.position, S.alert_grab).grow(4.0), S.yellow)
		var part := texture.get_size() * Vector2(1.0, S.alert_grab.y / S.alert_size.y)
		draw_texture_rect_region(texture, Rect2(r.position, S.alert_grab), Rect2(Vector2.ZERO, part))
		_draw_frame(inspector, r)
		_draw_target(inspector, r)
		return
	if hot:
		draw_rect(Rect2(r.position, S.alert_grab).grow(4.0), S.yellow)
	draw_texture_rect(texture, r, false)
	_draw_frame(inspector, r)
	_draw_target(inspector, r)


## At the edge nobody can be lifted: his head, a chevron beside it toward him, how many `more` there are, and a
## button's thick lower edge.
func _draw_far(inspector: Inspector, r: Rect2, more: int) -> void:
	var hot := _far_inspector_at(get_local_mouse_position()) == inspector
	draw_rect(r.grow(2.0), S.ink)
	draw_rect(r, S.yellow if hot else Color.WHITE)
	draw_rect(Rect2(r.position.x, r.end.y - S.far_edge, r.size.x, S.far_edge), S.red)
	var side := _side_of(inspector)
	var paper := Rect2(r.position, r.size - Vector2(0.0, S.far_edge))
	draw_texture_rect(S.head_of(inspector.wears()), Rect2(Vector2(paper.position.x + 3.0, paper.get_center().y - S.far_head.y / 2.0), S.far_head), false)
	var tip := Vector2(paper.end.x - S.far_chevron.y - 3.0, paper.get_center().y) + side * S.far_chevron.x / 2.0
	var across := side.orthogonal() * S.far_chevron.y
	draw_polyline(PackedVector2Array([tip - side * S.far_chevron.x + across, tip, tip - side * S.far_chevron.x - across]), S.ink, 5.0, true)
	_draw_target(inspector, r)
	if more > 0:
		var corner := Rect2(Vector2(r.end.x - S.far_more.x * 0.6, r.position.y - S.far_more.y * 0.4), S.far_more)
		Ink.paper(self, corner, S.pink, S.ink)
		draw_string(get_theme_font(&"font", &"Number"), Vector2(corner.position.x, corner.get_center().y + 6.0), "+%d" % more,
				HORIZONTAL_ALIGNMENT_CENTER, corner.size.x, 16, S.ink)
	if inspector.is_asleep:
		_draw_z(Vector2(r.end.x, r.position.y))


## The side of the screen past which he is.
func _side_of(inspector: Inspector) -> Vector2:
	var way := EdgeLabel.way_to(camera, inspector.global_position)
	return Vector2(signf(way.x), 0.0) if absf(way.x) * size.y > absf(way.y) * size.x else Vector2(0.0, signf(way.y))


## Who is out of sight, each side by itself.
func _look_past_edges() -> void:
	_far.clear()
	var sides: Dictionary[Vector2, Array] = {}
	for man: Inspector in inspectors.out + ([appeals.clerk] if appeals.clerk and appeals.clerk.throws() > 0 else []):
		if not man.is_hiding() and not man.is_riding() and hand.held != man and not _is_seen(man):
			sides.get_or_add(_side_of(man), []).append(man)
	for group: Array in sides.values():
		group.sort_custom(func(a: Inspector, b: Inspector) -> bool: return _comes_in(a) < _comes_in(b))
		_far.append(group)


## On how many sides of the screen somebody is out of sight.
func sides_away() -> int:
	return _far.size()


## Seconds until he is at his door.
func _comes_in(man: Inspector) -> float:
	return 0.0 if man.arrived else man.seconds_away()


## One who sleeps has his hat over his eyes, and the god's own colour round his sign; one who gives up is grey, and nothing
## says to lift him.
func _draw_frame(inspector: Inspector, r: Rect2) -> void:
	if inspector.gives_up():
		var grey := Rect2(r.position, S.alert_grab)
		draw_rect(grey, S.gone_paper)
		draw_texture_rect(S.head_of(inspector.wears()), Rect2(grey.position + (grey.size - S.sleep_head) / 2.0, S.sleep_head), false, S.gone_head)
		draw_rect(grey.grow(-S.sign_frame / 2.0), S.muted, false, S.sign_frame)
	if inspector.is_asleep:
		var paper := Rect2(r.position, S.alert_grab)
		draw_rect(paper, Color.WHITE)
		var head := Rect2(paper.position + (paper.size - S.sleep_head) / 2.0, S.sleep_head)
		draw_texture_rect(S.head_of(Inspector.Wear.BARE), head, false)
		var hat := S.hat_over(inspector.wears())
		if hat:   # down over his eyes
			draw_texture_rect(hat, Rect2(head.position + S.sleep_hat_at, S.hat_off_size), false)
		draw_rect(paper.grow(-S.sign_frame / 2.0), S.god_ink, false, S.sign_frame)


## The house he is after, on a plate over the lower edge of his sign `r`: its number, or the first word
## on an office that isn't yours.
func _draw_target(inspector: Inspector, r: Rect2) -> void:
	if inspector.is_asleep:
		_write_plate(null, Rect2(r.position + Vector2((S.alert_grab.x - S.sleep_plate.x) / 2.0, S.alert_grab.y - S.sleep_plate.y * 0.55), S.sleep_plate), _clock())
		return
	if inspector is Clerk or inspector.arrived or inspector.gives_up():
		return
	_write_plate(inspector, Rect2(r.position + Vector2((S.alert_grab.x - S.plate_size.x) / 2.0, S.alert_grab.y - S.plate_size.y * 0.55),
			S.plate_size))


## The house `inspector` is after on a plate over the middle of `r`, as wide as it needs; for none the lavender plate with
## the `clock` of those who sleep.
func _write_plate(inspector: Inspector, r: Rect2, clock := "", large := S.plate_font) -> void:
	if inspector == null:
		draw_rect(r, S.god_paper)
		draw_rect(r, S.god_ink, false, 2.0)
		draw_string(get_theme_font(&"font", &"Number"), Vector2(r.position.x, r.get_center().y + 6.0), clock,
				HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, S.ink)
		return
	var i := districts.index_of(inspector.building)
	var number := districts.number_of(i) if districts.is_yours(i) else 0
	var words := str(number) if number > 0 else districts.name_of(i).get_slice(" ", 0)
	if number == 0:
		var wide := get_theme_font(&"font", &"Number").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 14.0
		r = Rect2(r.get_center().x - wide / 2.0, r.position.y, wide, r.size.y)
	HousePlate.draw_on(self, r, words, number == 0, large)


## How long whoever sleeps still does.
func _clock() -> String:
	var left := ceili(yawns.seconds_left())
	return "%d:%02d" % [floori(left / 60.0), left % 60]


## On tape over his head, in type, behind the smallest part of his disguise.
func _draw_name(inspector: Inspector) -> void:
	var font := get_theme_font(&"font", &"Number")
	var words := inspector.I.disguise_name
	var head := camera.unproject_position(inspector.global_position + HEAD)
	var tape := _name_of(inspector)
	draw_line(Vector2(clampf(head.x, tape.position.x, tape.end.x), minf(tape.end.y, maxf(head.y, tape.position.y))), head, Color.WHITE, 3.0)
	Ink.paper(self, tape, S.yellow if hand.hovered == inspector else S.tape_color, S.ink)
	draw_texture_rect(S.moustache, Rect2(tape.position + Vector2(9.0, (tape.size.y - S.moustache_size.y) / 2.0),
			S.moustache_size), false)
	draw_string(font, tape.position + Vector2(S.moustache_size.x + 18.0, 19.0), words,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)


## Where the tape with the name lies.
func _name_of(inspector: Inspector) -> Rect2:
	var wide := get_theme_font(&"font", &"Number").get_string_size(inspector.I.disguise_name, HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, 16).x + S.moustache_size.x + 28.0
	var head := camera.unproject_position(inspector.global_position + HEAD)
	return heads.off_rings(frame.people.off(frame.outline.off(Rect2(head - Vector2(wide / 2.0, S.alert_above + S.scrap_height + 14.0),
			Vector2(wide, S.scrap_height + 4.0)))))


func _drop_hat(inspector: Inspector, was: Inspector.Wear) -> void:
	var r := sign_of(inspector)
	if not r.has_area():
		return
	_falling.throw(S.hat_off if was == Inspector.Wear.HAT else S.helmet_off, r.position + r.size * Vector2(0.4, 0.25), S.hat_off_size)


## The sign over him falls over, or his head off the card he shares: nobody has to be lifted any more.
func _on_sent_home(inspector: Inspector) -> void:
	_wore.erase(inspector)
	var r := sign_of(inspector)
	if not r.has_area() or _is_small:
		return
	if _near.cell_of(inspector).has_area():
		_falling.throw(S.head_of(Inspector.Wear.BARE), r.get_center(), S.near_head)
	else:
		_falling.topple(S.sign_of(Inspector.Wear.BARE, false), Vector2(r.get_center().x, r.end.y), r.size)


## The inspector whose sign or ring is at `at` on screen, or the clerk, or null.
func _man_at(at: Vector2) -> Node3D:
	if _near.card_at(at):
		return _near.man_at(at)
	for inspector in inspectors.out:
		if inspector.is_hiding():
			if inspector.is_walking() and _is_seen(inspector) and _name_of(inspector).has_point(at):
				return inspector
		elif _is_his(inspector, at):
			return inspector
	return appeals.clerk if appeals.clerk and _is_his(appeals.clerk, at) else null


func _is_his(inspector: Inspector, at: Vector2) -> bool:
	var r := sign_of(inspector)
	if not r.has_area():
		return false
	var off := at - camera.unproject_position(inspector.global_position)
	return (not _is_small or inspector == _grown) and Rect2(r.position, S.alert_grab).has_point(at) \
			or Vector2(off.x, off.y / HeadCards.flatness(camera)).length() <= _ring() and not (_is_small and heads.card_at(at))


## The inspector out of sight whose sign at the edge of the screen is at `at`, or null.
func _far_inspector_at(at: Vector2) -> Node3D:
	for group in _far:
		if is_instance_valid(group[0]) and not sign_of(group[0]).has_area() and _edge_sign_of(group[0]).has_point(at):
			return group[0]
	return null


## Where the sign of an inspector out of sight is: at the edge, on his side.
func _edge_sign_of(inspector: Inspector) -> Rect2:
	var head := inspector.global_position + HEAD
	var at := camera.unproject_position(head)
	if camera.is_position_behind(head):
		at = Vector2(size.x - at.x, size.y)
	var edge := S.alert_grab / 2.0 + Vector2.ONE * S.alert_edge
	var r := Rect2(at.clamp(edge, size - edge) - S.alert_grab / 2.0, S.alert_grab)
	if mission.visible and r.intersects(mission.get_global_rect()):
		r.position.y = mission.foot() + S.frame_gap
	r.position.y = maxf(minf(r.position.y, size.y - S.edge_foot - r.size.y - S.plate_size.y / 2.0), frame.top_over(r))   # over the strip with the keys
	var help := frame.help.button()
	if help.has_area() and r.grow_side(SIDE_BOTTOM, S.plate_size.y / 2.0).grow(S.frame_gap).intersects(help):
		r.position.y = help.position.y - S.frame_gap - S.plate_size.y / 2.0 - r.size.y
	return _slide(r, _side_of(inspector).orthogonal())


## `r` along `edge` until it is off everything that can be pressed.
func _slide(r: Rect2, edge: Vector2) -> Rect2:
	var room := Rect2(Vector2.ONE * S.alert_edge, size - Vector2(S.alert_edge * 2.0, S.alert_edge + S.edge_foot))
	for n in S.far_tries * 2 + 1:
		var there := Rect2(r.position + edge * S.far_step * ceilf(n / 2.0) * (1.0 if n % 2 else -1.0), r.size)
		if n > 0 and (not room.encloses(there) or frame.top_over(there) > there.position.y or mission.visible and there.intersects(mission.get_global_rect())):
			continue
		if not frame.is_on_button(there.grow_side(SIDE_BOTTOM, S.plate_size.y / 2.0)):
			return there
	return r


## Where the sign over `inspector` stands on screen; empty when he is off it.
func sign_of(inspector: Inspector) -> Rect2:
	if not _is_seen(inspector):
		return Rect2()
	var cell := _near.cell_of(inspector)
	return cell if cell.has_area() else _spots.get(inspector, Rect2(_foot_of(inspector) - Vector2(S.alert_size.x / 2.0, S.alert_size.y), S.alert_size))


## The foot of the sign over him, on the screen.
func _foot_of(inspector: Inspector) -> Vector2:
	return camera.unproject_position(inspector.global_position + HEAD) - Vector2(0.0, S.alert_above)


## Where the signs of those who can be lifted are on the screen, and the names of those who pass for neighbours.
func taken() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _is_small:
		out.assign(heads.cards.map(func(one: HeadCards.Card) -> Rect2: return one.rect))
	else:
		out.assign(_near.cards.map(func(one: NearCards.Card) -> Rect2: return one.rect))
		for r: Rect2 in _spots.values():
			out.append(Rect2(r.position, S.alert_grab))
	for inspector in inspectors.out:
		if inspector.is_hiding() and inspector.is_walking() and _is_seen(inspector):
			out.append(_name_of(inspector))
	return out


## Would the sign over somebody stand on `r`, if nothing had moved it.
func would_cover(r: Rect2) -> bool:
	if _is_small:
		return heads.cards.any(func(card: HeadCards.Card) -> bool: return card.rect.intersects(r))
	if _near.cards.any(func(card: NearCards.Card) -> bool: return card.rect.intersects(r)):
		return true
	for inspector in inspectors.out:   # not over _spots: who left it since is freed, and that would end the walk
		if _spots.has(inspector) and Rect2(_foot_of(inspector) - Vector2(S.alert_size.x / 2.0, S.alert_size.y), S.alert_grab).intersects(r):
			return true
	return false


## Those whose signs would lie on each other share a card, and so do those at one door, on top of the post of its house. A
## sign that would lie on another paper stands beside its man instead.
func _place_signs() -> void:
	_look_past_edges()
	_spots.clear()
	_on_post.clear()
	heads.cards.clear()
	_near.clear()
	_seen.clear()
	for man: Inspector in inspectors.out + ([appeals.clerk] if appeals.clerk else []):
		if not man.is_hiding() and not man.is_riding() and _is_seen(man) and hand.held != man and not frame.hanging.shows(man) and not yawns.hides(man):
			_seen.append(man)
	heads.rings.assign(_seen.map(func(man: Inspector) -> Rect2: return heads.ring_of(man, _ring())) + frame.people.rings())
	frame.posts.begin(RoofPosts.Rank.MAN)
	if _is_small:
		_place_heads(_seen)
		return
	var at_doors: Dictionary[Node3D, Array] = {}
	var walking: Array[Inspector] = []
	var alone: Dictionary[Inspector, Rect2] = {}
	for man in _seen:
		if man.arrived and is_instance_valid(man.building):
			at_doors.get_or_add(man.building, []).append(man)
		else:
			walking.append(man)
			alone[man] = Rect2(_foot_of(man) - Vector2(S.alert_size.x / 2.0, S.alert_size.y), S.alert_grab)
	var single: Array[Inspector] = []
	for house in at_doors:
		single.append_array(_hang_on_post(house, at_doors[house]))
	single.append_array(_near.gather(walking, alone))
	for man in single:   # after the cards: they make way
		_place_sign(man)


func _place_heads(men: Array[Inspector]) -> void:
	heads.place(men)
	for card in heads.cards:
		for man in card.men:
			_spots[man] = card.rect
	if _grown and _spots.has(_grown):   # where the card is, so that the hand stays on it
		var r := Rect2(_spots[_grown].get_center() - S.alert_grab / 2.0, S.alert_size)
		r.position.y = maxf(r.position.y, frame.top_over(r))
		_spots[_grown] = r
	else:
		_grown = null


## What the `men` at the door of `house` have over its roof: a card, or for one alone his sign, when other things hang
## there too. Returns those who have none there.
func _hang_on_post(house: Node3D, men: Array) -> Array:
	var top := house.global_position + Vector3.UP * BuildingBox.size_of(house).y / 2.0
	if EdgeLabel.is_out(camera, top):
		return men
	var roof := camera.unproject_position(top)
	if men.size() > 1:
		_near.hang(house, men, roof)
		return []
	var room := S.alert_grab
	var board := frame.posts.at(house, RoofPosts.Rank.MAN, Rect2(roof - Vector2(room.x / 2.0, S.pin_string + room.y), room), roof)
	var shares := frame.posts.shares(house, RoofPosts.Rank.MAN)
	if shares:
		_spots[men[0]] = Rect2(board.position, S.alert_size)
		_on_post[men[0]] = true
	frame.posts.hang(house, RoofPosts.Rank.MAN, board)
	return [] if shares else men


func _place_sign(inspector: Inspector) -> void:
	var r := sign_of(inspector)
	if not r.has_area():
		return
	r.position = frame.outline.off(Rect2(r.position, S.alert_grab)).position
	r.position.y = maxf(r.position.y, frame.top_over(r))
	var others := taken()
	if others.any(Rect2(r.position, S.alert_grab).intersects):
		r.position = heads.beside(_foot_of(inspector), S.alert_grab, inspector.get_instance_id(), others, S.alert_ring, S.near_stick).position
	_spots[inspector] = r


func _is_seen(inspector: Inspector) -> bool:
	var head := inspector.global_position + HEAD
	return not camera.is_position_behind(head) \
			and get_rect().has_point(camera.unproject_position(head) - Vector2(0.0, S.alert_above))

