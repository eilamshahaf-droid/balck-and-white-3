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
## him. One who passes for a neighbour has none of that until he stands at a door: only his name on
## tape, and that is typed; it is the handle to lift him by. Whoever sleeps (Yawns) has a lavender frame, and
## how long he still does in place of the number.
## From high up they are only heads on small cards (HeadCards) once the player knows how to lift one: a click on a card
## flies there, his ring lifts him as ever, and under the hand the card of one man is his whole sign again.

const S: UiSettings = preload("res://data/ui.tres")
const HEAD := Vector3(0.0, 2.2, 0.0)

## Something that falls off the screen: a hat, or a whole sign round the foot of its stick.
class Falling:
	var texture: Texture2D
	var at: Vector2
	var size: Vector2
	var speed: Vector2
	var turns := 0.0   # radians a second
	var age := 0.0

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
var _falling: Array[Falling] = []
var _blank := true
var _spots: Dictionary[Inspector, Rect2] = {}   # where their signs stand now,
var _on_post := {}   # and those that hang on the post of the house they are at (used as a set)
## What they have instead of signs from high up, and where everybody's rings are.
var heads: HeadCards

var _is_small := false   # they have that now
var _grown: Inspector    # and he is the one under the hand, with his whole sign
var _far: Array[Array] = []   # those out of sight, each side of the screen by itself, the first to be at his door first


func _ready() -> void:
	heads = HeadCards.new(frame, camera)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.handles.append(_man_at)
	hand.papers.append(_far_inspector_at)
	hand.papers.append(_head_at)
	hand.tapped.connect(_on_tapped)
	inspectors.sent_home.connect(_on_sent_home)


func _process(delta: float) -> void:
	for k in range(_falling.size() - 1, -1, -1):
		var thing := _falling[k]
		thing.age += delta
		thing.speed.y += S.fall_speed_up * delta
		thing.at += thing.speed * delta
		if thing.age > S.fall_seconds:
			_falling.remove_at(k)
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
	for inspector in inspectors.out:
		if not inspector.is_hiding():
			_draw_man(inspector, S.sign_of(inspector.wears(), inspector.arrived))
		elif inspector.is_walking() and _is_seen(inspector):
			_draw_name(inspector)
	if appeals.clerk and (sign_of(appeals.clerk).has_area() or appeals.clerk.throws() > 0):   # else the label on the ribbon says where
		_draw_man(appeals.clerk, S.clerk_sign)
	if _is_small:
		_draw_heads()
	for thing in _falling:
		draw_set_transform(thing.at, thing.turns * thing.age, Vector2.ONE)
		# A sign turns round its foot, a hat round its middle.
		var from := Vector2(-thing.size.x / 2.0, -thing.size.y * (0.5 if thing.speed != Vector2.ZERO else 1.0))
		draw_texture_rect(thing.texture, Rect2(from, thing.size), false,
				Color(1, 1, 1, clampf((1.0 - thing.age / S.fall_seconds) * 3.0, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO)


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
		for man in card.men:
			faces.append(S.head_of(man.wears()))
		HeadCards.draw_card(self, card.rect, faces, S.god_paper if card.men.all(func(man: Inspector) -> bool: return man.is_asleep) else Color.WHITE,
				S.red, card.rect.has_point(mouse) and _grown == null)
		if card.men.any(_has_z):
			_draw_z(Vector2(card.rect.end.x, card.rect.position.y))
	if _grown:
		var r := _spots[_grown]
		_draw_sign(_grown, S.clerk_sign if _grown is Clerk else S.sign_of(_grown.wears(), _grown.arrived), r)
		if _has_z(_grown):
			_draw_z(Vector2(r.position.x + S.alert_grab.x, r.position.y))


## Does he sleep, or would he if the god's yawn fell now.
func _has_z(man: Inspector) -> bool:
	return man.is_asleep or yawns.state in [Yawns.State.HELD, Yawns.State.FALLING] and yawns.reaches(man)


## The sign over him and the ring round his feet; out of sight only the sign, at the edge. In
## the hand he needs none.
func _draw_man(inspector: Inspector, texture: Texture2D) -> void:
	if hand.held == inspector or frame.hanging.shows(inspector) or yawns.hides(inspector):
		return
	var r := sign_of(inspector)
	if r.has_area():
		_draw_ring(inspector)
	else:
		for group in _far:
			if group[0] == inspector:
				_draw_far(inspector, _edge_sign_of(inspector), group.size() - 1)
		return
	if _is_small:
		return   # his card comes after all rings
	var lean := _lean(inspector)
	if lean != 0.0:   # the ring of the yawn runs past it
		draw_set_transform_matrix(Transform2D(0.0, _foot_of(inspector)) * Transform2D(lean, Vector2.ZERO) * Transform2D(0.0, -_foot_of(inspector)))
	_draw_sign(inspector, texture, r)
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


func _draw_ring(inspector: Inspector) -> void:
	draw_ring_on(self, camera, inspector.global_position, hand.hovered == inspector, Color.WHITE, _ring())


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
	if (_on_post.has(inspector) or absf(r.get_center().x - foot.x) > 1.0):   # beside another
		var from := Vector2(r.get_center().x, r.position.y + S.alert_grab.y - 4.0)
		if _on_post.has(inspector):
			var house := inspector.building
			foot = frame.posts.foot_of(house, RoofPosts.Rank.MAN, camera.unproject_position(
					house.global_position + Vector3.UP * BuildingBox.size_of(house).y / 2.0))
		draw_line(from, foot, S.ink, S.alert_pole + 3.0, true)
		draw_line(from, foot, S.sign_pole, S.alert_pole, true)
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
		if not man.is_hiding() and hand.held != man and not _is_seen(man):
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


## One who sleeps has his hat over his eyes, and the god's own colour round his sign.
func _draw_frame(inspector: Inspector, r: Rect2) -> void:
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
		_draw_clock(Rect2(r.position + Vector2((S.alert_grab.x - S.sleep_plate.x) / 2.0, S.alert_grab.y - S.sleep_plate.y * 0.55), S.sleep_plate))
		return
	if inspector is Clerk or inspector.arrived:
		return
	var i := districts.index_of(inspector.building)
	var number := districts.number_of(i) if districts.is_yours(i) else 0
	var words := str(number) if number > 0 else districts.name_of(i).get_slice(" ", 0)
	var wide := S.plate_size.x if number > 0 else get_theme_font(&"font", &"Number").get_string_size(words,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 14.0
	HousePlate.draw_on(self, Rect2(r.position + Vector2((S.alert_grab.x - wide) / 2.0, S.alert_grab.y - S.plate_size.y * 0.55),
			Vector2(wide, S.plate_size.y)), words, number == 0)


## How long he sleeps.
func _draw_clock(plate: Rect2) -> void:
	var left := ceili(yawns.seconds_left())
	draw_rect(plate, S.god_paper)
	draw_rect(plate, S.god_ink, false, 2.0)
	draw_string(get_theme_font(&"font", &"Number"), Vector2(plate.position.x, plate.get_center().y + 6.0),
			"%d:%02d" % [floori(left / 60.0), left % 60], HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 16, S.ink)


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
	var hat := Falling.new()
	hat.texture = S.hat_off if was == Inspector.Wear.HAT else S.helmet_off
	hat.size = S.hat_off_size
	hat.at = r.position + Vector2(r.size.x * 0.4, r.size.y * 0.25)
	hat.speed = Vector2(S.hat_off_speed.x * (1.0 if randf() < 0.5 else -1.0), S.hat_off_speed.y)
	hat.turns = S.hat_off_turns
	_falling.append(hat)


## The sign over him falls over: nobody has to be lifted any more.
func _on_sent_home(inspector: Inspector) -> void:
	_wore.erase(inspector)
	var r := sign_of(inspector)
	if not r.has_area() or _is_small:
		return
	var pole := Falling.new()
	pole.texture = S.sign_of(Inspector.Wear.BARE, false)
	pole.size = r.size
	pole.at = Vector2(r.get_center().x, r.end.y)
	pole.turns = S.sign_falls
	_falling.append(pole)


## The inspector whose sign or ring is at `at` on screen, or the clerk, or null.
func _man_at(at: Vector2) -> Node3D:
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
	return r


## Where the sign over `inspector` stands on screen; empty when he is off it.
func sign_of(inspector: Inspector) -> Rect2:
	if not _is_seen(inspector):
		return Rect2()
	return _spots.get(inspector, Rect2(_foot_of(inspector) - Vector2(S.alert_size.x / 2.0, S.alert_size.y), S.alert_size))


## The foot of the sign over him, on the screen.
func _foot_of(inspector: Inspector) -> Vector2:
	return camera.unproject_position(inspector.global_position + HEAD) - Vector2(0.0, S.alert_above)


## Where the signs of those who can be lifted are on the screen, and the names of those who pass for neighbours.
func taken() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _is_small:
		out.assign(heads.cards.map(func(one: HeadCards.Card) -> Rect2: return one.rect))
	else:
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
	for inspector in inspectors.out:   # not over _spots: who left it since is freed, and that would end the walk
		if _spots.has(inspector) and Rect2(_foot_of(inspector) - Vector2(S.alert_size.x / 2.0, S.alert_size.y), S.alert_grab).intersects(r):
			return true
	return false


## Signs that would lie on each other stand side by side, each next one half a sign higher; those of who is at
## a door hang on top of its house's post, when anything else hangs there.
func _place_signs() -> void:
	_look_past_edges()
	_spots.clear()
	_on_post.clear()
	heads.cards.clear()
	var seen: Array[Inspector] = []
	for man: Inspector in inspectors.out + ([appeals.clerk] if appeals.clerk else []):
		if not man.is_hiding() and _is_seen(man) and hand.held != man and not frame.hanging.shows(man) and not yawns.hides(man):
			seen.append(man)
	heads.rings.assign(seen.map(func(man: Inspector) -> Rect2: return heads.ring_of(man, _ring())) + frame.people.rings())
	frame.posts.begin(RoofPosts.Rank.MAN)
	if _is_small:
		_place_heads(seen)
		return
	var at_doors: Dictionary[Node3D, Array] = {}
	for man: Inspector in inspectors.out + ([appeals.clerk] if appeals.clerk else []):
		if man.arrived and not man.is_hiding() and is_instance_valid(man.building) and _is_seen(man):
			at_doors.get_or_add(man.building, []).append(man)
	for house in at_doors:
		_hang_on_post(house, at_doors[house])
	for inspector in inspectors.out:
		if not inspector.is_hiding() and not _on_post.has(inspector):
			_place_sign(inspector)
	if appeals.clerk and not _on_post.has(appeals.clerk):
		_place_sign(appeals.clerk)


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


func _hang_on_post(house: Node3D, men: Array) -> void:
	var top := house.global_position + Vector3.UP * BuildingBox.size_of(house).y / 2.0
	if EdgeLabel.is_out(camera, top):
		return
	var roof := camera.unproject_position(top)
	var step := S.alert_grab.x + S.frame_gap
	var room := Vector2(step * men.size() - S.frame_gap, S.alert_grab.y)
	var board := frame.posts.at(house, RoofPosts.Rank.MAN, Rect2(roof - Vector2(room.x / 2.0, S.pin_string + room.y), room), roof)
	if frame.posts.shares(house, RoofPosts.Rank.MAN):
		for k in men.size():
			_spots[men[k]] = Rect2(board.position + Vector2(step * k, 0.0), S.alert_size)
			_on_post[men[k]] = true
	frame.posts.hang(house, RoofPosts.Rank.MAN, board)


func _place_sign(inspector: Inspector) -> void:
	var r := sign_of(inspector)
	if not r.has_area():
		return
	r.position = frame.outline.off(Rect2(r.position, S.alert_grab)).position
	r.position.y = maxf(r.position.y, frame.top_over(r))
	var over := true
	while over:
		over = false
		for other: Rect2 in _spots.values():
			if Rect2(r.position, S.alert_grab).intersects(Rect2(other.position, S.alert_grab)):
				r.position = Vector2(other.end.x + S.frame_gap, other.position.y - S.alert_grab.y / 2.0)
				over = true
	_spots[inspector] = r


func _is_seen(inspector: Inspector) -> bool:
	var head := inspector.global_position + HEAD
	return not camera.is_position_behind(head) \
			and get_rect().has_point(camera.unproject_position(head) - Vector2(0.0, S.alert_above))

