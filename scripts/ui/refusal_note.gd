class_name RefusalNote
extends Control
## The hand says no (the UI brief): the finger wags, and a torn paper note hangs from the
## glove's cuff in place of the building's tag, saying why and what would help. A
## building not impressed yet shows its impression as pips, and the building of yours
## where a room would help is outlined (WorldMarks). It goes after a few seconds, when
## the hand moves away or when the next wheel opens.

const S: UiSettings = preload("res://data/ui.tres")

@export var campaigns: Campaigns
@export var tools: HandTools
@export var districts: Districts
@export var impression: Impression
@export var camera: Camera3D
@export var hand: GodHand
@export var marks: WorldMarks
@export var forms: AuditForms

var _reason := ""
var _remedy := ""
var _filled := 0
var _pips := 0         # 0: the reason has no pips
var _building: Node3D  # the building refused, or null
var _helper: Node3D    # the building that would help, or null
var _left := 0.0       # seconds it still stays
var _from := Vector2.ZERO
var _cuff := Vector2.ZERO
var _edge := PackedVector2Array()   # the paper's torn outline


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)
	campaigns.mark_refused.connect(refuse)
	tools.refused.connect(refuse)
	tools.opened.connect(_leave)


## Say no at `building` (null: on the ground) because of `why`: "reason: what to do".
func refuse(building: Node3D, why: String) -> void:
	hand.refuse()
	_pips = 0
	var parts := why.split(": ", true, 1)
	_reason = _sentence(parts[0])
	_remedy = _sentence(parts[1]) if parts.size() > 1 else ""
	_helper = null
	_building = building
	var lines := PackedStringArray()
	var i := districts.index_of(building) if building else -1
	if i >= 0 and not districts.is_yours(i) and impression.why_not(i) == why:
		var advice := impression.advice(i)
		_count_pips(i)
		_remedy = S.note_no_place
		if advice:
			_remedy = (S.note_enough if advice.enough else S.note_helps) % advice.kind.title
			_helper = districts.buildings[advice.helper]
			lines = [S.note_helper % advice.kind.title, S.note_helper_gain % roundi(advice.gain)]
	if building:
		marks.show_refused(building, _helper, lines)
	_tear()
	_left = S.note_seconds
	_from = get_viewport().get_mouse_position()
	modulate.a = 1.0
	visible = true
	set_process(true)
	_hang()
	queue_redraw()


func _count_pips(i: int) -> void:
	var need := ceili(impression.required(districts.district_of(i)))
	_filled = floori(impression.of(i))
	_reason = S.note_impression
	if need > S.note_most_pips:
		_reason = "%s: %d of %d" % [S.note_impression, _filled, need]
	else:
		_pips = need


func _process(delta: float) -> void:
	_left -= delta
	if get_viewport().get_mouse_position().distance_to(_from) > S.note_leave:
		_left = minf(_left, S.note_fade)
	if _left <= 0.0:
		_leave()
		return
	modulate.a = minf(_left / S.note_fade, 1.0)
	_hang()


func _leave() -> void:
	visible = false
	set_process(false)
	marks.clear_refused()


## Beside the refused building, clear of its outline, on a string from the cuff: on the
## side away from the building that would help, if there is room.
func _hang() -> void:
	var cuff := camera.unproject_position(hand.global_position + Vector3.UP * S.cuff_lift)
	var clear := Rect2(cuff, Vector2.ZERO).grow_individual(S.cuff_string.x, 0.0, S.cuff_string.x, 0.0)
	if is_instance_valid(_building):
		var outline := marks.bounds_of(_building)
		if outline.has_area():
			clear = clear.merge(outline.grow(S.note_clear))
	var top := clampf(cuff.y + S.cuff_string.y - size.y / 2.0, 0.0,
			get_viewport_rect().size.y - size.y)
	var right := clear.end.x + size.x < forms.clear_to(top, top + size.y)
	if _helper and clear.position.x > size.x:
		right = right and camera.unproject_position(_helper.global_position).x < cuff.x
	var x := clear.end.x if right else maxf(clear.position.x - size.x, 0.0)
	var at := Vector2(x, top)
	if not at.is_equal_approx(position) or not (cuff - at).is_equal_approx(_cuff):
		position = at
		_cuff = cuff - at
		queue_redraw()


## Size the paper to its words and tear its lower edge.
func _tear() -> void:
	var width := maxf(_width(S.note_title, &"Heading", &"Heading"),
			_width(_reason, &"Label", &"SlipText") + _pips_width())
	width = maxf(width, _width(_remedy, &"Label", &"SlipText"))
	var rows := 2 + (1 if _remedy != "" else 0)
	size = Vector2(width, rows * S.note_line) + S.note_padding * 2.0
	_edge = PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0)])
	var x := size.x
	while x > 0.0:
		_edge.append(Vector2(x, size.y - randf() * S.note_tooth.y))
		x -= S.note_tooth.x * randf_range(0.6, 1.3)
	_edge.append(Vector2(0.0, size.y - randf() * S.note_tooth.y))


func _draw() -> void:
	draw_line(_cuff, Vector2(0.0 if _cuff.x < 0.0 else size.x, size.y / 2.0),
			S.ink.lightened(0.3), 1.5, true)
	draw_set_transform(Vector2(3, 4))
	draw_colored_polygon(_edge, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(_edge, S.note_paper)
	var at := S.note_padding + Vector2(0.0, S.note_line * 0.7)
	_write(at, S.note_title, &"Heading", &"Heading", S.red)
	at.y += S.note_line
	_write(at, _reason, &"Label", &"SlipText", S.ink)
	var x := at.x + _width(_reason, &"Label", &"SlipText") + S.note_pip * 3.0
	for i in _pips:
		var middle := Vector2(x + i * S.note_pip * 2.8, at.y - S.note_pip)
		if i < _filled:
			draw_circle(middle, S.note_pip, S.ink)
		else:
			draw_arc(middle, S.note_pip - 0.75, 0.0, TAU, 20, S.ink, 1.5, true)
	at.y += S.note_line
	_write(at, _remedy, &"Label", &"SlipText", S.ink)


func _write(at: Vector2, text: String, face: StringName, sized: StringName, color: Color) -> void:
	draw_string(get_theme_font(&"font", face), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			get_theme_font_size(&"font_size", sized), color)


func _width(text: String, face: StringName, sized: StringName) -> float:
	return get_theme_font(&"font", face).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			get_theme_font_size(&"font_size", sized)).x


func _pips_width() -> float:
	return S.note_pip * (3.0 + 2.8 * _pips) if _pips > 0 else 0.0


## "needs $150" -> "Needs $150."
static func _sentence(text: String) -> String:
	var out := text.left(1).to_upper() + text.substr(1)
	return out if out.ends_with(".") else out + "."
