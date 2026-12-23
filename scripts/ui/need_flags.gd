class_name NeedFlags
extends Control
## A picket sign on the roof of every building of yours with something missing, the worst
## thing first: a closed room (and what for), homes without their mail room, a shop or an
## office short of workers. Of the buildings with nothing in them only the next one to plan
## has a sign, while there is money for it. A sign is a button: under the hand it is yellow
## and shows the house, and a click opens its rooms.

## A sign went up over `building`, or the one there says something else now.
signal raised(building: Node3D, lack: Economy.Lack)

const S: UiSettings = preload("res://data/ui.tres")

@export var districts: Districts
@export var economy: Economy
@export var camera: Camera3D
@export var hand: GodHand
@export var rooms: Rooms

var _lacks := {}   # building -> Economy.Lack
var _hot: Node3D   # its sign is under the hand
var _seen := Transform3D()

@onready var _font: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	economy.changed.connect(_look)
	hand.papers.append(_building_at)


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


## The building whose sign is at `at`, or null: the one under the hand is bigger, and first.
func _building_at(at: Vector2) -> Node3D:
	if is_instance_valid(_hot) and _lacks.has(_hot):
		var foot := camera.unproject_position(_hot.global_position + Vector3.UP * BuildingBox.size_of(_hot).y / 2.0)
		if _hot_card(foot).merge(Rect2(foot, Vector2.ZERO)).has_point(at):
			return _hot
	for building: Node3D in _lacks:
		var top := building.global_position \
				+ Vector3.UP * BuildingBox.size_of(building).y / 2.0
		if camera.is_position_behind(top):
			continue
		var card := Rect2(Vector2(-S.picket_card.x / 2.0, -S.picket_stick - 6.0), S.picket_card)
		if card.has_point((at - camera.unproject_position(top)).rotated(-deg_to_rad(S.picket_tilt))):
			return building
	return null


func _look() -> void:
	var before := _lacks
	_lacks = {}
	var to_plan := economy.next_to_plan()
	for building in districts.converted_buildings():
		var index := districts.index_of(building)
		var lack := economy.lack_of(index)
		if lack != Economy.Lack.NONE and (lack != Economy.Lack.ROOMS or index == to_plan):
			_lacks[building] = lack
			if before.get(building, Economy.Lack.NONE) != lack:
				raised.emit(building, lack)
	if _lacks != before:
		queue_redraw()


func _draw() -> void:
	_seen = camera.global_transform
	for building: Node3D in _lacks:
		var top := building.global_position \
				+ Vector3.UP * BuildingBox.size_of(building).y / 2.0
		if building == _hot:
			_draw_hot(camera.unproject_position(top), building)
		elif not camera.is_position_behind(top):
			_draw_picket(camera.unproject_position(top), _lacks[building], building)


func _draw_picket(foot: Vector2, lack: Economy.Lack, building: Node3D) -> void:
	draw_set_transform(foot, deg_to_rad(S.picket_tilt))
	var head := Vector2(0.0, -S.picket_stick)
	draw_line(Vector2.ZERO, head, S.kraft_edge, 7.0, true)
	draw_line(Vector2.ZERO, head, S.picket_wood, 5.0, true)
	var card := Rect2(head - Vector2(S.picket_card.x / 2.0, 6.0), S.picket_card)
	Ink.paper(self, card, S.picket_paper, S.ink)
	var middle := card.get_center()
	match lack:
		Economy.Lack.NEEDS: _draw_needs(card, building)
		Economy.Lack.WORKERS: Ink.missing_peg(self, card.position + Vector2(card.size.x / 2.0, card.size.y - 4.0),
				card.size.y - 8.0, S.ink)
		Economy.Lack.ROOMS: _write(middle + Vector2(0.0, 6.0), S.picket_empty)
		_:
			_write(middle - Vector2(0.0, 3.0), S.picket_closed)
			if lack == Economy.Lack.MONEY:
				_write(middle + Vector2(0.0, 16.0), "no $")
			else:
				_write(middle + Vector2(-10.0, 16.0), "no")
				UiIcon.draw_on(self, UiIcon.Kind.PAPERWORK,
						Rect2(middle + Vector2(3.0, 2.0), Vector2.ONE * 18.0))
	draw_set_transform(Vector2.ZERO)


## The card of the sign under the hand, which stands at `foot`.
func _hot_card(foot: Vector2) -> Rect2:
	return Rect2(foot - Vector2(S.house_on_sign.x / 2.0 + 14.0, S.picket_stick + S.house_on_sign.y + 26.0),
			S.house_on_sign + Vector2(28.0, 52.0))


## The sign under the hand: yellow, with the house on it.
func _draw_hot(foot: Vector2, building: Node3D) -> void:
	var card := _hot_card(foot)
	draw_line(foot, Vector2(foot.x, card.end.y), S.kraft_edge, 7.0, true)
	draw_line(foot, Vector2(foot.x, card.end.y), S.picket_wood, 5.0, true)
	Ink.paper(self, card, S.yellow, S.ink)
	_write(Vector2(card.get_center().x, card.position.y + 26.0), S.picket_empty if _lacks[building] == Economy.Lack.ROOMS
			else S.picket_look)
	HousePicture.draw(self, Rect2(card.position + Vector2(14.0, 38.0), S.house_on_sign),
			rooms.layout_of(districts.index_of(building)))


func _write(at: Vector2, words: String) -> void:
	var wide := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.picket_font).x
	draw_string(_font, at - Vector2(wide / 2.0, 0.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.picket_font, S.ink)


## What its homes lack, crossed out: post, laundry or both.
func _draw_needs(card: Rect2, building: Node3D) -> void:
	var pictures := economy.missing_pictures(districts.index_of(building))
	var part := card.size.x / maxi(pictures.size(), 1)
	for k in pictures.size():
		UiIcon.draw_crossed(self, pictures[k], Rect2(card.position + Vector2(part * k, 0.0),
				Vector2(part, card.size.y)).grow_individual(-5.0, -10.0, -5.0, -10.0), S.picket_paper)
