class_name ExposureDial
extends Control
## Top right, a round paper dial with a red rim: a red ring fills with the exposure round
## the words, and under the percentage the time to the next inspector, or ON HIS WAY while one
## is out (the UI brief).

const S: UiSettings = preload("res://data/ui.tres")
const SEGMENTS := 48

@export var faith: Faith
@export var inspectors: Inspectors

var _timer := 0.0
var _share := 0.0
var _line := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * S.dial_size
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -S.dial_size - S.dial_margin
	offset_right = -S.dial_margin
	offset_top = S.dial_margin
	offset_bottom = S.dial_margin + S.dial_size


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = S.refresh
	var share := clampf(faith.exposure, 0.0, 1.0)
	var line := "ON HIS WAY" if not inspectors.out.is_empty() \
			else "VISIT IN %d:%02d" % [floori(inspectors.next_in / 60.0), ceili(inspectors.next_in) % 60]
	if not is_equal_approx(share, _share) or line != _line:
		_share = share
		_line = line
		queue_redraw()


func _draw() -> void:
	var half := S.dial_size / 2.0
	var mid := Vector2.ONE * half
	draw_circle(mid, half, S.dial_face)
	var ring := half - S.dial_rim - S.dial_ring / 2.0
	draw_arc(mid, ring, 0.0, TAU, SEGMENTS, Color(S.red, 0.12), S.dial_ring)
	if _share > 0.0:
		draw_arc(mid, ring, -PI / 2.0, -PI / 2.0 + TAU * _share, SEGMENTS, S.red, S.dial_ring)
	draw_arc(mid, half - S.dial_rim / 2.0, 0.0, TAU, SEGMENTS, S.red, S.dial_rim, true)
	_centred(&"Label", &"Caption", "EXPOSURE", half - 26.0, S.ink)
	_centred(&"Number", &"Number", "%d%%" % roundi(_share * 100.0), half + 8.0, S.ink)
	_centred(&"Label", &"Caption", _line, half + 32.0, S.red)


## `text` centred across the dial with its baseline at `y`, in the font of the theme's
## `face` type at the size of its `sized` type.
func _centred(face: StringName, sized: StringName, text: String, y: float, color: Color) -> void:
	var font := get_theme_font(&"font", face)
	var size_px := get_theme_font_size(&"font_size", sized)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	draw_string(font, Vector2((S.dial_size - w) / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			size_px, color)
