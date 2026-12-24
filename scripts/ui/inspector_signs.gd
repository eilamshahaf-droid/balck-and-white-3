class_name InspectorSigns
extends Control
## The sign over every man of City Hall's in the street, with his head on it and what he
## wears: from where the player looks he is a few pixels tall. Glove and arrow say that he can
## be lifted, and the sign, or the white ring round him, is the handle; at a door he stands
## in a dark doorway. When something flies off his head it flies off the sign too, and when he
## gives up the sign falls over. Out of sight his sign waits at the edge of the screen. At its
## foot hangs the number of the house he is after, which stands out on its roof while the hand is on
## him. One who passes for a neighbour has none of that until he stands at a door: only his name on
## tape, and that is typed; it is the handle to lift him by.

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

var _wore := {}   # Inspector -> Inspector.Wear when last seen
var _falling: Array[Falling] = []
var _blank := true
var _spots: Dictionary[Inspector, Rect2] = {}   # where their signs stand now


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.handles.append(_man_at)
	hand.papers.append(_far_inspector_at)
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
		_place_signs()
		_light_number()
		queue_redraw()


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
	if appeals.clerk and (_sign_of(appeals.clerk).has_area() or appeals.clerk.throws() > 0):   # else the label on the ribbon says where
		_draw_man(appeals.clerk, S.clerk_sign)
	for thing in _falling:
		draw_set_transform(thing.at, thing.turns * thing.age, Vector2.ONE)
		# A sign turns round its foot, a hat round its middle.
		var from := Vector2(-thing.size.x / 2.0, -thing.size.y * (0.5 if thing.speed != Vector2.ZERO else 1.0))
		draw_texture_rect(thing.texture, Rect2(from, thing.size), false,
				Color(1, 1, 1, clampf((1.0 - thing.age / S.fall_seconds) * 3.0, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO)


## The sign over him and the ring round his feet; out of sight only the sign, at the edge. In
## the hand he needs none.
func _draw_man(inspector: Inspector, texture: Texture2D) -> void:
	if hand.held == inspector:
		return
	var r := _sign_of(inspector)
	if r.has_area():
		draw_set_transform(camera.unproject_position(inspector.global_position), 0.0, Vector2(1.0, _flatness()))
		draw_arc(Vector2.ZERO, S.alert_ring, 0.0, TAU, 40, Color(S.ink, 0.45), S.alert_ring_width + 2.0, true)
		draw_arc(Vector2.ZERO, S.alert_ring, 0.0, TAU, 40, Color.WHITE, S.alert_ring_width, true)
		draw_set_transform(Vector2.ZERO)
	else:
		r = _edge_sign_of(inspector)
	var hot: bool = hand.hovered == inspector or _far_inspector_at(get_local_mouse_position()) == inspector
	var foot := _foot_of(inspector)
	if r.has_area() and _sign_of(inspector).has_area() and absf(r.get_center().x - foot.x) > 1.0:   # beside another
		var from := Vector2(r.get_center().x, r.position.y + S.alert_grab.y - 4.0)
		draw_line(from, foot, S.ink, S.alert_pole + 3.0, true)
		draw_line(from, foot, S.sign_pole, S.alert_pole, true)
		if hot:
			draw_rect(Rect2(r.position, S.alert_grab).grow(4.0), S.yellow)
		var part := texture.get_size() * Vector2(1.0, S.alert_grab.y / S.alert_size.y)
		draw_texture_rect_region(texture, Rect2(r.position, S.alert_grab), Rect2(Vector2.ZERO, part))
		_draw_target(inspector, r)
		return
	if hot:
		draw_rect(Rect2(r.position, S.alert_grab).grow(4.0), S.yellow)
	draw_texture_rect(texture, r, false)
	_draw_target(inspector, r)


## The house he is after, on a plate over the lower edge of his sign `r`: its number, or the first word
## on an office that isn't yours.
func _draw_target(inspector: Inspector, r: Rect2) -> void:
	if inspector is Clerk or inspector.arrived:
		return
	var i := districts.index_of(inspector.building)
	var number := districts.number_of(i) if districts.is_yours(i) else 0
	var words := str(number) if number > 0 else districts.name_of(i).get_slice(" ", 0)
	var wide := S.plate_size.x if number > 0 else get_theme_font(&"font", &"Number").get_string_size(words,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 14.0
	HousePlate.draw_on(self, Rect2(r.position + Vector2((S.alert_grab.x - wide) / 2.0, S.alert_grab.y - S.plate_size.y * 0.55),
			Vector2(wide, S.plate_size.y)), words, number == 0)


## On tape over his head, in type, behind the smallest part of his disguise.
func _draw_name(inspector: Inspector) -> void:
	var font := get_theme_font(&"font", &"Number")
	var words := inspector.I.disguise_name
	var head := camera.unproject_position(inspector.global_position + HEAD)
	var tape := _name_of(inspector)
	draw_line(Vector2(head.x, tape.end.y), head, Color.WHITE, 3.0)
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
	return Rect2(head - Vector2(wide / 2.0, S.alert_above + S.scrap_height + 14.0), Vector2(wide, S.scrap_height + 4.0))


func _drop_hat(inspector: Inspector, was: Inspector.Wear) -> void:
	var r := _sign_of(inspector)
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
	var r := _sign_of(inspector)
	if not r.has_area():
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
	var r := _sign_of(inspector)
	if not r.has_area():
		return false
	var off := at - camera.unproject_position(inspector.global_position)
	return Rect2(r.position, S.alert_grab).has_point(at) \
			or Vector2(off.x, off.y / _flatness()).length() <= S.alert_ring


## The inspector out of sight whose sign at the edge of the screen is at `at`, or null.
func _far_inspector_at(at: Vector2) -> Node3D:
	for inspector in inspectors.out:
		if not inspector.is_hiding() and not _sign_of(inspector).has_area() and _edge_sign_of(inspector).has_point(at):
			return inspector
	if appeals.clerk and appeals.clerk.throws() > 0 and not _sign_of(appeals.clerk).has_area() \
			and _edge_sign_of(appeals.clerk).has_point(at):
		return appeals.clerk
	return null


## Where the sign of an inspector out of sight is: at the edge, on his side.
func _edge_sign_of(inspector: Inspector) -> Rect2:
	var head := inspector.global_position + HEAD
	var at := camera.unproject_position(head)
	if camera.is_position_behind(head):
		at = Vector2(size.x - at.x, size.y)
	var edge := S.alert_size / 2.0 + Vector2.ONE * S.alert_edge
	var r := Rect2(at.clamp(edge, size - edge) - S.alert_size / 2.0, S.alert_size)
	if mission.visible and r.intersects(mission.get_global_rect()):
		r.position.y = mission.foot() + S.frame_gap
	return r


## Where the sign over `inspector` stands on screen; empty when he is off it.
func _sign_of(inspector: Inspector) -> Rect2:
	if not _is_seen(inspector):
		return Rect2()
	return _spots.get(inspector, Rect2(_foot_of(inspector) - Vector2(S.alert_size.x / 2.0, S.alert_size.y), S.alert_size))


## The foot of the sign over him, on the screen.
func _foot_of(inspector: Inspector) -> Vector2:
	return camera.unproject_position(inspector.global_position + HEAD) - Vector2(0.0, S.alert_above)


## Signs that would lie on each other stand side by side, each next one half a sign higher.
func _place_signs() -> void:
	_spots.clear()
	for inspector in inspectors.out:
		if not inspector.is_hiding():
			_place_sign(inspector)
	if appeals.clerk:
		_place_sign(appeals.clerk)


func _place_sign(inspector: Inspector) -> void:
	var r := _sign_of(inspector)
	if not r.has_area():
		return
	r.position = frame.outline.off(Rect2(r.position, S.alert_grab)).position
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


## How flat a ring on the ground looks from here.
func _flatness() -> float:
	return maxf(absf(camera.global_basis.z.y), 0.2)
