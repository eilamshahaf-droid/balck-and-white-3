class_name ExposureDial
extends Control
## Top right (the UI brief, "Exposure counts inspectors"): a round paper dial with a red rim
## that fills with the exposure. No numbers: so many hats as come at a time stand under the eye,
## and outside the ring where one more comes, black once that is passed. A scrap under it says
## when the next one sets out. Until the exposure has risen once there is only the scrap. Under
## the hand a tag says it in words, and a click hangs the way to lower it under the scrap
## (BuryButton); a click elsewhere takes it away.

const S: UiSettings = preload("res://data/ui.tres")
const I: InspectorSettings = preload("res://data/inspectors.tres")
const SEGMENTS := 48
const TAG_GAP := 34.0   # from the tag to the ring, clear of a hat

@export var faith: Faith
@export var inspectors: Inspectors
@export var economy: Economy

var _timer := 0.0
var _share := 0.0
var _line := ""
var _clock_only := true
var _foreseen := -1.0   # what the exposure would become; below 0: nothing to foresee
var _farewell := 0.0    # seconds it still says that nobody is left to send
var _tag := Label.new()
var _bury := BuryButton.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	inspectors.districts.block_changed.connect(func(_block: int, _state: Districts.State) -> void:
		if not FloatingNote.quiet:
			_farewell = S.dial_nobody_seconds)
	custom_minimum_size = Vector2.ONE * S.dial_size
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	var margin := maxf(S.dial_margin, _overhang() + 4.0)
	offset_left = -S.dial_size - margin
	offset_right = -margin
	offset_top = S.dial_margin
	offset_bottom = S.dial_margin + S.dial_size
	_tag.theme_type_variation = &"TagLabel"
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tag.custom_minimum_size.x = S.dial_tag_width
	_tag.visible = false
	add_child(_tag)
	_bury.inspectors = inspectors
	_bury.faith = faith
	_bury.dial = self
	_bury.pressed.connect(_offer.bind(false))
	add_child(_bury)
	_bury.position = Vector2(S.dial_size - S.bury_size.x, S.dial_size + S.dial_scrap.y + 18.0)


## A click on the ring offers to bury the file; one anywhere else puts that away again.
func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed) or not is_visible_in_tree() \
			or not economy.in_city:   # the planner lies over it
		return
	var at := (event as InputEventMouseButton).position
	if _is_on_ring(at) and event.button_index == MOUSE_BUTTON_LEFT and faith.exposure > 0.01:
		_offer(not _bury.visible)
		get_viewport().set_input_as_handled()
	elif _bury.visible and not _bury.has_point(at):
		_offer(false)


func _offer(on: bool) -> void:
	_bury.visible = on
	Pointer.ask(self, on)


func _is_on_ring(at: Vector2) -> bool:
	return not _clock_only and (at - global_position - Vector2.ONE * S.dial_size / 2.0).length() < S.dial_size / 2.0


## What the dial and its scrap take of the screen.
func whole_rect() -> Rect2:
	var scrap := _scrap()
	return Rect2(global_position + Vector2(minf(scrap.position.x, 0.0), 0.0),
			Vector2(maxf(scrap.size.x, S.dial_size), _bury.position.y + _bury.size.y if _bury.visible else scrap.end.y))


## The scrap with the clock: under the dial, or in its place while there is none.
func _scrap() -> Rect2:
	return Rect2(Vector2(S.dial_size - S.dial_scrap.x, 0.0) if _clock_only
			else Vector2(S.dial_size - S.dial_scrap.x, S.dial_size + 6.0), S.dial_scrap)


## Show on the ring what the exposure would become; below 0: nothing.
func foresee(exposure: float) -> void:
	var to := minf(exposure, 1.0)
	if to != _foreseen:
		_foreseen = to
		queue_redraw()


func _process(delta: float) -> void:
	_timer -= delta
	var now := clampf(faith.exposure, 0.0, 1.0)
	if _bury.visible and now <= 0.01:
		_offer(false)
	if _foreseen >= 0.0 and _foreseen < _share:
		queue_redraw()   # the stripes blink
	var turning := absf(now - _share) > S.dial_turn * delta and absf(now - _share) > 0.005
	if _timer > 0.0 and not turning:
		return
	_timer = S.refresh
	# A jump turns the ring, forward or back.
	var share := move_toward(_share, now, S.dial_turn * delta) if turning else now
	var clock := "%d:%02d" % [floori(inspectors.next_in / 60.0), ceili(inspectors.next_in) % 60]
	var line := S.dial_out if not inspectors.out.is_empty() else S.dial_clock % clock
	if not inspectors.districts.has_closed():   # said once, and gone
		_farewell -= S.refresh
		line = S.dial_nobody if _farewell > 0.0 else ""
	visible = inspectors.districts.has_closed() or _farewell > 0.0
	if not visible:   # nobody is left to send
		_offer(false)
		return
	if not is_equal_approx(share, _share) or line != _line or _clock_only == faith.ever_exposed:
		_clock_only = not faith.ever_exposed
		_share = share
		_line = line
		queue_redraw()
	_say(inspectors.districts.has_closed() and _is_on_ring(get_global_mouse_position()))


## The tag beside the dial while the hand is on it.
func _say(on: bool) -> void:
	_tag.visible = on
	if not on:
		return
	var now := inspectors.at_once()
	var words := S.dial_tag + "\n" + (S.dial_tag_one if now == 1 else S.dial_tag_more % S.number_word(now))
	if now < StageProfile.now().at_once - 1 + _most():
		words += S.dial_tag_next % S.number_word(now + 1).to_lower()
	words += "\n" + S.dial_tag_lower
	if _tag.text != words:
		_tag.text = words
		_tag.reset_size()
	_tag.position = Vector2(-_tag.size.x - TAG_GAP, S.dial_size / 2.0 - _tag.size.y / 2.0 + 20.0)


## How far the papers with the hats stick out to the right of the dial.
func _overhang() -> float:
	var out := 0.0
	for n in range(2, _most() + 1):
		out = maxf(out, _mark_at(n).x + _mark_size(n).x / 2.0 - S.dial_size)
	return out


## The middle of the paper for `n` at a time: its inner end lies on the ring, the hats outside.
func _mark_at(n: int) -> Vector2:
	var out := Vector2.from_angle(-PI / 2.0 + TAU * (n - 1) / I.per_exposure)
	return Vector2.ONE * S.dial_size / 2.0 + out * (S.dial_size / 2.0 + S.dial_mark_out) \
			+ Vector2(signf(out.x) * (_mark_size(n).x - S.dial_mark) / 2.0, 0.0)


func _mark_size(n: int) -> Vector2:
	return Vector2((StageProfile.now().at_once - 1 + n) * S.dial_hat + 12.0, S.dial_mark)


## The most inspectors that have a hat on the ring.
func _most() -> int:
	return ceili(I.per_exposure)


func _draw() -> void:
	var scrap := _scrap()
	var out := not inspectors.out.is_empty()
	if _line != "":
		draw_rect(Rect2(scrap.position + Vector2(1, 3), scrap.size), S.paper_shadow)
		draw_rect(scrap, S.tape_color)
	_centred(_line, scrap.get_center().x, scrap.position.y + 22.0, S.red if out else S.ink)
	if _clock_only:
		return
	var half := S.dial_size / 2.0
	var mid := Vector2.ONE * half
	draw_circle(mid, half, S.dial_face)
	draw_arc(mid, half - S.dial_rim / 2.0, 0.0, TAU, SEGMENTS, S.ink, 2.0, true)
	var ring := half - S.dial_rim - S.dial_ring / 2.0
	draw_arc(mid, ring, 0.0, TAU, SEGMENTS, Color(S.red, 0.16), S.dial_ring)
	if _share > 0.0:
		draw_arc(mid, ring, -PI / 2.0, -PI / 2.0 + TAU * _share, SEGMENTS, S.red, S.dial_ring)
	if _foreseen > _share:   # what it would add
		draw_arc(mid, ring, -PI / 2.0 + TAU * _share, -PI / 2.0 + TAU * _foreseen, SEGMENTS, Color(S.red, 0.5), S.dial_ring)
	elif _foreseen >= 0.0 and _is_striped():
		_draw_stripes(mid, ring)
	_centred(S.dial_word, half, half - 26.0, S.ink)
	_draw_eye(mid - Vector2(0.0, 7.0))
	_draw_hats(mid + Vector2(0.0, 24.0), inspectors.at_once(), S.ink)
	var words := get_theme_font(&"font", &"Label")
	draw_string(words, Vector2(0.0, half + 42.0), S.dial_at_a_time, HORIZONTAL_ALIGNMENT_CENTER, S.dial_size, 16, S.ink)
	for n in range(2, _most() + 1):
		var at := (n - 1) / I.per_exposure
		_draw_hat(_mark_at(n), StageProfile.now().at_once - 1 + n, _share >= at,
				_foreseen >= 0.0 and _foreseen < at and _share >= at)


## The part that would go is striped now, or solid like the rest.
func _is_striped() -> bool:
	return fmod(Time.get_ticks_msec() / 1000.0 * S.dial_blinks, 1.0) < 0.6


func _draw_stripes(mid: Vector2, ring: float) -> void:
	var from := -PI / 2.0 + TAU * _foreseen
	var to := -PI / 2.0 + TAU * _share
	draw_arc(mid, ring, from, to, SEGMENTS, S.dial_face, S.dial_ring + 1.0)
	draw_arc(mid, ring, from, to, SEGMENTS, Color(S.red, 0.16), S.dial_ring)
	var step := deg_to_rad(S.dial_stripe) * 2.0
	var lean := Vector2(S.dial_ring / 2.0, step * 0.4)   # each leans over the ring
	var at := from + lean.y
	while at < to - lean.y:
		draw_line(mid + Vector2.from_angle(at - lean.y) * (ring - lean.x),
				mid + Vector2.from_angle(at + lean.y) * (ring + lean.x), S.red, ring * step / 2.0, true)
		at += step


func _draw_eye(at: Vector2) -> void:
	var lid := PackedVector2Array()
	for k in 13:
		var x := -1.0 + k / 6.0
		lid.append(at + Vector2(x * 15.0, -(1.0 - x * x) * 9.0))
	draw_polyline(lid, S.ink, 2.0, true)
	for k in lid.size():
		lid[k].y = 2.0 * at.y - lid[k].y
	draw_polyline(lid, S.ink, 2.0, true)
	draw_circle(at, 4.5, S.ink)


## A paper on the ring with `n` hats: so many come at a time from here on. One that would
## `leave` is crossed out.
func _draw_hat(at: Vector2, n: int, passed: bool, leave: bool) -> void:
	var half := Vector2(n * S.dial_hat + 12.0, S.dial_mark) / 2.0
	for step: float in [0.0, 1.5]:   # its edge, and the paper in it
		var paper := S.ink if step == 0.0 or passed else S.dial_face
		var r := half.y - step
		draw_rect(Rect2(at - Vector2(half.x - half.y, r), Vector2((half.x - half.y) * 2.0, r * 2.0)), paper)
		for side: float in [-1.0, 1.0]:
			draw_circle(at + Vector2(side * (half.x - half.y), 0.0), r, paper, true, -1.0, true)
	_draw_hats(at + Vector2(0.0, 5.0), n, S.dial_face if passed else S.ink)
	if leave:
		var across := Vector2(half.y, -half.y) * 1.2
		draw_line(at - across, at + across, S.ink, 9.0, true)
		draw_line(at - across, at + across, S.yellow, 4.0, true)


## `n` hats side by side on a line, its middle at `at`.
func _draw_hats(at: Vector2, n: int, ink: Color) -> void:
	for k in n:
		var brim := at + Vector2((k - (n - 1) / 2.0) * S.dial_hat, 0.0)
		draw_line(brim - Vector2(6.0, 0.0), brim + Vector2(6.0, 0.0), ink, 2.5, true)
		draw_rect(Rect2(brim + Vector2(-4.0, -9.0), Vector2(8.0, 9.0)), ink)


## `text` with its middle at `x` and its baseline at `y`.
func _centred(text: String, x: float, y: float, color: Color) -> void:
	var font := get_theme_font(&"font", &"Number")
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x
	draw_string(font, Vector2(x - wide / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, color)
