class_name ExposureDial
extends Control
## Top right (the UI brief, "Exposure counts inspectors"): a round paper dial with a red rim
## that fills with the exposure. So many hats as come at a time stand under the eye, with their number in words,
## and a line across the ring is where one more comes: its hat drops in then. What raises the eye
## says on its own slip what that brings (`warning`). A scrap under it says
## when the next one sets out. Until the exposure has risen once there is only the scrap. Under
## the hand a tag under the scrap says it in words, and under that hangs the way to lower it (BuryButton)
## for as long as the hand is on either.

const S: UiSettings = preload("res://data/ui.tres")
const I: InspectorSettings = preload("res://data/inspectors.tres")
const SEGMENTS := 48
const TAG_GAP := 12.0   # from the scrap to the tag, and from that to the button
const REACH := 14.0     # round the button and up to the ring: the hand's way from one to the other

@export var faith: Faith
@export var inspectors: Inspectors
@export var economy: Economy

var _timer := 0.0
var _share := 0.0
var _line := ""
var _clock_only := true
var _foreseen := -1.0   # what the exposure would become; below 0: nothing to foresee
var _hats := 0         # so many stand there now,
var _drop := 0.0       # and the last is still so far up (1 to 0)
var _farewell := 0.0    # seconds it still says that nobody is left to send
var _tag := Label.new()
var _bury := BuryButton.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	inspectors.districts.block_changed.connect(func(_block: int, _state: Districts.State) -> void:
		if not FloatingNote.quiet:
			_farewell = S.dial_nobody_seconds)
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
	_bury.inspectors = inspectors
	_bury.faith = faith
	_bury.dial = self
	add_child(_bury)


## The ring and its scrap, not the corners between them.
func _has_point(at: Vector2) -> bool:
	return _is_on_ring(at + global_position) or _line != "" and _scrap().has_point(at)


## Hang the button that buries the file under the scrap, or take it away.
func _offer(on: bool) -> void:
	if on == _bury.visible:
		return
	_say(on or inspectors.districts.has_closed() and _is_on_ring(get_global_mouse_position()))
	_bury.visible = on
	Pointer.ask(self, on)


## Where what the hand is told begins: under the scrap, and under the tag.
func _foot() -> float:
	return _tag.position.y + _tag.size.y if _tag.visible else _scrap().end.y


## Is the hand on the ring, or on the button and the way there.
func _is_asked(at: Vector2) -> bool:
	if _is_on_ring(at):
		return true
	var way := _bury.get_global_rect()
	return _bury.visible and way.expand(Vector2(way.end.x, global_position.y + S.dial_size)).grow(REACH).has_point(at)


func _is_on_ring(at: Vector2) -> bool:
	return not _clock_only and (at - global_position - Vector2.ONE * S.dial_size / 2.0).length() < S.dial_size / 2.0


## What the dial and its scrap take of the screen.
func whole_rect() -> Rect2:
	var scrap := _scrap()
	return Rect2(global_position + Vector2(minf(scrap.position.x, 0.0), 0.0),
			Vector2(maxf(scrap.size.x, S.dial_size), _bury.position.y + _bury.size.y if _bury.visible else _foot()))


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
	_offer(now > 0.01 and economy.in_city and visible and _is_asked(get_global_mouse_position()))
	if _drop > 0.0:
		_drop = maxf(_drop - delta / S.dial_hat_seconds, 0.0)
		queue_redraw()
	if _foreseen >= 0.0 and _foreseen < _share:
		queue_redraw()   # the stripes blink
	var turning := absf(now - _share) > S.dial_turn * delta and absf(now - _share) > 0.005
	if _timer > 0.0 and not turning:
		return
	_timer = S.refresh
	# A jump turns the ring, forward or back.
	var share := move_toward(_share, now, S.dial_turn * delta) if turning else now
	var clock := "%d:%02d" % [floori(inspectors.next_in / 60.0), ceili(inspectors.next_in) % 60]
	var line := S.dial_clock % clock
	if not inspectors.out.is_empty():
		line = S.dial_out if inspectors.out.size() == 1 else S.dial_out_more % inspectors.out.size()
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
		if inspectors.at_once() > _hats and _hats > 0 and not FloatingNote.quiet:
			_drop = 1.0
		_hats = inspectors.at_once()
		queue_redraw()
	_say(_bury.visible or inspectors.districts.has_closed() and _is_on_ring(get_global_mouse_position()))


## The tag under the dial while the hand is on it.
func _say(on: bool) -> void:
	_tag.visible = on
	if not on:
		return
	var now := inspectors.at_once()
	var words := S.dial_tag + "\n" + (S.dial_tag_one if now == 1 else S.dial_tag_more % S.number_word(now))
	if now < I.most_out:
		words += S.dial_tag_next % S.number_word(now + 1).to_lower()
	elif not inspectors.is_hurried():
		words += S.dial_tag_sooner % roundi(I.hurried_visit)
	if _tag.text != words:
		_tag.text = words
		_tag.reset_size()
	_tag.position = Vector2(S.dial_size - _tag.size.x, _scrap().end.y + TAG_GAP)
	_bury.position = Vector2(S.dial_size - S.bury_size.x, _foot() + TAG_GAP)


## What `more` exposure would bring from then on, in words; "" for nothing new.
static func warning(of: Inspectors, more: float) -> String:
	var then := of.brings(more)
	if then == 0 or not of.districts.has_closed():
		return ""
	return S.dial_sooner % roundi(I.hurried_visit) if then == Inspectors.SOONER else S.dial_from_then % S.number_word(then)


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
	_draw_hats(mid + Vector2(0.0, 24.0))
	var words := get_theme_font(&"font", &"Label")
	draw_string(words, Vector2(0.0, half + 42.0), S.dial_at_a_time % _hats, HORIZONTAL_ALIGNMENT_CENTER, S.dial_size, 16, S.ink)
	for n in range(1, ceili(I.per_exposure)):
		var way := Vector2.from_angle(-PI / 2.0 + TAU * n / I.per_exposure)
		draw_line(mid + way * (half - S.dial_mark), mid + way * (half + 4.0), S.ink, 3.0, true)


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


## The hats side by side on a line, its middle at `at`; the newest may still be on its way down.
func _draw_hats(at: Vector2) -> void:
	for k in _hats:
		var brim := at + Vector2((k - (_hats - 1) / 2.0) * S.dial_hat, 0.0)
		var ink := S.ink
		if k == _hats - 1 and _drop > 0.0:
			brim.y -= S.dial_hat_drop * _drop * _drop
			ink = S.red
		draw_line(brim - Vector2(6.0, 0.0), brim + Vector2(6.0, 0.0), ink, 2.5, true)
		draw_rect(Rect2(brim + Vector2(-4.0, -9.0), Vector2(8.0, 9.0)), ink)


## `text` with its middle at `x` and its baseline at `y`.
func _centred(text: String, x: float, y: float, color: Color) -> void:
	var font := get_theme_font(&"font", &"Number")
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x
	draw_string(font, Vector2(x - wide / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, color)
