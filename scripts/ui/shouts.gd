class_name Shouts
extends Control
## What somebody the hand throws shouts: a torn scrap of paper that flies along with him and
## is gone when he lands; pink for City Hall, plain for ours. One at a time, never the same
## line twice in a row nor twice from the same person, and never over something the hand can
## press, nor while a paper is open on the desk. An inspector who has had enough says his last word here too.

const S: UiSettings = preload("res://data/ui.tres")
const I: InspectorSettings = preload("res://data/inspectors.tres")
const FALLS := -1.0    # metres a second down: he is on his way to the ground
const LANDED := -0.3   # and that slow again: he is there

@export var hand: GodHand
@export var inspectors: Inspectors
@export var frame: DeskFrame
@export var camera: Camera3D

var _speaker: Node3D
var _lines := PackedStringArray()   # as they stand on the scrap
var _paper := Color.WHITE
var _left := 0.0
var _flying := false   # it stays until he has landed
var _fell := false
var _height := 0.0     # of him over the ground, a moment ago
var _last := ""
var _torn := PackedVector2Array()   # the scrap's outline, round its middle


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.released.connect(_on_released)
	inspectors.sent_home.connect(func(who: Inspector) -> void:
		_say(who, I.home_words, I.home_seconds, false))
	inspectors.shift_over.connect(func(who: Inspector) -> void:
		_say(who, I.shift_words, I.home_seconds, false))
	set_process(false)


func _on_released(body: Node3D, speed: float) -> void:
	var voice := _voice_of(body)
	if voice == &"":
		return
	if speed <= 0.0:
		if body is Inspector:
			_pick(body, S.shout_put_down, S.shout_seconds, false)
	else:
		_pick(body, S.shout_lines[voice], S.shout_longest, true)


## Whose lines `body` shouts; &"" for a thing that has nothing to say.
func _voice_of(body: Node3D) -> StringName:
	if body is Inspector:
		match (body as Inspector).look:
			Inspector.Look.HELMET:
				return &"helmet"
			Inspector.Look.NEIGHBOUR:
				return &"neighbour"
		return &"inspector"
	if body is Taxi:
		return &"taxi"
	if body is Citizen:
		match (body as Citizen).resident.rank:
			Resident.Rank.AGENT:
				return &"fixer"
			Resident.Rank.MISSIONARY:
				return &"rep"
			Resident.Rank.HIGH_PRIEST:
				return &"secretary"
	return &""


## One of `lines` that `who` hasn't said yet and nobody said just now, if there is one.
func _pick(who: Node3D, lines: Array, seconds: float, flying: bool) -> void:
	var said: Array = who.get_meta(&"said", [])
	var open := lines.filter(func(one: String) -> bool: return one != _last and not said.has(one))
	if open.is_empty():
		return
	var line: String = open.pick_random()
	who.set_meta(&"said", said + [line])
	_say(who, line, seconds, flying)


func _say(who: Node3D, line: String, seconds: float, flying: bool) -> void:
	_last = line
	_speaker = who
	_paper = S.shout_pink if who is Inspector else S.shout_paper
	_left = seconds
	_flying = flying
	_fell = false
	_height = who.global_position.y
	_lines = PackedStringArray([line])
	var font := get_theme_font(&"font", &"Heading")
	if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.shout_font).x > S.shout_widest:
		@warning_ignore("integer_division")
		var half := line.rfind(" ", line.length() / 2 + 2)
		_lines = PackedStringArray([line.left(half), line.substr(half + 1)])
	_tear()
	set_process(true)


## The outline of a scrap torn round the words: straight along the top, ragged at the ends.
func _tear() -> void:
	var font := get_theme_font(&"font", &"Heading")
	var half := Vector2(0.0, S.shout_font * 1.25 * _lines.size() / 2.0) + S.shout_margin
	for line in _lines:
		half.x = maxf(half.x, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.shout_font).x / 2.0
				+ S.shout_margin.x)
	_torn.clear()
	var corners := [-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]
	for k in 4:
		var from: Vector2 = corners[k]
		var to: Vector2 = corners[(k + 1) % 4]
		var steps := maxi(2, roundi(from.distance_to(to) / S.shout_tear.x))
		var out := (to - from).orthogonal().normalized()
		for n in steps:
			_torn.append(from.lerp(to, float(n) / steps) + out * randf_range(-1.0, 1.0) * S.shout_tear.y)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(_speaker) or hand.held == _speaker:
		_speaker = null
		set_process(false)
	elif _flying and delta > 0.0:
		var speed := (_speaker.global_position.y - _height) / delta
		_height = _speaker.global_position.y
		_fell = _fell or speed < FALLS
		if _fell and speed > LANDED:
			_flying = false
			_left = S.shout_after
	queue_redraw()


func _draw() -> void:
	if _speaker == null or frame.is_open():
		return
	var head := _speaker.global_position + Vector3.UP * S.speech_lift
	if camera.is_position_behind(head):
		return
	var at := camera.unproject_position(head)
	if not get_rect().has_point(at):
		return
	var box := Rect2(_torn[0], Vector2.ZERO)
	for p in _torn:
		box = box.expand(p)
	box.position = at - Vector2(box.size.x / 2.0, box.size.y + S.speech_gap)
	box = frame.inside(box, at)
	if frame.is_covered(box, null) or _is_pressable(box):
		return
	draw_set_transform(box.get_center() + Vector2(2.0, 5.0), deg_to_rad(S.shout_tilt))
	draw_colored_polygon(_torn, S.paper_shadow)
	draw_set_transform(box.get_center(), deg_to_rad(S.shout_tilt))
	draw_colored_polygon(_torn, _paper)
	var font := get_theme_font(&"font", &"Heading")
	var step := S.shout_font * 1.25
	var y := -step * _lines.size() / 2.0 + S.shout_font
	for line in _lines:
		var wide := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.shout_font).x
		draw_string(font, Vector2(-wide / 2.0, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.shout_font, S.ink)
		y += step


## Is there a paper under `box` that takes a click.
func _is_pressable(box: Rect2) -> bool:
	for x: float in [0.0, 0.5, 1.0]:
		for y: float in [0.0, 1.0]:
			if hand.paper_at(box.position + box.size * Vector2(x, y)):
				return true
	return false
