class_name AuditForm
extends PinkSlip
## City Hall's pink card about one inspector: his head with what he wears now, the number of the
## house he is after (or the name of the office), when he gets there and what he takes of what
## there is; the first one also what to do about it. While he looks round, what that costs. A
## click goes to him. One who passes for a neighbour has none until he stands at a door
## (NeighbourSlip has them all).

var inspector: Inspector

var _advises := false
var _target := ""   # the name of the office; "" for a house of yours
var _is_closed := false


## About `p_inspector`, who is after the house of yours with `number`, or with 0 the office
## called `target`.
func _init(p_inspector: Inspector, number: int, target: String, advise: bool, hides_glove: bool) -> void:
	super(I.form_link, hides_glove)
	inspector = p_inspector
	_advises = advise
	_plate.number = number
	_target = target if number == 0 else ""


func is_hiding() -> bool:
	return is_instance_valid(inspector) and inspector.is_hiding()


func is_asleep() -> bool:
	return is_instance_valid(inspector) and inspector.is_asleep


## He goes home for good: the card says so before it slides off.
func close_case() -> void:
	_is_closed = true
	visible = true   # he may have passed for a neighbour so far
	_plate.visible = false
	_title.theme_type_variation = &"PinkHeader"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.text = I.closed_card
	for label: Label in [_line, _clock_label, _advice, _cost]:
		label.text = ""
	fold(true)


## He wants `cost` paperwork and there is `have`; `stops` when houses would join by themselves.
func update(cost: float, have: float, stops: bool) -> void:
	if _is_closed:
		return
	_face.texture = S.head_of(inspector.wears())
	var words := I.form_delayed
	var left := -1.0
	if inspector.arrived:
		words = ""
		left = inspector.inspecting_left
	elif inspector.is_walking():
		var away := inspector.seconds_away()
		var patience := inspector.patience_left()
		words = "" if away < patience else I.form_gives_up
		left = minf(away, patience)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _target != "" else Control.SIZE_FILL
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if _target != "" else TextServer.AUTOWRAP_OFF
	_say(_title, ("%s %s" % [I.form_in if inspector.arrived else I.form_to, _target]).strip_edges())
	_say(_line, words)
	_say(_clock_label, _clock(left) if left >= 0.0 else "")
	_wants.text = "" if inspector.asked else I.form_wants % [roundi(cost), floori(have)]
	_wants.theme_type_variation = &"PinkHeader" if have < cost else &"SlipText"
	_say(_cost, I.form_costs if inspector.arrived and _plate.number > 0 and stops else "")
	_say(_advice, I.form_advice if _advises and not inspector.asked else "")
	_fit()
