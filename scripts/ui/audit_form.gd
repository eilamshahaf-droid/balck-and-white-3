class_name AuditForm
extends PinkSlip
## City Hall's pink card about one inspector: his head with what he wears now, the number of the
## house he is after (or the name of the office), when he gets there and what he takes of what
## there is; while he looks round, what that costs. A click goes to him. One who passes for a
## neighbour has none until he stands at a door (NeighbourSlip has them all).

var inspector: Inspector

var _target := ""   # the name of the office; "" for a house of yours
var _is_closed := false


## About `p_inspector`, who is after the house of yours with `number`, or with 0 the office
## called `target`.
func _init(p_inspector: Inspector, number: int, target: String, hides_glove: bool) -> void:
	super(hides_glove)
	inspector = p_inspector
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
	_write(I.closed_card, "")


## He wants `cost` paperwork and there is `have`; `stops` when houses would join by themselves.
func update(cost: float, have: float, stops: bool) -> void:
	if _is_closed:
		return
	_face.texture = S.head_of(inspector.wears())
	var left := -1.0
	var words := "" if inspector.asked else I.form_wants % [roundi(cost), floori(have)]
	if inspector.arrived:
		left = inspector.inspecting_left
		words = I.form_costs if _plate.number > 0 and stops else I.form_looks
	elif inspector.is_walking():
		var away := inspector.seconds_away()
		var patience := inspector.patience_left()
		left = minf(away, patience)
		if patience <= away:
			words = I.form_gives_up
	else:
		words = I.form_delayed
	_line.theme_type_variation = &"SlipTextRed" if have < cost and not inspector.asked and inspector.is_walking() else &"SlipText"
	_write(_target, words, left)
