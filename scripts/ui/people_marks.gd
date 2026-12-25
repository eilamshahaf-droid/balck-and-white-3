class_name PeopleMarks
extends Control
## Marks over the people who matter out in the street: a red push pin over every Rep (it
## never means anything else), a gold ring round the Fixer, and a scrap of tape with the name of the Fixer or the
## Secretary while the hand is on them, or while they speak or ask something. A Fixer on his way to an office has a sign: he
## can be lifted, and when he will be there; from high up it is only his head on a small kraft card, until the hand is on it.

const S: UiSettings = preload("res://data/ui.tres")
const U: UnitSettings = preload("res://data/units.tres")
const CHEST := 1.2

@export var population: Population
@export var camera: Camera3D
@export var breaches: Breaches
@export var hand: GodHand
@export var quiet: QuietWatch
@export var frame: DeskFrame

var _marked: Array[Resident] = []
var _names: Dictionary[Resident, Rect2] = {}   # where they lie on the screen
var _timer := 0.0
var _walks: Resident   # who has the words that he could be carried
var _told: Resident
var _tells := -1.0   # seconds that what a pin means still stands there; below 0 before the first time


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.handles.append(_named_at)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = S.refresh
		_look()
	if _tells > 0.0:
		_tells = maxf(_tells - delta, 0.0)
	# They walk, and the camera moves under them.
	queue_redraw()


## Who has a mark: nobody behind a building, as a pin on a roof would say that a Rep is
## at work on it. Only a Fixer keeps his while he is out, so he can be found, and the Secretary
## with a hand up.
func _look() -> void:
	_marked.clear()
	var space := camera.get_world_3d().direct_space_state
	for r in population.residents:
		if r.rank <= Resident.Rank.BELIEVER or not is_instance_valid(r.body):
			continue
		if not _asks(r) and (r.rank != Resident.Rank.AGENT or breaches.is_at_work(r)):
			# To the chest: a pin held high clears a roof that hides the one it is about.
			var chest := r.body.global_position + Vector3.UP * CHEST
			var sight := PhysicsRayQueryParameters3D.create(camera.global_position, chest, 1)
			if space.intersect_ray(sight):
				continue
		_marked.append(r)
	_look_for_walk()


## Is `r` a Fixer on his way to an office.
func _is_on_way(r: Resident) -> bool:
	return r.rank == Resident.Rank.AGENT and r.body.on_errand and not r.body.errand_arrived


## Once in a game, on the first long walk, his sign says that the hand is faster.
func _look_for_walk() -> void:
	if _walks and (not is_instance_valid(_walks.body) or not _is_on_way(_walks)):
		_walks = null
		breaches.knows_carrying = true
	if _walks or breaches.knows_carrying:
		return
	for r in _marked:
		if _is_on_way(r) and r.body.errand_seconds() > S.way_carry_from:
			_walks = r


## Would `r` hide a Fixer's name or sign.
func hides_fixer(r: Rect2) -> bool:
	for who in _names:
		if who.rank == Resident.Rank.AGENT and _names[who].intersects(r):
			return true
	return false


## Where the names and signs of those who can be lifted lie: no paper may.
func taken() -> Array[Rect2]:
	return Array(_names.values(), TYPE_RECT2, &"", null)


## `r` moved up until it is off the names of the player's own and off where those stand who can be lifted: whoever
## can be taken is never under a label.
func off(r: Rect2) -> Rect2:
	for who in _marked:
		if not is_instance_valid(who.body) or who.rank not in [Resident.Rank.MISSIONARY, Resident.Rank.AGENT] \
				or not _on_screen(who.body.global_position):
			continue
		var foot := camera.unproject_position(who.body.global_position)
		var stands := Rect2(foot, Vector2.ZERO).expand(camera.unproject_position(_head(who))).grow(S.pin_near)
		if _names.has(who):
			stands = stands.merge(_names[who])
		if stands.intersects(r):
			r.position.y = stands.position.y - r.size.y - 4.0
	return r


## The rings of the player's own people on the screen.
func rings() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for r in _marked:
		if _has_ring(r):
			out.append(frame.signs.heads.ring_of(r.body, _ring()))
	return out


func _has_ring(r: Resident) -> bool:
	return r.rank == Resident.Rank.AGENT and is_instance_valid(r.body) and _on_screen(r.body.global_position) and not frame.hanging.shows(r.body)


func _ring() -> float:
	return S.high_ring if frame.is_high else S.alert_ring


## Whose name is at `at`.
func _named_at(at: Vector2) -> Node3D:
	for r in _names:
		if _names[r].has_point(at) and is_instance_valid(r.body):
			return r.body
	return null


func _head(r: Resident) -> Vector3:
	return r.body.global_position + Vector3.UP * U.mark_lift


func _draw_rings(low: CanvasItem) -> void:
	var caught := hand.hovered as Citizen
	if caught and caught.resident and caught.resident.rank > Resident.Rank.BELIEVER and hand.held == null:
		InspectorSigns.draw_ring_on(low, camera, caught.global_position, true, S.own_ring, _ring())
	for r in _marked:
		if _has_ring(r) and r.body != caught:
			InspectorSigns.draw_ring_on(low, camera, r.body.global_position, false, S.own_ring, _ring())


func _draw() -> void:
	var scraps: Array[Rect2] = []
	_names.clear()
	UnderPaper.add(self, _draw_rings)
	var hanging := frame.hanging.rect().grow(S.pin_near)   # nothing is written under who hangs there
	for r in _marked:
		if is_instance_valid(r.body) and r.rank != Resident.Rank.MISSIONARY and _on_screen(r.body.global_position) \
				and not frame.hanging.shows(r.body) and not hanging.has_point(camera.unproject_position(r.body.global_position)):
			if _is_on_way(r):
				scraps.append(_draw_way(r))
				_names[r] = scraps[-1]
				continue
			if not _is_named(r):
				continue
			scraps.append(_draw_scrap(camera.unproject_position(r.body.global_position), _title_of(r),
					S.yellow if _asks(r) else S.tape_color, scraps))
			_names[r] = scraps[-1]
	var pin := S.pin_texture.get_size() * (S.head_pin / S.pin_texture.get_width())
	for r in _marked:
		if not is_instance_valid(r.body) or r.rank != Resident.Rank.MISSIONARY or not _on_screen(_head(r)) \
				or frame.hanging.shows(r.body):
			continue
		var spot := Rect2(camera.unproject_position(_head(r)) - Vector2(pin.x / 2.0, pin.y), pin)
		for scrap in scraps:   # off somebody else's name, to the nearer side
			if spot.intersects(scrap):
				spot.position.x = scrap.end.x if spot.get_center().x > scrap.get_center().x \
						else scrap.position.x - pin.x
		draw_texture_rect(S.pin_texture, spot, false)
		if _tells < 0.0 and spot.grow(S.pin_near).has_point(get_local_mouse_position()):
			_tells = S.pin_seconds
			_told = r
		if _tells > 0.0 and r == _told:
			_draw_told(spot)


## Is there anything to read under `r`.
func _is_named(r: Resident) -> bool:
	return hand.hovered == r.body or _asks(r) or r.body.down_seconds() > 0.0 or frame.mission.said.who_speaks() == r.body


## The sign over a Fixer on his way, on a stick, and the ring round his feet.
func _draw_way(r: Resident) -> Rect2:
	var number := get_theme_font(&"font", &"Number")
	var head := camera.unproject_position(_head(r))
	var hot := hand.hovered == r.body
	var card := Rect2(head - Vector2(S.way_sign.x / 2.0, S.way_sign.y + S.way_sign_up), S.way_sign)
	var foot := camera.unproject_position(r.body.global_position)
	if frame.is_high:
		var room := card.size if r == _walks else Vector2(S.high_head + 8.0, S.high_head + S.high_foot + 4.0)
		var small := frame.signs.heads.beside(foot, room, r.body.get_instance_id(), frame.signs.taken())
		if not hot and r != _walks:
			HeadCards.draw_stick(self, camera, small, foot)
			HeadCards.draw_card(self, small, [S.icon(UiIcon.Kind.FIXER)], S.help_kraft, S.own_foot, false)
			return small
		card.position = small.get_center() - card.size / 2.0
	else:
		card = frame.posts.clear(frame.outline.off(card))
	card.position.y = maxf(card.position.y, frame.top_over(card))
	HeadCards.draw_pole(self, card.get_center(), head, S.alert_pole)
	if r == _walks and not frame.tools.is_open():   # his cards say that he is on his way
		var words := get_theme_font(&"font", &"Label")
		var wide := words.get_string_size(S.way_carry, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x + 28.0
		var scrap := Rect2(card.end.x + 12.0, card.position.y - 4.0, wide, 32.0)
		if scrap.end.x > size.x - S.frame_edge:
			scrap.position.x = card.position.x - wide - 12.0
		Ink.torn(self, scrap, S.tape_color)
		draw_string(words, scrap.position + Vector2(14.0, 22.0), S.way_carry, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, S.ink)
	card = Ink.button(self, card, S.yellow if hot else Color.WHITE, hot)
	var top := card.position.y + 6.0
	var tall := card.size.y - 42.0
	UiIcon.draw_on(self, UiIcon.Kind.FIXER, Rect2(card.get_center().x - tall * 1.5 - 6.0, top, tall, tall))
	UiIcon.draw_on(self, UiIcon.Kind.HAND, Rect2(card.get_center().x - tall * 0.4, top, tall, tall))
	var arrow := Vector2(card.get_center().x + tall + 6.0, top + 2.0)
	draw_line(arrow, arrow + Vector2(0.0, tall - 4.0), S.ink, 4.0)
	draw_polyline(PackedVector2Array([arrow + Vector2(-9.0, 11.0), arrow, arrow + Vector2(9.0, 11.0)]), S.ink, 4.0)
	var strip := Rect2(card.position.x + 6.0, card.end.y - 32.0, card.size.x - 12.0, 26.0)
	draw_rect(strip, S.tape_color)
	draw_string(number, Vector2(strip.position.x, strip.end.y - 7.0), S.way_there % maxi(ceili(r.body.errand_seconds()), 1),
			HORIZONTAL_ALIGNMENT_CENTER, strip.size.x, 16, S.ink)
	return card


## What a pin means, beside the one at `spot`.
func _draw_told(spot: Rect2) -> void:
	var font := get_theme_font(&"font", &"Label")
	var wide := 0.0
	for line in S.pin_words:
		wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x)
	var tall := S.pin_words.size() * 21.0 + 14.0
	var note := frame.inside(Rect2(spot.end.x + 8.0, spot.get_center().y - tall / 2.0, wide + 24.0, tall), -Vector2.ONE * 1000.0)
	Ink.paper(self, note, S.tape_color)
	for k in S.pin_words.size():
		draw_string(font, note.position + Vector2(12.0, 22.0 + k * 21.0), S.pin_words[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)


func _title_of(r: Resident) -> String:
	if r.body.down_seconds() > 0.0:
		return S.lies_words % ceili(r.body.down_seconds())
	return S.quiet_words % U.title(r.rank) if _asks(r) else U.title(r.rank)


## The Secretary with a hand up.
func _asks(r: Resident) -> bool:
	return r == population.priest and quiet.is_asking()


func _on_screen(p: Vector3) -> bool:
	return not camera.is_position_behind(p) and get_rect().has_point(camera.unproject_position(p))


## A name on the street under the feet at `at`, clear of the building behind them and
## under the names already there (`others`).
func _draw_scrap(at: Vector2, line: String, color: Color, others: Array[Rect2]) -> Rect2:
	var font := get_theme_font(&"font", &"Label")
	var wide := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 18.0
	var scrap := Rect2(at + Vector2(-wide / 2.0, S.scrap_below), Vector2(wide, S.scrap_height))
	for other in others:
		if scrap.intersects(other):
			scrap.position.y = other.end.y + 2.0
	scrap = frame.outline.off(scrap)
	if frame.is_under_sign(scrap):
		return Rect2()
	Ink.paper(self, scrap, color)
	draw_string(font, scrap.position + Vector2(9.0, 17.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)
	return scrap
