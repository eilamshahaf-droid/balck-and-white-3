class_name LastPhoto
extends Control
## While the player plans, the last house of a block sends a photograph a few seconds before it comes over: a strip at the
## foot of the screen, under the house, where nothing lies that the player could be choosing from; a live picture of it, with
## its ring. A click goes there; whoever stays sees it happen in the photograph, which then slides off the mat. A house whose neighbours sent City Hall away (Appeals) sends one too.

signal asked(building: Node3D)

const S: DollhouseSettings = preload("res://data/dollhouse.tres")
const UI: UiSettings = preload("res://data/ui.tres")

var districts: Districts
var pull: Pull
var campaigns: Campaigns
var appeals: Appeals
var rig: GodCamera
## Where the middle of its lower edge lies.
var foot := Vector2.ZERO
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
var _view: HousePhoto

@onready var _hand: Font = get_theme_font(&"font", &"Handwriting")
@onready var _type: Font = get_theme_font(&"font", &"Label")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	visible = false
	size = S.last_size
	_view = HousePhoto.new(_picture().size)
	add_child(_view)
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
		position = foot + Vector2(-size.x / 2.0, -size.y + (1.0 - _in) * (size.y + S.last_up * 2.0))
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
		if index < 0 or districts.joined_in(block) + 1 < districts.block_members(block).size() \
				or pull.asks_last(block):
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
	_view.aim(districts.buildings[index], rig)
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


func _picture() -> Rect2:
	var edge := S.last_edge
	return Rect2(edge, edge, S.last_wide, S.last_size.y - edge * 2.0)


func _draw() -> void:
	if _index < 0:
		return
	var r := Ink.button(self, Rect2(Vector2.ZERO, size), UI.yellow if _is_under() else UI.picket_paper, _is_under())
	var picture := _picture()
	picture.position += r.position
	_view.draw_on(self, picture, districts.buildings[_index], 1.0 if _is_done else 1.0 - clampf(_left / S.last_before, 0.0, 1.0))
	var middle := r.get_center().y
	var is_no := _is_done and _index == _said_no
	var words := S.last_final if _is_final else S.last_words % PayScrap.clock(_left)
	var asks := not _is_done or is_no
	var x := picture.end.x + 10.0
	draw_string(_hand, Vector2(x, middle - 3.0 if asks else middle + 8.0), words if not _is_done else S.last_no if is_no else S.last_done,
			HORIZONTAL_ALIGNMENT_LEFT, r.end.x - x - 4.0, S.last_font, UI.blue)
	if asks:
		draw_string(_type, Vector2(x, middle + 20.0), S.last_look, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, UI.ink)


func _is_under() -> bool:
	return Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
