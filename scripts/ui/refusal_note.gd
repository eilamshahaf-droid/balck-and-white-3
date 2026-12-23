class_name RefusalNote
extends Control
## The hand says no (the UI brief): the finger wags, and a torn paper note hangs from the
## glove's cuff in place of the building's tag, saying why and what would help. The
## building is outlined (WorldMarks). It goes after a few seconds, when
## the hand moves away or when the next wheel opens. `tell` hangs the same paper with one
## line and no wag, where nothing was refused.

const S: UiSettings = preload("res://data/ui.tres")

@export var campaigns: Campaigns
@export var tools: HandTools
@export var breaches: Breaches
@export var camera: Camera3D
@export var hand: GodHand
@export var marks: WorldMarks
@export var forms: AuditForms

var _title := ""
var _reason := ""
var _remedy := ""
var _building: Node3D  # the building refused, or null
var _left := 0.0       # seconds it still stays
var _from := Vector2.ZERO
var _cuff := Vector2.ZERO
var _edge := PackedVector2Array()   # the paper's torn outline


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)
	campaigns.mark_refused.connect(refuse)
	breaches.refused.connect(refuse)
	tools.refused.connect(refuse)
	tools.told.connect(tell)
	tools.opened.connect(_leave)


## Say no at `building` (null: on the ground) because of `why`: "reason: what to do".
func refuse(building: Node3D, why: String) -> void:
	hand.refuse()
	var parts := why.split(": ", true, 1)
	_title = S.note_title
	_reason = _sentence(parts[0])
	_remedy = _sentence(parts[1]) if parts.size() > 1 else ""
	if building:
		marks.show_refused(building)
	_hang_up(building)


## Say `line` about `building`: it wants nothing.
func tell(building: Node3D, line: String) -> void:
	_leave()
	_title = ""
	_reason = line
	_remedy = ""
	_hang_up(building)


func _hang_up(building: Node3D) -> void:
	_building = building
	_tear()
	_left = S.note_seconds
	_from = get_viewport().get_mouse_position()
	modulate.a = 1.0
	visible = true
	set_process(true)
	_hang()
	queue_redraw()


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


## Beside the refused building, clear of its outline, on a string from the cuff.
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
	var x := clear.end.x if right else maxf(clear.position.x - size.x, 0.0)
	var at := Vector2(x, top)
	if not at.is_equal_approx(position) or not (cuff - at).is_equal_approx(_cuff):
		position = at
		_cuff = cuff - at
		queue_redraw()


## Size the paper to its words and tear its lower edge.
func _tear() -> void:
	var width := maxf(_width(_title, &"Heading", &"Heading"),
			_width(_reason, &"Label", &"SlipText"))
	width = maxf(width, _width(_remedy, &"Label", &"SlipText"))
	var rows := 1 + int(_title != "") + int(_remedy != "")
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
	if _title != "":
		_write(at, _title, &"Heading", &"Heading", S.red)
		at.y += S.note_line
	_write(at, _reason, &"Label", &"SlipText", S.ink)
	at.y += S.note_line
	_write(at, _remedy, &"Label", &"SlipText", S.ink)


func _write(at: Vector2, text: String, face: StringName, sized: StringName, color: Color) -> void:
	draw_string(get_theme_font(&"font", face), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			get_theme_font_size(&"font_size", sized), color)


func _width(text: String, face: StringName, sized: StringName) -> float:
	return get_theme_font(&"font", face).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			get_theme_font_size(&"font_size", sized)).x


## "needs $150" -> "Needs $150."
static func _sentence(text: String) -> String:
	var out := text.left(1).to_upper() + text.substr(1)
	return out if out.ends_with(".") else out + "."
