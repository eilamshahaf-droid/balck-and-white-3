class_name AuditForm
extends PinkSlip
## City Hall's pink card about one inspector: his head with what he wears now, the number of the
## house he is after (or the name of the office), when he gets there and what he takes of what
## there is; while he looks round, what that costs. A click goes to him. While he lies where he was thrown he has none. One who passes for a
## neighbour has none until he stands at a door (NeighbourSlip has them all).

var inspector: Inspector

## So many men after the same house at the same second are on this one.
var count := 1

var _target := ""   # the name of the office; "" for a house of yours
var _is_closed := false
var _left := -1.0   # what its clock says
var _wants := -1    # sheets, while he has not asked
var _gives_up := false


## About `p_inspector`, who is after the house of yours with `number`, or with 0 the office
## called `target`.
func _init(p_inspector: Inspector, number: int, target: String, hides_glove: bool) -> void:
	super(hides_glove)
	inspector = p_inspector
	_plate.number = number
	_target = target if number == 0 else ""


## Says the card of `other` the same as this one.
func is_like(other: AuditForm) -> bool:
	return not _is_closed and not other._is_closed and other.inspector.building == inspector.building \
			and other.inspector.arrived == inspector.arrived and other._line.text == _line.text and other._face.texture == _face.texture \
			and absf(_left - other._left) <= S.form_together


## The number of the house he is after, 0 for an office, and then its name.
func house_number() -> int:
	return _plate.number


func office() -> String:
	return _target


## Seconds on its clock; INF without one.
func seconds_left() -> float:
	return _left if _left >= 0.0 else INF


## How many sheets he will ask for; -1 once he did.
func wants() -> int:
	return _wants


## The same in the few words of a line among others (MenSheet), where the top says that each wants `each`.
func says_in_line(each: int) -> String:
	if is_instance_valid(inspector) and inspector.arrived:
		return I.men_looks
	if is_instance_valid(inspector) and inspector.is_by_taxi():
		return I.taxi_line
	if _gives_up:
		return I.men_gives_up
	return "" if _wants < 0 or _wants == each else I.men_wants % _wants


## Does he give up before he gets to the house.
func gives_up() -> bool:
	return _gives_up


## Was he thrown and lies there: he isn't coming now.
func is_delayed() -> bool:
	return is_instance_valid(inspector) and not inspector.arrived and not inspector.is_walking() and not inspector.is_by_taxi()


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
	_wants = -1 if inspector.asked or inspector.arrived else roundi(cost)
	_gives_up = false
	var words := "" if inspector.asked else I.form_wants % [roundi(cost), floori(have)]
	if inspector.arrived:
		left = inspector.inspecting_left
		words = I.form_costs if _plate.number > 0 and stops else I.form_looks
	elif inspector.is_by_taxi():
		left = inspector.seconds_away()
		words = I.taxi_line
	elif inspector.is_walking():
		left = minf(inspector.seconds_away(), inspector.patience_left())
		_gives_up = inspector.gives_up()
		if _gives_up:
			words = I.form_gives_up
	_left = left
	_line.theme_type_variation = &"SlipTextRed" if have < cost and not inspector.asked and inspector.is_walking() else &"SlipText"
	_write(_target, words, left)
