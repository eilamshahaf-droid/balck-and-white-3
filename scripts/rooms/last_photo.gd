class_name LastPhoto
extends Control
## While the player plans, the last house of a block sends a photograph a few seconds before it comes over:
## a live picture of it, with its ring. A click goes there; whoever stays sees it happen in the photograph,
## which then slides off the mat. A house whose neighbours sent City Hall away (Appeals) sends one too.

signal asked(building: Node3D)

const S: DollhouseSettings = preload("res://data/dollhouse.tres")
const UI: UiSettings = preload("res://data/ui.tres")

var districts: Districts
var pull: Pull
var campaigns: Campaigns
var appeals: Appeals
var rig: GodCamera
## Where its lower right corner lies.
var corner := Vector2.ZERO
## Is the player in a house.
var is_on := false:
	set(on):
		is_on = on
		set_process(on)
		if on:
			_said_no = appeals.said_no   # seen in the city
		else:
			_is_done = false
			put_away()

var _index := -1        # the house on it
var _left := 0.0        # seconds until it comes over
var _is_final := false  # the last house of the whole district
var _is_done := false
var _said_no := -1      # the house that said no, once it has its photograph
var _in := 0.0          # how far it has slid in, 0 to 1
var _going: Tween
var _timer := 0.0
var _view := SubViewport.new()
var _camera := Camera3D.new()

@onready var _hand: Font = get_theme_font(&"font", &"Handwriting")
@onready var _type: Font = get_theme_font(&"font", &"Label")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	visible = false
	size = S.last_size
	_view.size = Vector2i(_picture().size * S.last_sharp)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.positional_shadow_atlas_size = 0
	add_child(_view)
	_camera.cull_mask &= ~ArtStyle.SCREEN_LAYER   # the blur over the player's own view is no business of this one
	_camera.fov = S.last_fov
	_view.add_child(_camera)
	set_process(false)
	districts.building_joined.connect(_on_over)
	districts.building_changed.connect(func(index: int, yours: bool) -> void:
		if yours:
			_on_over(index))


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = S.refresh
		_look()
	if visible:
		position = corner - size + Vector2((1.0 - _in) * (size.x + S.margin * 2.0), 0.0)
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		asked.emit(districts.buildings[_index])


## Is it on the mat (for the tests).
func shows() -> int:
	return _index


func put_away() -> void:
	if _going:
		_going.kill()
	_index = -1
	_in = 0.0
	visible = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _look() -> void:
	if _is_done:
		return
	if _said_no != appeals.said_no and (appeals.said_no < 0 or appeals.is_said()):
		_said_no = appeals.said_no
		if _said_no >= 0 and _index < 0:
			_put_down(_said_no)
			_leave(S.last_no_stays)
			return
	var next := _due()
	if next == _index:
		return
	if next < 0:   # an inspector looks round, or the hand let go of it: it takes longer again
		if _left > S.last_before * 2.0:
			_slide_off()
		return
	_put_down(next)


## The last house of a block that comes over within the next seconds, or -1; `_left` says how long it takes.
func _due() -> int:
	for block in pull.targets:
		var index := pull.next_building(block)
		if index < 0 or districts.joined_in(block) + 1 < districts.block_members(block).size():
			continue
		_left = (1.0 - pull.progress_of(index)) * pull.join_seconds(block)
		if _left <= S.last_before and (pull.is_pulling(block) or _left <= 0.0):
			return index
	for index in districts.keys:
		if campaigns.is_at_work(index) and not districts.is_yours(index):
			_left = campaigns.seconds_left(index)
			if _left <= S.last_before:
				return index
	_left = INF
	return -1


func _put_down(index: int) -> void:
	_index = index
	_is_final = districts.settled_count() + 1 == StageProfile.now().blocks_to_win
	_is_done = false
	_aim(districts.buildings[index])
	visible = true
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_slide(1.0, Tween.EASE_OUT)


func _on_over(index: int) -> void:
	if index != _index or not visible:
		return
	_said_no = -1
	_leave(S.last_stays)


## It lies there `stays` seconds more, and nothing else takes its place.
func _leave(stays: float) -> void:
	_is_done = true
	if _going:
		_going.kill()
	_going = create_tween()
	_going.tween_property(self, ^"_in", 1.0, S.last_slide * (1.0 - _in)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_going.tween_property(self, ^"_in", 0.0, S.last_slide).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN).set_delay(stays)
	_going.tween_callback(func() -> void:
		_is_done = false
		put_away())


func _slide_off() -> void:
	_slide(0.0, Tween.EASE_IN)
	_going.tween_callback(put_away)


func _slide(to: float, how: Tween.EaseType) -> void:
	if _going:
		_going.kill()
	_going = create_tween()
	_going.tween_property(self, ^"_in", to, S.last_slide).set_trans(Tween.TRANS_CUBIC).set_ease(how)


## From the side the player last looked from, if the house can be seen from there.
func _aim(building: Node3D) -> void:
	var tall := BuildingBox.size_of(building)
	var spots: Array[Vector3] = [building.to_global(Vector3(0.0, tall.y / 2.0, 0.0)),
			building.to_global(Vector3(0.0, 0.0, -tall.z / 2.0 - 0.5))]
	var yaws: Array[float] = []
	for k in S.last_turns:
		yaws.append(rig.yaw + TAU * k / S.last_turns)
	var away := tall.length() * S.last_away
	var view := rig.best_view(spots, building.global_position, away, yaws, [deg_to_rad(S.last_pitch)])
	var back := Vector3(sin(view.x) * cos(view.y), sin(view.y), cos(view.x) * cos(view.y))
	_camera.look_at_from_position(building.global_position + back * away, building.global_position)


func _picture() -> Rect2:
	var edge := S.last_edge
	return Rect2(edge, edge, S.last_size.x - edge * 2.0, S.last_size.y - S.last_foot - edge)


func _draw() -> void:
	if _index < 0:
		return
	draw_set_transform_matrix(Transform2D(deg_to_rad(S.last_tilt), size / 2.0) * Transform2D(0.0, -size / 2.0))
	var r := Ink.button(self, Rect2(Vector2.ZERO, size), UI.yellow if _is_under() else UI.picket_paper, _is_under())
	var picture := _picture()
	picture.position += r.position
	draw_texture_rect(_view.get_texture(), picture, false)
	_draw_ring(picture)
	draw_rect(picture, UI.ink, false, 1.5)
	var foot := picture.end.y
	var is_no := _is_done and _index == _said_no
	var words := S.last_final if _is_final else S.last_words % PayScrap.clock(_left)
	_write(_hand, words if not _is_done else S.last_no if is_no else S.last_done, foot + 30.0, S.last_font, UI.blue)
	if not _is_done or is_no:
		_write(_type, S.last_look, foot + 54.0, 16, UI.ink)


func _write(font: Font, words: String, y: float, font_size: int, color: Color) -> void:
	draw_string(font, Vector2(0.0, y), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)


func _is_under() -> bool:
	return Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())


## The bar round the house, as in the city.
func _draw_ring(picture: Rect2) -> void:
	var building := districts.buildings[_index]
	var line := HouseLine.of(_camera, building)
	if line.is_empty():
		return
	for k in line.points.size():
		line.points[k] = picture.position + line.points[k] / S.last_sharp
	line.draw(self, UI.note_paper, UI.join_line * 0.6, UI.line_thin)
	var share := 1.0 if _is_done else 1.0 - clampf(_left / S.last_before, 0.0, 1.0)
	line.draw(self, UI.freedom, UI.join_line * 0.4, UI.line_thin, share)
