class_name RoomTotals
extends PanelContainer
## The index card in the room editor: what this building's rooms come to and what the
## Committee has and can keep. With a room in the hand each number shows what it would
## become.

const U: UiSettings = preload("res://data/ui.tres")

var settings: DollhouseSettings
var rooms: Rooms
var followers: Followers
var treasury: Treasury
var faith: Faith
var population: Population

var _lines := VBoxContainer.new()
var _labels := {}   # line name -> Label


func _ready() -> void:
	theme_type_variation = &"Slip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.add_theme_constant_override(&"separation", 0)
	add_child(_lines)
	_head("This building")
	for line: StringName in [&"followers", &"sellers", &"clerks", &"impression", &"security", &"upkeep"]:
		_line(line, &"SlipText")
	_line(&"short", &"RateDown")
	_head("The Committee")
	for line: StringName in [&"money", &"paperwork", &"reps"]:
		_line(line, &"SlipText")


## Write the card for building `index`, with `kind` (or null) in the hand.
func refresh(index: int, kind: RoomKind) -> void:
	var t := rooms.totals_of(index)
	var plan := kind if kind else RoomKind.new()
	var homes := followers.room_of(index)
	var housed := plan.followers - plan.cells.size() * rooms.settings.followers_per_cell if kind else 0
	_write(&"followers", "Followers  %d of %s" % [followers.count_of(index), _to(homes, housed)], true)
	_write(&"sellers", "Sellers  %d of %s" % [followers.sellers_in(index), _to(t.sellers, plan.sellers)],
			t.sellers + plan.sellers > 0)
	_write(&"clerks", "Clerks  %d of %s" % [followers.clerks_in(index), _to(t.clerks, plan.clerks)],
			t.clerks + plan.clerks > 0)
	_write(&"impression", "Impression nearby  +%s" % _to(roundi(t.impression), roundi(plan.impression)),
			t.impression + plan.impression > 0.0)
	_write(&"security", "Security  %s" % _to(t.security, plan.security), t.security + plan.security > 0)
	_write(&"upkeep", "Upkeep  $%s / min" % _to(roundi(t.upkeep), roundi(plan.upkeep)),
			t.upkeep + plan.upkeep > 0.0)
	var short := maxi(t.clerks - followers.clerks_in(index), 0) \
			+ maxi(t.sellers - followers.sellers_possible(index), 0)
	_write(&"short", "%d more must live here to work" % short, short > 0)
	_write(&"money", "Money  $%d of $%s" % [floori(treasury.money),
			_to(roundi(followers.money_cap()), roundi(plan.money_cap))], true)
	_write(&"paperwork", "Paperwork  %d of %s" % [floori(faith.belief_pool),
			_to(roundi(followers.paperwork_cap()), roundi(plan.paperwork_cap))], true)
	_write(&"reps", "Reps out  %d of %s" % [population.reps_out, _to(followers.rep_cap(), plan.reps)], true)


## `now`, and what it becomes with `more`.
func _to(now: int, more: int) -> String:
	return "%d → %d" % [now, now + more] if more != 0 else str(now)


func _write(line: StringName, text: String, shown: bool) -> void:
	var label: Label = _labels[line]
	label.visible = shown
	if label.text != text:
		label.text = text


func _head(text: String) -> void:
	if _lines.get_child_count() > 0:
		_lines.add_child(HSeparator.new())
	var label := Label.new()
	label.theme_type_variation = &"FormHeader"
	label.text = text.to_upper()
	_lines.add_child(label)


func _line(line: StringName, look: StringName) -> void:
	var label := Label.new()
	label.theme_type_variation = look
	label.custom_minimum_size.y = settings.line_height
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lines.add_child(label)
	_labels[line] = label
