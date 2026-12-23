class_name Certificate
extends Control
## City Hall's certificate of occupancy, issued under protest: a cream sheet in a double
## gold frame with the district's name, why it is yours, the god's signature and a gold
## seal with the way it was won. `play` lands it, then presses the seal on.

const S: UiSettings = preload("res://data/ui.tres")
const D: DistrictSettings = preload("res://data/districts.tres")
const FRAME := 16.0
const SEAL := Rect2(418, 358, 170, 170)

var _paper := GradientTexture2D.new()
var _name := Label.new()
var _words := Label.new()
var _seal := Control.new()
var _seal_word := ""


func _init(sheet: Vector2) -> void:
	size = sheet
	pivot_offset = sheet / 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.gradient = Gradient.new()
	_paper.gradient.colors = [S.won_paper, S.won_paper_edge]
	_paper.fill = GradientTexture2D.FILL_RADIAL
	_paper.fill_from = Vector2(0.4, 0.3)
	_paper.fill_to = Vector2(1.0, 1.0)
	_line(Label.new(), 60.0, &"CertHeader", D.won_header)
	_line(Label.new(), 86.0, &"CertHeader", D.won_form)
	_line(_name, 128.0, &"CertName", "")
	_line(Label.new(), 198.0, &"CertTitle", D.captured_title.trim_prefix("%s").strip_edges())
	_line(_words, 296.0, &"CardLine", "")
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.size = Vector2(680.0, 64.0)
	_words.position.x = (size.x - _words.size.x) / 2.0
	var signature := Label.new()
	signature.text = D.won_signature
	signature.theme_type_variation = &"Handwriting"
	signature.position = Vector2(122.0, 476.0)
	signature.rotation_degrees = -4.0
	add_child(signature)
	_seal.position = SEAL.position
	_seal.size = SEAL.size
	_seal.pivot_offset = SEAL.size / 2.0
	_seal.draw.connect(_draw_seal)
	add_child(_seal)


## Whose it is, why, and the word on the seal.
func tell(district: String, words: String, seal: String) -> void:
	_name.text = district
	_words.text = words
	_seal_word = seal
	_seal.queue_redraw()


## Land on the desk, then the seal.
func play() -> void:
	var tilt := rotation
	scale = Vector2.ONE * 1.5
	modulate.a = 0.0
	rotation = tilt - 0.12
	_seal.scale = Vector2.ONE * 2.0
	_seal.modulate.a = 0.0
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, ^"scale", Vector2.ONE, S.won_land_seconds)
	tween.parallel().tween_property(self, ^"rotation", tilt, S.won_land_seconds)
	tween.parallel().tween_property(self, ^"modulate:a", 1.0, S.won_land_seconds * 0.5)
	tween.tween_property(_seal, ^"scale", Vector2.ONE, S.won_step_seconds)
	tween.parallel().tween_property(_seal, ^"modulate:a", 1.0, S.won_step_seconds * 0.5)


func _line(label: Label, y: float, look: StringName, text: String) -> void:
	label.text = text
	label.theme_type_variation = look
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position.y = y
	label.size.x = size.x
	add_child(label)


func _draw() -> void:
	for k in 5:
		draw_rect(Rect2(Vector2(3.0 + k, 6.0 + 5.0 * k), size), Color(S.paper_shadow, 0.12))
	var r := Rect2(Vector2.ZERO, size)
	draw_texture_rect(_paper, r, false)
	for inset: float in [FRAME - 7.0, FRAME, FRAME + 3.0]:
		draw_rect(r.grow(-inset), S.won_edge, false, 1.0)
	draw_line(Vector2(100.0, 522.0), Vector2(380.0, 522.0), S.ink, 1.5)
	draw_string(get_theme_font(&"font", &"Label"), Vector2(100.0, 542.0), D.won_signed,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.muted.darkened(0.3))


func _draw_seal() -> void:
	_seal.draw_texture_rect(S.seal_texture, Rect2(Vector2.ZERO, SEAL.size), false)
	var font := get_theme_font(&"font", &"Number")
	_seal.draw_string(font, Vector2(0.0, 86.0), _seal_word, HORIZONTAL_ALIGNMENT_CENTER, SEAL.size.x, 18, S.ink)
