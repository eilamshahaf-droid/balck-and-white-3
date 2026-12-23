class_name AuditForm
extends PanelContainer
## City Hall's pink carbon copy about one inspector on his way: where he is going, when
## he gets there, what he wants against what there is, and what to do about it. Folded,
## it keeps only the facts.

const I: InspectorSettings = preload("res://data/inspectors.tres")
const S: UiSettings = preload("res://data/ui.tres")

var inspector: Inspector
## He is gone: the form slides away.
var leaving := false

var _header := Label.new()
var _caption := Label.new()
var _target := Label.new()
var _arrives := Label.new()
var _wants := Label.new()
var _advice := Label.new()


func _init(p_inspector: Inspector, target: String) -> void:
	inspector = p_inspector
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
	_caption.theme_type_variation = &"SlipText"
	_caption.text = I.form_target
	_target.theme_type_variation = &"FormHeader"
	_arrives.theme_type_variation = &"SlipText"
	_wants.theme_type_variation = &"SlipText"
	_advice.theme_type_variation = &"PinkAdvice"
	_advice.text = I.form_advice
	_advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for line: Label in [_header, _caption, _target, _arrives, _wants, _advice]:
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
	line = I.form_paid if inspector.asked else I.form_wants % [roundi(cost), floori(have)]
	if _wants.text != line:
		_wants.text = line
		_wants.theme_type_variation = &"PinkHeader" if have < cost and not inspector.asked \
				else &"SlipText"
	line = I.form_lift if inspector.asked else I.form_advice
	if _advice.text != line:
		_advice.text = line


func fold(on: bool) -> void:
	if _advice.visible == not on:
		return
	for line: Label in [_header, _caption, _advice]:
		line.visible = not on
	reset_size()


static func _clock(seconds: float) -> String:
	var whole := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [floori(whole / 60.0), whole % 60]
