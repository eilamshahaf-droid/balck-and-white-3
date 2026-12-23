class_name AuditForm
extends PanelContainer
## City Hall's pink carbon copy about one inspector on his way: where he is going, when he
## gets there and what he wants against what there is; the first one also what to do about it.
## Folded, it keeps only the facts.

const I: InspectorSettings = preload("res://data/inspectors.tres")
const S: UiSettings = preload("res://data/ui.tres")

var inspector: Inspector
## He is gone: the form slides away.
var leaving := false

var _advises := false
var _header := Label.new()
var _target := Label.new()
var _arrives := Label.new()
var _wants := IconLabel.new()
var _advice := Label.new()


func _init(p_inspector: Inspector, target: String, advise: bool) -> void:
	inspector = p_inspector
	_advises = advise
	_target.text = target


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"PinkForm"
	custom_minimum_size.x = S.form_width
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_header.theme_type_variation = &"PinkHeader"
	_header.text = I.form_title
	_target.theme_type_variation = &"FormHeader"
	_arrives.theme_type_variation = &"SlipText"
	_wants.theme_type_variation = &"SlipText"
	_advice.theme_type_variation = &"PinkAdvice"
	_advice.text = I.form_advice
	_advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for line: Control in [_header, _target, _arrives, _wants, _advice]:
		box.add_child(line)


## He wants `cost` paperwork and there is `have`.
func update(cost: float, have: float) -> void:
	var line := I.form_delayed
	if inspector.is_walking():
		var away := inspector.seconds_away()
		var patience := inspector.patience_left()
		line = I.form_arrives % _clock(away) if away < patience else I.form_gives_up % _clock(patience)
	if inspector.arrived:
		line = I.form_watching % _clock(inspector.inspecting_left)
	if _arrives.text != line:
		_arrives.text = line
	_wants.visible = not inspector.asked
	_wants.text = I.form_wants % [roundi(cost), floori(have)]
	_wants.theme_type_variation = &"PinkHeader" if have < cost else &"SlipText"
	_show_advice()


func fold(on: bool) -> void:
	if _header.visible == not on:
		return
	_header.visible = not on
	_show_advice()


func _show_advice() -> void:
	_advice.visible = _advises and _header.visible and not inspector.asked
	reset_size()


static func _clock(seconds: float) -> String:
	var whole := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [floori(whole / 60.0), whole % 60]
