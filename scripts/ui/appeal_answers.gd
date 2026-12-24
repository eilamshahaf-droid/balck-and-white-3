class_name AppealAnswers
extends Control
## The kraft tag that opens under the hand on the building City Hall wants back, or on its clerk:
## a picture and a verb for each answer (Appeals). White ones can be done now, grey ones say what
## they wait for. A click sends a Rep, pays him at the door or shows him to the hand that is to
## carry him off; the homes that pull need none. It waits a moment for the hand on its way to it,
## and after a click there until one elsewhere (`open`).

const Sfx := preload("res://scripts/sfx.gd")
const S: UiSettings = preload("res://data/ui.tres")
const A: AppealSettings = preload("res://data/appeals.tres")
const TEXT := 16
const ICONS: Array[UiIcon.Kind] = [UiIcon.Kind.HAND, UiIcon.Kind.REP, UiIcon.Kind.PAPERWORK, UiIcon.Kind.PULL]

enum Answer { CARRY, REP, PAY, HOMES }

@export var appeals: Appeals
@export var tooltip: BuildingTooltip
@export var campaigns: Campaigns
@export var economy: Economy
@export var faith: Faith
@export var rooms: Rooms
@export var hand: GodHand
@export var marks: WorldMarks
@export var frame: DeskFrame
@export var camera: Camera3D

var _pointed: Node3D   # the building under the hand
var _opened := false   # by a click
var _stays := 0.0
var _timer := 0.0
var _hot := -1

@onready var _title: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	tooltip.pointed.connect(func(building: Node3D) -> void: _pointed = building)


## A click on the building, its label or the clerk: it stays until one elsewhere.
func open() -> void:
	_opened = true


func _input(event: InputEvent) -> void:
	if _opened and event is InputEventMouseButton and event.pressed \
			and not get_rect().has_point((event as InputEventMouseButton).position):
		_opened = false


func _process(delta: float) -> void:
	var on_him := appeals.clerk != null and hand.hovered == appeals.clerk
	if appeals.clerk == null or hand.held != null or hand.is_pointing():
		_opened = false
		_show(false)
		return
	var under := visible and get_rect().has_point(get_global_mouse_position())
	if _opened or on_him or under or appeals.building() in [_pointed, hand.paper_at(get_global_mouse_position())]:
		_stays = A.tag_stays
		if not visible:
			size = Vector2(A.tag_inset.x + 16.0 + _count() * (A.cell.x + A.cell_gap) - A.cell_gap,
					A.tag_inset.y * 2.0 + A.tag_head + A.cell.y)
			position = _beside(on_him)
			_show(true)
	else:
		_stays -= delta
		if _stays <= 0.0:
			_show(false)
	if not visible:
		return
	Pointer.ask(self, under)
	var hot := _cell_at(get_local_mouse_position())
	_timer -= delta
	if _timer <= 0.0 or hot != _hot:
		_timer = S.refresh
		_hot = hot
		queue_redraw()


func _show(on: bool) -> void:
	if visible == on:
		return
	visible = on
	_timer = 0.0
	if not on:
		Pointer.ask(self, false)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	match _cell_at((event as InputEventMouseButton).position):
		Answer.CARRY:
			Sfx.ui(get_tree(), &"choose")
			hand.rig.fly_to(appeals.clerk.global_position, true)
			_stays = 0.0
			_opened = false
			_show(false)
		Answer.REP: Sfx.ui(get_tree(), &"choose" if _can(Answer.REP) and campaigns.send(_index()) else &"error")
		Answer.PAY: Sfx.ui(get_tree(), &"choose" if appeals.pay() else &"error")


## Beside the building, on the side with more room; or beside the clerk `on_him`.
func _beside(on_him: bool) -> Vector2:
	var box := Rect2(camera.unproject_position(appeals.clerk.global_position) - Vector2(40.0, 60.0), Vector2(80.0, 80.0)) \
			if on_him else marks.bounds_of(appeals.building())
	var screen := get_viewport_rect().size
	var right := box.end.x + A.tag_beside + size.x < screen.x
	var at := Vector2(box.end.x + A.tag_beside if right else box.position.x - A.tag_beside - size.x,
			clampf(box.get_center().y, 0.0, screen.y) - size.y / 2.0)
	return frame.inside(Rect2(at, size), -Vector2.ONE * 1000.0).position


func _index() -> int:
	return appeals.districts.appealed


## A block you took has no homes to answer.
func _count() -> int:
	return Answer.size() if appeals.is_free() else Answer.HOMES


func _cell(k: int) -> Rect2:
	return Rect2(Vector2(A.tag_inset.x + k * (A.cell.x + A.cell_gap), A.tag_inset.y + A.tag_head), A.cell)


func _cell_at(at: Vector2) -> int:
	for k in _count():
		if _cell(k).has_point(at):
			return k
	return -1


## Can answer `k` be given now.
func _can(k: Answer) -> bool:
	match k:
		Answer.REP: return campaigns.crew_sent(_index()) > 0 or campaigns.has_free_rep()
		Answer.PAY: return appeals.why_not_pay() == ""
		Answer.HOMES: return appeals.homes_answer()
	return true


func _words(k: Answer) -> Array[String]:
	match k:
		Answer.REP:
			if campaigns.crew_sent(_index()) > 0:
				return A.cell_rep_sent if appeals.has_rep() else A.cell_rep_coming
			return A.cell_rep if campaigns.has_free_rep() else A.cell_rep_none
		Answer.PAY:
			var price := roundi(A.paperwork)
			if not appeals.is_at_door():
				return [A.cell_pay_later[0] % price, A.cell_pay_later[1]]
			var short := ceili(A.paperwork - faith.belief_pool)
			if short > 0:
				return [A.cell_pay_short[0] % price, A.cell_pay_short[1] % short]
			return [A.cell_pay[0] % price, A.cell_pay[1]]
		Answer.HOMES:
			var needed := appeals.points_needed()
			var have := [floori(economy.points), roundi(needed)]
			if appeals.homes_answer():
				return [A.cell_homes[0] % have, A.cell_homes[1]]
			var homes := ceili((needed - economy.points) / rooms.settings.home_points())
			return [A.cell_homes_short[0] % have, A.cell_homes_short[1] % [homes, "" if homes == 1 else "s"]]
	return A.cell_carry


func _draw() -> void:
	if appeals.clerk == null:
		return
	draw_style_box(get_theme_stylebox(&"normal", &"TagLabel"), Rect2(Vector2.ZERO, size))
	var hole := Vector2(A.tag_inset.x / 2.0, size.y / 2.0)
	draw_circle(hole, S.cuff_eyelet, S.kraft_edge.lightened(0.35), true, -1.0, true)
	draw_circle(hole, S.cuff_eyelet * 0.45, S.ink, true, -1.0, true)
	draw_string(_title, A.tag_inset + Vector2(0.0, 22.0), appeals.districts.name_of(_index()),
			HORIZONTAL_ALIGNMENT_LEFT, size.x - A.tag_inset.x - 16.0, 24, S.ink)
	for k in _count():
		_draw_cell(k as Answer)


func _draw_cell(k: Answer) -> void:
	var r := _cell(k)
	var can := _can(k)
	if can and k == _hot and k != Answer.HOMES:
		draw_rect(r.grow(4.0), S.yellow)
	draw_rect(r, A.cream if can else S.button_off)
	draw_rect(r, S.ink if can else S.kraft_edge, false, 1.5)
	var icon := Rect2(r.get_center().x - A.cell_icon / 2.0, r.position.y + 8.0, A.cell_icon, A.cell_icon)
	UiIcon.draw_on(self, ICONS[k], icon)
	if k == Answer.HOMES and can:
		var at := icon.end + Vector2(2.0, -14.0)
		draw_polyline(PackedVector2Array([at, at + Vector2(5.0, 6.0), at + Vector2(16.0, -9.0)]), S.blue, 3.5, true)
	var words := _words(k)
	for n in words.size():
		var wide := _body.get_string_size(words[n], HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT).x
		draw_string(_body, Vector2(r.get_center().x - wide / 2.0, r.position.y + A.cell_icon + 27.0 + 19.0 * n), words[n],
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, S.ink)
