class_name ExposureDial
extends Control
## Top right (the UI brief, "Exposure counts inspectors"): a round paper dial with a red rim
## that fills with the exposure. No numbers: a hat stands where one inspector more comes at a
## time, black once it is passed. A scrap under it says when the next one sets out. Until the
## exposure has risen once there is only the scrap. Under the hand a tag says it in words.

const S: UiSettings = preload("res://data/ui.tres")
const I: InspectorSettings = preload("res://data/inspectors.tres")
const SEGMENTS := 48
const TAG_GAP := 34.0   # from the tag to the ring, clear of a hat

@export var faith: Faith
@export var inspectors: Inspectors

var _timer := 0.0
var _share := 0.0
var _line := ""
var _clock_only := true
var _foreseen := -1.0   # what the exposure would become; below 0: nothing to foresee
var _tag := Label.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * S.dial_size
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -S.dial_size - S.dial_margin
	offset_right = -S.dial_margin
	offset_top = S.dial_margin
	offset_bottom = S.dial_margin + S.dial_size
	_tag.theme_type_variation = &"TagLabel"
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tag.custom_minimum_size.x = S.dial_tag_width
	_tag.visible = false
	add_child(_tag)


## What the dial and its scrap take of the screen.
func whole_rect() -> Rect2:
	var scrap := _scrap()
	return Rect2(global_position + Vector2(minf(scrap.position.x, 0.0), 0.0),
			Vector2(maxf(scrap.size.x, S.dial_size), scrap.end.y))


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
	var turning := absf(now - _share) > S.dial_turn * delta and absf(now - _share) > 0.005
	if _timer > 0.0 and not turning:
		return
	_timer = S.refresh
	# A jump turns the ring, forward or back.
	var share := move_toward(_share, now, S.dial_turn * delta) if turning else now
	var clock := "%d:%02d" % [floori(inspectors.next_in / 60.0), ceili(inspectors.next_in) % 60]
	var line := S.dial_out if not inspectors.out.is_empty() \
			else (S.dial_clock if faith.ever_exposed else S.dial_clock_alone) % clock
	if not is_equal_approx(share, _share) or line != _line or _clock_only == faith.ever_exposed:
		_clock_only = not faith.ever_exposed
		_share = share
		_line = line
		queue_redraw()
	_say(not _clock_only and Rect2(Vector2.ZERO, Vector2.ONE * S.dial_size).has_point(get_local_mouse_position()))


## The tag beside the dial while the hand is on it.
func _say(on: bool) -> void:
	_tag.visible = on
	if not on:
		return
	var now := inspectors.at_once()
	var words := S.dial_tag + "\n" + (S.dial_tag_one if now == 1 else S.dial_tag_more % S.number_word(now))
	if now < _most():
		words += S.dial_tag_next % S.number_word(now + 1).to_lower()
	words += "\n" + S.dial_tag_lower
	if _tag.text != words:
		_tag.text = words
		_tag.reset_size()
	_tag.position = Vector2(-_tag.size.x - TAG_GAP, S.dial_size / 2.0 - _tag.size.y / 2.0 + 20.0)


## The most inspectors that have a hat on the ring.
func _most() -> int:
	return ceili(I.per_exposure)


func _draw() -> void:
	var scrap := _scrap()
	draw_rect(Rect2(scrap.position + Vector2(1, 3), scrap.size), S.paper_shadow)
	draw_rect(scrap, S.tape_color)
	var out := not inspectors.out.is_empty()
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
	if _foreseen >= 0.0 and not is_equal_approx(_foreseen, _share):   # what it would add, or take off
		draw_arc(mid, ring, -PI / 2.0 + TAU * minf(_share, _foreseen), -PI / 2.0 + TAU * maxf(_share, _foreseen),
				SEGMENTS, Color(S.red, 0.5) if _foreseen > _share else S.good, S.dial_ring)
	_centred(S.dial_word, half, half - 6.0, S.ink)
	_draw_eye(mid + Vector2(0.0, 18.0))
	for n in range(2, _most() + 1):
		var at := (n - 1) / I.per_exposure
		_draw_hat(mid + Vector2.from_angle(-PI / 2.0 + TAU * at) * (half - 6.0), n, _share >= at)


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


## A hat and a number on a round paper: so many come at a time from here on.
func _draw_hat(at: Vector2, n: int, passed: bool) -> void:
	var r := S.dial_hat
	var ink := S.dial_face if passed else S.ink
	draw_circle(at, r, S.ink)
	draw_circle(at, r - 1.5, S.ink if passed else S.dial_face)
	var brim := at + Vector2(-5.0, 2.0)
	draw_line(brim - Vector2(12.0, 0.0), brim + Vector2(12.0, 0.0), ink, 3.5, true)
	draw_rect(Rect2(brim + Vector2(-7.5, -10.0), Vector2(15.0, 10.0)), ink)
	draw_circle(brim + Vector2(0.0, -9.0), 7.5, ink)
	draw_string(get_theme_font(&"font", &"Number"), at + Vector2(5.0, 18.0), str(n), HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, 17, ink)


## `text` with its middle at `x` and its baseline at `y`.
func _centred(text: String, x: float, y: float, color: Color) -> void:
	var font := get_theme_font(&"font", &"Number")
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x
	draw_string(font, Vector2(x - wide / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, color)
