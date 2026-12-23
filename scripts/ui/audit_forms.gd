class_name AuditForms
extends Control
## The audit notices under the exposure dial: one pink form per inspector out, the one
## who arrives first in full and the rest folded under it. A form slides in when he sets
## out and slides away when he is paid, gives up or is gone.

const S: UiSettings = preload("res://data/ui.tres")

@export var inspectors: Inspectors
@export var districts: Districts
@export var faith: Faith
@export var city: City
## The forms stay above it: those with no room left wait off the screen.
@export var file: DistrictFile

var _forms: Array[AuditForm] = []
var _timer := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	inspectors.sent.connect(_on_sent)
	set_process(false)


func _on_sent(inspector: Inspector, _from: Node3D) -> void:
	var i := districts.index_of(inspector.building)
	var form := AuditForm.new(inspector,
			districts.key_name(i) if districts.is_key(i) else city.address_of(i))
	_forms.append(form)
	add_child(form)
	form.position = Vector2(0.0, _top())
	_timer = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = S.refresh
		_refresh()
	var w := 1.0 - exp(-S.form_slide * delta)
	var y := _top()
	var lowest := file.global_position.y - global_position.y
	for n in range(_forms.size() - 1, -1, -1):
		var form := _forms[n]
		if form.leaving and form.position.x > -S.dial_margin:
			_forms.remove_at(n)
			form.queue_free()
	for form in _forms:
		var away := form.leaving or y + form.size.y > lowest
		var goal := Vector2(S.dial_margin if away else -S.form_width - S.dial_margin, y)
		form.position = form.position.lerp(goal, w)
		y += form.size.y + S.form_gap
	set_process(not _forms.is_empty())


## How far right a paper between the heights `top` and `bottom` may reach and leave the dial
## and the forms uncovered.
func clear_to(top: float, bottom: float) -> float:
	var edge := get_viewport_rect().size.x
	if top < _top():
		edge -= S.dial_size + S.dial_margin
	for form in _forms:
		if form.position.y < bottom and form.position.y + form.size.y > top:
			edge = minf(edge, global_position.x + form.position.x)
	return edge


## Every form's figures, soonest first; those whose inspector is gone start leaving.
func _refresh() -> void:
	for form in _forms:
		form.leaving = not is_instance_valid(form.inspector) or not inspectors.out.has(form.inspector)
		if not form.leaving:
			var i := districts.index_of(form.inspector.building)
			form.update(inspectors.demand_cost(i), faith.belief_pool)
	_forms.sort_custom(func(a: AuditForm, b: AuditForm) -> bool: return _order(a) < _order(b))
	for n in _forms.size():
		_forms[n].fold(n > 0)


static func _order(form: AuditForm) -> float:
	return -1.0 if form.leaving else form.inspector.seconds_away()


## Under the dial.
func _top() -> float:
	return S.dial_margin * 2.0 + S.dial_size
