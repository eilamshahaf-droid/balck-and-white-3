class_name ExposureDial
extends Control
## Top right, a round paper dial with a red rim: a red ring fills with the exposure round
## the words, and under the percentage INSPECTOR and the time until the next one, or ON HIS WAY
## while one is out (the UI brief). Until the exposure has risen once it is only his clock.

const S: UiSettings = preload("res://data/ui.tres")
const SEGMENTS := 48

@export var faith: Faith
@export var inspectors: Inspectors

var _timer := 0.0
var _share := 0.0
var _line := ""
var _clock_only := true
var _foreseen := -1.0   # what the exposure would become; below 0: nothing to foresee


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * S.dial_size
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -S.dial_size - S.dial_margin
	offset_right = -S.dial_margin
	offset_top = S.dial_margin
	offset_bottom = S.dial_margin + S.dial_size


## Show what the exposure would become under the dial, "18% → 21%"; below 0: nothing.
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
	var line := "ON HIS WAY" if not inspectors.out.is_empty() \
			else "%d:%02d" % [floori(inspectors.next_in / 60.0), ceili(inspectors.next_in) % 60]
	if not is_equal_approx(share, _share) or line != _line or _clock_only == faith.ever_exposed:
		_clock_only = not faith.ever_exposed
		_share = share
		_line = line
		queue_redraw()


func _draw() -> void:
	var half := S.dial_size / 2.0
	var mid := Vector2.ONE * half
	draw_circle(mid, half, S.dial_face)
	draw_arc(mid, half - S.dial_rim / 2.0, 0.0, TAU, SEGMENTS, S.red, S.dial_rim, true)
	if _foreseen >= 0.0:
		_draw_foreseen()
	if _clock_only:
		_centred(&"Label", &"Caption", "INSPECTOR", half - 6.0, S.red)
		_centred(&"Number", &"Caption" if _line.length() > 5 else &"Number", _line, half + 22.0, S.red)
		return
	var ring := half - S.dial_rim - S.dial_ring / 2.0
	draw_arc(mid, ring, 0.0, TAU, SEGMENTS, Color(S.red, 0.12), S.dial_ring)
	if _share > 0.0:
		draw_arc(mid, ring, -PI / 2.0, -PI / 2.0 + TAU * _share, SEGMENTS, S.red, S.dial_ring)
	_centred(&"Label", &"Caption", "EXPOSURE", half - 30.0, S.ink)
	_centred(&"Number", &"Number", "%d%%" % roundi(_share * 100.0), half - 2.0, S.ink)
	_centred(&"Label", &"Caption", "INSPECTOR", half + 22.0, S.red)
	_centred(&"Label", &"Caption", _line, half + 42.0, S.red)


## White on red when it rises, on green when it falls; beside the dial while a form hangs
## under it.
func _draw_foreseen() -> void:
	var text := "%d%% → %d%%" % [roundi(faith.exposure * 100.0), roundi(_foreseen * 100.0)]
	var font := get_theme_font(&"font", &"Number")
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 24.0
	var at := Vector2(S.dial_size - wide, S.dial_size + 8.0) if inspectors.out.is_empty() \
			else Vector2(-wide - 10.0, S.dial_size / 2.0 - 16.0)
	draw_rect(Rect2(at, Vector2(wide, 32.0)), S.red if _foreseen > faith.exposure else S.good)
	draw_string(font, at + Vector2(12.0, 24.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)


## `text` centred across the dial with its baseline at `y`, in the font of the theme's
## `face` type at the size of its `sized` type.
func _centred(face: StringName, sized: StringName, text: String, y: float, color: Color) -> void:
	var font := get_theme_font(&"font", face)
	var size_px := get_theme_font_size(&"font_size", sized)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	draw_string(font, Vector2((S.dial_size - w) / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			size_px, color)
