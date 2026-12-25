class_name YawnPapers
extends Control
## What the desk says while a yawn (Yawns) hangs from the glove's finger: nothing but whom it would put to
## sleep here. All other papers lie down until it is over. A click lets it go, a right click or Esc puts it
## back. When the moon is gone City Hall's form about it lies there for a moment.

## A yawn was taken.
signal opened

const S: ShrineSettings = preload("res://data/shrine.tres")
const F: FavourSettings = preload("res://data/favour.tres")
const U: UiSettings = preload("res://data/ui.tres")
const Sfx := preload("res://scripts/sfx.gd")
const LINE := 21.0

@export var yawns: Yawns
@export var frame: DeskFrame
@export var signs: InspectorSigns
@export var camera: Camera3D

## Where the paper lies that says whom a yawn would reach, while the hand is on its tag.
var offer := Rect2()

var _quiet: QuietDesk
var _right_at := Vector2.INF
var _clock := 0.0
var _form_left := 0.0
var _shakes := 0.0   # seconds the tag still says no

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_quiet = QuietDesk.new(get_parent() as Control)
	yawns.changed.connect(_on_changed)
	yawns.missed.connect(func() -> void:
		_shakes = S.tag_shakes
		Sfx.ui(get_tree(), &"error"))
	yawns.woke.connect(func() -> void: _form_left = S.form_seconds)
	set_process(false)


func is_open() -> bool:
	return yawns.state in [Yawns.State.HELD, Yawns.State.FALLING]


## Does City Hall's form about it lie there.
func has_form() -> bool:
	return _form_left > 0.0


func put_away() -> void:
	yawns.put_back()


func _on_changed() -> void:
	set_process(true)
	queue_redraw()
	if yawns.state == Yawns.State.HELD:
		_clock = 0.0
		opened.emit()
		_quiet.hush([self, signs], S.hushes)
	elif yawns.state == Yawns.State.NONE and not yawns.is_offered:
		_quiet.speak(S.hushes)


func _process(delta: float) -> void:
	_clock += delta
	_shakes = maxf(_shakes - delta, 0.0)
	if yawns.is_running():
		_form_left -= delta
	if yawns.state == Yawns.State.NIGHT and yawns.clock >= S.desk_back:
		_quiet.speak(S.hushes)
	_place_offer()
	queue_redraw()
	if yawns.state == Yawns.State.NONE and _form_left <= 0.0 and not yawns.is_offered:
		set_process(false)


func _input(event: InputEvent) -> void:
	if yawns.state != Yawns.State.HELD:
		return
	if event.is_action_pressed(&"ui_cancel"):
		yawns.put_back()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			_right_at = event.position
		elif event.position.distance_to(_right_at) < FavourPapers.CLICK:
			yawns.put_back()


func _draw() -> void:
	if yawns.state == Yawns.State.HELD:
		_draw_held(get_local_mouse_position())
	elif _form_left > 0.0:
		_draw_form()
	elif yawns.is_offered:
		_draw_offer()


## Over the place where one would do most: how many it would reach there. The signs under it go.
func _place_offer() -> void:
	var before := offer
	offer = Rect2()
	if yawns.is_offered and yawns.state == Yawns.State.NONE and not yawns.reached().is_empty() and not EdgeLabel.is_out(camera, yawns.at):
		var wide := _body.get_string_size(_offer_words(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.tag_text).x + 28.0
		var top := camera.unproject_position(yawns.at + camera.global_basis.y * S.reach)
		offer = frame.inside(Rect2(top - Vector2(wide / 2.0, LINE + 26.0), Vector2(wide, LINE + 14.0)), Vector2.INF)
	if offer != before:
		frame.turned.emit()


func _in_words(count: int, one: String, more: String) -> String:
	return one if count == 1 else more % (U.number_word(count) if count < U.party_numbers.size() else str(count))


func _offer_words() -> String:
	return _in_words(yawns.reached().size(), S.offer_one, S.offer_words)


func _draw_offer() -> void:
	if not offer.has_area():
		return
	Ink.paper(self, offer, U.god_paper, U.god_ink)
	draw_string(_body, offer.position + Vector2(14.0, 24.0), _offer_words(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.tag_text, U.ink)


## On the glove's finger, and beside it what it would do.
func _draw_held(at: Vector2) -> void:
	FavourPapers.draw_glove(self, at, S.glove_turned, S.glove_high)
	draw_texture_rect(S.picture_at(_clock), Rect2(at + S.held_at - Vector2.ONE * S.held_wide / 2.0, Vector2.ONE * S.held_wide), false)
	var men := yawns.reached()
	var count := men.size()
	var words := S.sleep_nobody if count == 0 else S.sleep_line if count == 1 else S.sleep_lines
	if men.any(func(man: Inspector) -> bool: return man is Clerk):
		words = S.sleep_clerk
	var lines := words.split("\n")
	var title := _in_words(count, S.sleep_one, S.sleep_title) if count > 0 else ""
	var wide := _head.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.tag_title).x
	for line in lines:
		wide = maxf(wide, _body.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.tag_text).x)
	var room := Vector2(wide + 28.0, LINE * (lines.size() + int(count > 0)) + 18.0)
	var r := Rect2(at + S.tag_at, room)
	if r.end.x > size.x - U.frame_edge:
		r.position.x = at.x - S.tag_at.x - room.x
	r.position.y = minf(r.position.y, size.y - U.frame_edge - room.y)
	r.position.x += sin(_shakes * TAU * 6.0) * 9.0 * _shakes / S.tag_shakes
	Ink.paper(self, r, U.god_paper, U.god_ink)
	var y := r.position.y + 26.0
	if count > 0:
		draw_string(_head, Vector2(r.position.x + 14.0, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.tag_title, U.ink)
		y += LINE
	for line in lines:
		draw_string(_body, Vector2(r.position.x + 14.0, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, F.tag_text, U.ink)
		y += LINE


## City Hall noticed. Nobody can press it, and nothing is taken.
func _draw_form() -> void:
	var up := minf(minf(_form_left, S.form_seconds - _form_left) / S.hushes, 1.0)
	var foot := size.y - 58.0 + (1.0 - up) * (S.form_size.y + 70.0)
	draw_set_transform(Vector2(size.x / 2.0, foot - S.form_size.y / 2.0), S.form_turned)
	var r := Rect2(-S.form_size / 2.0, S.form_size)
	Ink.paper(self, r, U.pink)
	var x := r.position.x + 18.0
	draw_string(_number, Vector2(x, r.position.y + 28.0), S.form_head, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, U.red)
	draw_string(_body, Vector2(x, r.position.y + 58.0), S.form_title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 26, U.ink)
	draw_string(_number, Vector2(x, r.position.y + 84.0), S.form_fee, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, U.ink)
	draw_string(_number, Vector2(x, r.position.y + 106.0), S.form_by, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, U.ink)
	draw_set_transform(Vector2.ZERO)
