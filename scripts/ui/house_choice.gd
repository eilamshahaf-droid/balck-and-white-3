class_name HouseChoice
extends Control
## "One house comes along. Which?": between the certificate and the next district (Farewell). The desk is gone.
## Under the hand the people of a house of the player's run out and pick it up, and its tag says what it brings; a click
## on it, or on the tag's button, takes it. Then they carry it out of the picture; a click skips that.

## House `index` was taken, or -1 for none.
signal chosen(index: int)
## They are out of the picture.
signal gone

const S: AlongSettings = preload("res://data/along.tres")
const U: UiSettings = preload("res://data/ui.tres")
const Sfx := preload("res://scripts/sfx.gd")
const TAG_LINE := 26.0
const TAG_LEFT := 18.0

var districts: Districts
var rooms: Rooms
var economy: Economy
var rig: GodCamera
var hand: GodHand
var how := Carried.How.FREEDOM

var _can: Array[int] = []    # the houses that can come
var _loved := -1             # the one with the photograph
var _over := -1              # the one in the air
var _on_home := false        # the hand is on the headquarters
var _away := 0.0             # seconds the hand has been off it
var _is_leaving := false
var _carriers: Carriers
var _lift: Tween
var _walk: Tween
var _finger := Node3D.new()  # what hangs from the hand: with it, nothing else can be lifted or opened
var _tag := Control.new()
var _take := Button.new()
var _light := Button.new()

@onready var _marker: Font = get_theme_font(&"font", &"Heading")
@onready var _type: Font = get_theme_font(&"font", &"Label")
@onready var _pen: Font = get_theme_font(&"font", &"Handwriting")


func _init(all: Districts, kinds: Rooms, sums: Economy, camera: GodCamera, glove: GodHand) -> void:
	districts = all
	rooms = kinds
	economy = sums
	rig = camera
	hand = glove


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list()
	if _can.is_empty():
		_go_light.call_deferred()
		return
	add_child(_finger)
	hand.carried = _finger
	hand.carried_to.connect(_on_click)
	_tag.size = S.tag_size
	_tag.visible = false
	_tag.draw.connect(_draw_tag)
	add_child(_tag)
	_take.text = S.take
	_take.theme_type_variation = &"YellowButton"
	_take.add_theme_font_size_override(&"font_size", 18)
	_take.pressed.connect(func() -> void: _set_out(_over))
	_tag.add_child(_take)
	_light.text = S.light
	_light.theme_type_variation = &"KraftButton"
	_light.custom_minimum_size = S.light_size
	_light.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_light.offset_left = -S.light_size.x - S.light_at.x
	_light.offset_top = -S.light_size.y - S.light_at.y
	_light.offset_right = -S.light_at.x
	_light.offset_bottom = -S.light_at.y
	_light.pressed.connect(_go_light)
	add_child(_light)
	rig.target_pitch = deg_to_rad(S.pitch)
	var ahead := Vector3(-sin(rig.target_yaw), 0.0, -cos(rig.target_yaw)) * S.looks_beyond
	rig.fly_to(districts.buildings[_loved].global_position + ahead, false, S.away)


func _exit_tree() -> void:
	_let_go()


## Every ordinary house whose rooms the player planned, and the one with the most time spent on it.
func _list() -> void:
	var most := -1.0
	for building in districts.planned_buildings():
		var i := districts.index_of(building)
		var layout := rooms.layout_of(i)
		if i == districts.headquarters or districts.is_office(i) or districts.is_guest(i) or layout.is_untouched():
			continue
		_can.append(i)
		var love := layout.looked_at + layout.pieces.size() * S.room_is_worth
		if love > most:
			most = love
			_loved = i


## The houses that can come along (for the tests), the best loved one first.
func houses() -> Array[int]:
	var out := _can.duplicate()
	out.erase(_loved)
	out.push_front(_loved)
	return out


func _process(delta: float) -> void:
	if _is_leaving:
		if _carriers and not rig.is_flying():   # the camera goes along a little
			rig.target_pivot = _carriers.stands().lerp(_carriers.is_over(), S.goes_along)
		return
	var on_button := get_viewport().gui_get_hovered_control() != null
	Pointer.ask(self, on_button)
	var at := get_global_mouse_position()
	var under := districts.index_of(hand.pointed_part) if hand.pointed_part else -1
	_on_home = under == districts.headquarters and not on_button
	var stays := on_button or _over >= 0 and (_tag.get_rect().grow(S.tag_gap).has_point(at) or _is_near(at))
	if under != _over and _can.has(under) and not on_button and not (_over >= 0 and _tag.get_rect().has_point(at)):
		_pick_up(under)
	elif stays:
		_away = 0.0
	elif _over >= 0:
		_away += delta
		if _away > S.waits_for_hand:
			_put_down()
	_place_tag()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _is_leaving and event is InputEventMouseButton and event.pressed or event is InputEventKey and event.pressed and _is_leaving:
		get_viewport().set_input_as_handled()
		_end()


func _on_click(building: Node3D) -> void:
	var index := districts.index_of(building) if building else -1
	if _is_leaving:
		_end()
	elif _can.has(index):
		_pick_up(index)
		_set_out(index)


# --- In the hands of its people ---

func _pick_up(index: int) -> void:
	if index == _over:
		return
	_put_down()
	_over = index
	_away = 0.0
	_carriers = Carriers.new(districts)
	districts.city.add_child(_carriers)
	_carriers.take(index, how)
	_lift = create_tween()
	_lift.tween_property(_carriers, ^"up", 1.0, S.lifts).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play(get_tree(), districts.buildings[index].global_position, &"cloth")
	_tag.queue_redraw()


func _put_down() -> void:
	if _over < 0:
		return
	_over = -1
	_lift.kill()
	var old := _carriers
	_carriers = null
	var down := old.create_tween()   # it goes on after this is gone
	down.tween_property(old, ^"up", 0.0, S.lets_down).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	down.tween_callback(old.leave)
	down.tween_callback(old.queue_free)


## Is the hand still where the house stands or hangs: what is under it now is only the street.
func _is_near(at: Vector2) -> bool:
	var box := _on_screen(_over)
	return box.size() > 2 and Geometry2D.is_point_in_polygon(at, box)


## The outline of house `index` on the screen from the ground up, wherever it hangs.
func _on_screen(index: int) -> PackedVector2Array:
	var building := districts.buildings[index]
	var half := BuildingBox.size_of(building) / 2.0
	var corners := PackedVector2Array()
	for x: float in [-half.x, half.x]:
		for z: float in [-half.z, half.z]:
			for y: float in [half.y, -half.y - S.tall]:
				var there := building.global_transform * Vector3(x, y, z)
				if rig.camera.is_position_behind(there):
					return PackedVector2Array()
				corners.append(rig.camera.unproject_position(there))
	return Geometry2D.convex_hull(corners)


# --- On the way ---

func _go_light() -> void:
	_is_leaving = true
	_put_down()
	_let_go()
	chosen.emit(-1)
	_end()


## They walk off with house `index`.
func _set_out(index: int) -> void:
	if _is_leaving:
		return
	_is_leaving = true
	chosen.emit(index)
	_lift.kill()
	_carriers.leave()
	_carriers.take(index, how, Carriers.Trip.LEAVES)
	_carriers.up = 1.0
	Pointer.ask(self, false)
	_tag.visible = false
	_light.visible = false
	queue_redraw()
	rig.look_through_to(districts.buildings[index])
	rig.face(districts.buildings[index], S.watch_away, S.asides, S.pitches)
	Voice.say_as(self, &"secretary", S.shouts_free if how == Carried.How.FREEDOM else S.shouts_control, Voice.When.NOW)
	_walk = create_tween()
	_walk.tween_property(_carriers, ^"gone", _carriers.to_street() + S.walks_to, S.walks).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_walk.tween_callback(_end)


func _end() -> void:
	if _walk:
		_walk.pause()
	if is_processing():
		set_process(false)
		gone.emit()


func _let_go() -> void:
	Pointer.ask(self, false)
	if hand.carried == _finger:
		hand.carried = null


# --- What is written ---

## Beside its house, the button in reach.
func _place_tag() -> void:
	_tag.visible = _over >= 0
	if _over < 0:
		return
	var box := Rect2(_on_screen(_over)[0], Vector2.ZERO) if _on_screen(_over).size() > 0 else Rect2()
	for p in _on_screen(_over):
		box = box.expand(p)
	var left := box.position.x - S.tag_gap - _tag.size.x
	var room := get_viewport_rect().grow(-U.frame_edge)
	_tag.position = Vector2(left if left >= room.position.x else box.end.x + S.tag_gap, box.get_center().y - _tag.size.y / 2.0) \
			.clamp(room.position, room.end - _tag.size)
	_take.position = Vector2(TAG_LEFT, _tag.size.y - 52.0)
	_take.size = Vector2(_tag.size.x - TAG_LEFT * 2.0, 38.0)


func _draw_tag() -> void:
	if _over < 0:
		return
	_tag.draw_style_box(get_theme_stylebox(&"normal", &"TagLabel"), Rect2(Vector2.ZERO, _tag.size))
	var sum := economy.sum_of(_over)
	IconText.draw(_tag, Vector2(TAG_LEFT, 32.0), districts.city.address_of(_over), _marker, 24, U.ink)
	IconText.draw(_tag, Vector2(TAG_LEFT, 32.0 + TAG_LINE), S.brings % [economy.living_in(_over), sum.money, roundi(sum.points * economy.S.came_pull)], _type, 18, U.ink)
	IconText.draw(_tag, Vector2(TAG_LEFT, 30.0 + TAG_LINE * 2.0), S.closed, _type, 16, U.ink)


func _draw() -> void:
	if _is_leaving:
		return
	if _over >= 0:
		draw_polyline(WorldMarks.outline_from(rig.camera, districts.buildings[_over]), U.yellow, 5.0, true)
	if _loved != _over:
		_draw_photo()
	if _on_home:
		var home := WorldMarks.outline_from(rig.camera, districts.buildings[districts.headquarters])
		var at := Vector2(get_global_mouse_position().x - S.stays_size.x / 2.0, get_global_mouse_position().y - S.stays_size.y - 40.0)
		if not home.is_empty():
			Ink.paper(self, Rect2(at, S.stays_size), U.note_paper)
			draw_string(_type, at + Vector2(0.0, S.stays_size.y * 0.64), S.stays, HORIZONTAL_ALIGNMENT_CENTER, S.stays_size.x, 18, U.ink)
	var card := Rect2(Vector2((size.x - S.question_size.x) / 2.0, S.question_top), S.question_size)
	Ink.paper(self, card, U.note_paper)
	var lines := S.question.split("\n")
	for k in lines.size():
		draw_string(_marker, card.position + Vector2(0.0, card.size.y / 2.0 + (k - lines.size() / 2.0 + 0.78) * S.question_font * 1.1),
				lines[k], HORIZONTAL_ALIGNMENT_CENTER, card.size.x, S.question_font, U.ink)


## The photograph over the house the player spent the most time on, and its pin.
func _draw_photo() -> void:
	var house := districts.buildings[_loved]
	var top := house.global_position + Vector3.UP * BuildingBox.size_of(house).y / 2.0
	if rig.camera.is_position_behind(top):
		return
	var roof := rig.camera.unproject_position(top)
	if not get_viewport_rect().grow(S.photo_size.y).has_point(roof):
		return
	var middle := roof - Vector2(0.0, S.photo_up + S.photo_size.y / 2.0)
	Ink.tie(self, roof - Vector2(0.0, S.photo_up), roof)
	draw_set_transform(middle, deg_to_rad(S.photo_tilt))
	var paper := Rect2(-S.photo_size / 2.0, S.photo_size)
	Ink.paper(self, paper, Color.WHITE, U.ink)
	HousePicture.draw(self, Rect2(paper.position + Vector2(12.0, 12.0), Vector2(S.photo_size.x - 24.0, S.photo_size.y - 66.0)), rooms.layout_of(_loved))
	for k in S.photo_words.size():
		draw_string(_pen, Vector2(paper.position.x, paper.end.y - 32.0 + k * 20.0), S.photo_words[k], HORIZONTAL_ALIGNMENT_CENTER, paper.size.x, 20, U.ask_ink)
	draw_set_transform(Vector2.ZERO)
