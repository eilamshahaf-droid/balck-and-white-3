class_name AuditForms
extends Control
## The audit notices under the exposure dial: a pink form for the inspector who is out, or one paper for all
## of them once there are two (MenSheet), and under it one for all who pass for neighbours. A form slides in when he sets
## out and slides away when he is paid, gives up or is gone; while the hand is on the list the gap stays. A click on one goes to him, the next one back to where the player was. The room
## editor has a set of its own over its totals (`planner`), as it hides the city.

## The player wants to see what one of them is about.
signal asked

const S: UiSettings = preload("res://data/ui.tres")
const I: InspectorSettings = preload("res://data/inspectors.tres")

@export var inspectors: Inspectors
@export var pull: Pull
@export var districts: Districts
@export var faith: Faith
@export var rig: GodCamera
@export var dial: ExposureDial
@export var tapes: Tapes
@export var yawns: Yawns
@export var appeals: Appeals

## These are the room editor's.
var planner := false

var _forms: Array[PinkSlip] = []
var _neighbours: NeighbourSlip   # the one about them, or null
var _sheet: MenSheet             # the one for two or more men, or null
var _taped: TapeSlip             # the one about the tape they left, or null
var _asleep: SleepSlip           # the one about all who sleep, or null
var _closed := {}   # a form that says its case is closed -> seconds it still does
var _timer := 0.0
var _still := 0.0   # seconds none of them moves up yet
var _shown: PinkSlip       # the one whose click the camera followed, or null
var _went := Vector3.ZERO   # to there
var _came := Vector3.ZERO   # from there,
var _came_far := 0.0        # so far away,
var _goes_back := false   # the camera was last sent there
var _came_view := Vector2.ZERO   # looking that way


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	inspectors.sent.connect(_on_sent)
	inspectors.sent_home.connect(_on_sent_home)
	tapes.taped.connect(func(_index: int, _piece: BuildingLayout.Piece) -> void: _tell_tape())
	set_process(false)
	if not planner:
		appeals.answered.connect(func(house: Node3D, how: Appeals.How) -> void:
			if how == Appeals.How.HOMES:
				_tell_no.call_deferred(house))


## The neighbours of `house` said no to City Hall, and nobody sees it.
func _tell_no(house: Node3D) -> void:
	if not dial.is_visible_in_tree() or not EdgeLabel.is_out(rig.get_viewport().get_camera_3d(), house.global_position):
		return
	var slip := NoSlip.new(house, districts.number_of(districts.index_of(house)), rig)
	slip.pressed.connect(func() -> void: _show(slip, house.global_position))
	_take_in(slip)


func _on_sent(inspector: Inspector, _from: Node3D) -> void:
	var i := districts.index_of(inspector.building)
	var form := AuditForm.new(inspector, districts.number_of(i) if districts.is_yours(i) else 0,
			districts.name_of(i), not planner)
	form.pressed.connect(func() -> void:
		if is_instance_valid(inspector):
			_show(form, inspector.global_position))
	_take_in(form)


func _take_in(form: PinkSlip) -> void:
	if form == _sheet:
		_forms.push_front(form)
	else:
		_forms.append(form)
	add_child(form)
	form.position = Vector2(0.0, _top())
	_timer = 0.0
	set_process(true)


## There is tape on a room: one card for all of it.
func _tell_tape() -> void:
	if _taped or tapes.on.is_empty():
		return
	_taped = TapeSlip.new(not planner)
	_taped.pressed.connect(func() -> void:
		var tape := _newest_tape()
		if tape and _is_far(tape):
			_show(_taped, tape.building.global_position))
	_take_in(_taped)


## Whoever sleeps is on one card, as long as one does.
func _tell_sleep() -> void:
	var sleeping := 0
	for who in inspectors.out:
		sleeping += int(who.is_asleep)
	if sleeping == 0:
		if _asleep:
			_asleep.leaving = true
			_asleep = null
		return
	if _asleep == null:
		_asleep = SleepSlip.new(not planner)
		_asleep.pressed.connect(func() -> void: _show(_asleep, yawns.at))
		_take_in(_asleep)
	_asleep.update(sleeping, yawns.seconds_left())


func _newest_tape() -> RoomTape:
	return null if tapes.on.is_empty() else tapes.on.values()[-1]


## Can't the player see the house `tape` is on.
func _is_far(tape: RoomTape) -> bool:
	return planner or _shown == _taped or EdgeLabel.is_out(rig.get_viewport().get_camera_3d(), tape.building.global_position)


## `form` was clicked and is about something at `at`: go there, or back if the camera still is.
func _show(form: PinkSlip, at: Vector3) -> void:
	asked.emit()
	if _is_there(form):
		_shown = null
		rig.fly_to(_came, false, _came_far)
		rig.turn_to(_came_view)
	else:
		# From one to the next, or on the way back: back is still where it all began.
		if not (_is_there(_shown) if _shown else _goes_back and rig.is_flying()):
			_came = rig.target_pivot
			_came_far = rig.target_distance
			_came_view = Vector2(rig.target_yaw, rig.target_pitch)
		_shown = form
		_went = at
		rig.show_place(at)
	_goes_back = _shown == null
	_timer = 0.0


func _is_there(form: PinkSlip) -> bool:
	return _shown == form and not planner \
			and (rig.is_flying() or rig.target_pivot.distance_to(_went) < S.form_shown_near)


## His case is closed: his card stays for a moment to say so.
func _on_sent_home(inspector: Inspector) -> void:
	for slip in _forms:
		var form := slip as AuditForm
		if form and form.inspector == inspector:
			if _sheet and not form.visible:   # so far it was a line on the paper: now it is under that
				form.position = _sheet.position + Vector2(0.0, _sheet.size.y + S.form_gap)
			form.close_case()
			_closed[form] = I.closed_seconds


func _process(delta: float) -> void:
	for form: PinkSlip in _closed.keys():
		_closed[form] -= delta
		if _closed[form] <= 0.0:
			_closed.erase(form)
	_timer -= delta
	if _timer <= 0.0:
		_timer = S.refresh
		_refresh()
	var w := 1.0 - exp(-S.form_slide * delta)
	var y := _top()
	_still = S.form_still if _is_under_hand() else _still - delta
	var lowest := get_viewport_rect().size.y - S.dial_margin   # those with no room left wait
	for n in range(_forms.size() - 1, -1, -1):
		var form := _forms[n]
		if form.leaving and form.position.x > -S.dial_margin:
			_forms.remove_at(n)
			form.queue_free()
	for form in _forms:
		if not form.visible:
			continue
		if _still > 0.0 and form.position.x < 0.0:   # where one has gone a gap stays
			y = maxf(y, form.position.y)
		var away := form.leaving or y + form.size.y > lowest
		var goal := Vector2(S.dial_margin if away else -S.form_size.x - S.dial_margin, y)
		form.position = form.position.lerp(goal, w)
		y += form.size.y + S.form_gap
	set_process(not _forms.is_empty())


## How far right a paper between the heights `top` and `bottom` may reach and leave the dial
## and the forms uncovered.
func clear_to(top: float, bottom: float) -> float:
	var edge := get_viewport_rect().size.x
	if top < _top():
		edge = dial.whole_rect().position.x
	for form in _forms:
		if form.visible and form.position.y < bottom and form.position.y + form.size.y > top:
			edge = minf(edge, global_position.x + form.position.x)
	return edge


## Men who come to the same house together are one row until they part.
func _put_together() -> void:
	var shown: Array[AuditForm] = []
	for slip in _forms:
		var form := slip as AuditForm
		if form == null or form.leaving or not form.visible or _closed.has(form):
			continue
		form.count = 1
		for first in shown:
			if first.is_like(form):
				first.count += 1
				form.visible = false
				break
		if form.visible:
			shown.append(form)


## Two or more of them share one paper, and their own slips are put by.
func _share() -> void:
	var men: Array[AuditForm] = []
	for slip in _forms:
		var form := slip as AuditForm
		if form and form.visible and not form.leaving and not _closed.has(form):
			men.append(form)
	if men.size() < 2 and (men.is_empty() or men[0].count < 2):
		if _sheet:
			if not men.is_empty():   # the last one's own slip is where that was
				men[0].position = _sheet.position
			_forms.erase(_sheet)
			_sheet.queue_free()
			_sheet = null
		return
	if _sheet == null:
		_sheet = MenSheet.new(not planner)
		_sheet.asked_about.connect(func(form: AuditForm) -> void: form.pressed.emit())
		_take_in(_sheet)
		_sheet.position = men[0].position
	_sheet.update(men, faith.belief_pool)
	for form in men:
		form.visible = false


## Every form's figures, soonest first; those whose inspector is gone start leaving.
func _refresh() -> void:
	var hiding := inspectors.out.filter(func(who: Inspector) -> bool: return who.is_hiding()).size()
	if hiding > 0 and _neighbours == null:
		_neighbours = NeighbourSlip.new(not planner)
		_neighbours.pressed.connect(func() -> void:
			var men := inspectors.out.filter(func(who: Inspector) -> bool: return who.is_hiding())
			men.sort_custom(func(a: Inspector, b: Inspector) -> bool:
				return a.global_position.distance_squared_to(rig.target_pivot) < b.global_position.distance_squared_to(rig.target_pivot))
			if not men.is_empty():
				_show(_neighbours, men[0].global_position))
		_take_in(_neighbours)
	for slip in _forms.duplicate():   # some of them go
		var form := slip as AuditForm
		if form == null or _closed.has(form):
			continue
		form.leaving = not is_instance_valid(form.inspector) or not inspectors.out.has(form.inspector)
		if form.leaving and not form.visible:   # it was only a line on the paper
			_forms.erase(form)
			form.queue_free()
			continue
		form.visible = not form.is_hiding() and not form.is_asleep() and not form.is_delayed()
		if not form.leaving:
			form.update(inspectors.demand_cost(form.inspector.building), faith.belief_pool, not pull.targets.is_empty())
	_put_together()
	_share()
	if _neighbours:
		if hiding > 0:
			_neighbours.update(hiding)
		else:
			_neighbours.leaving = true
			_neighbours = null
	_tell_sleep()
	if _taped:
		var tape := _newest_tape()
		if tape:
			var i := districts.index_of(tape.building)
			_taped.update(tape, districts.number_of(i), districts.name_of(i), tapes.on.size(),
					tapes.count <= Tapes.I.tape_advises)
		else:
			_taped.leaving = true
			_taped = null


## Is the hand among the papers: then none of them moves up, so that a click goes where it was aimed.
func _is_under_hand() -> bool:
	var at := get_local_mouse_position()
	if at.x < -S.form_size.x - S.dial_margin:
		return false
	var end := 0.0
	for form in _forms:
		if form.visible and form.position.x < 0.0:
			end = maxf(end, form.position.y + form.size.y)
	return at.y >= _top() and at.y <= end


## Where the paper under the last form begins.
func foot() -> float:
	var y := _top()
	for form in _forms:
		if form.visible:
			y += form.size.y + S.form_gap
	return y


## Under the dial; in the room editor at the top.
func _top() -> float:
	if planner:
		return S.form_planner_top
	return dial.whole_rect().end.y + S.dial_margin
