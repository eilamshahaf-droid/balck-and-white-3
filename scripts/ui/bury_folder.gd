class_name BuryFolder
extends OfficeCard
## Burying the file: a folder with the report on the Committee sticking out of it. When it
## is agreed to, the report slides in and the folder drops off the lower edge of the
## screen.

const FRONT := 100.0   # where the folder's front begins
const LINES := [0.8, 0.6, 0.9, 0.4]   # how far each line of the report runs across it

var _report := Control.new()
var _front := Control.new()


func _init() -> void:
	size = S.bury_size
	_report.position = Vector2(30.0, -10.0)
	_report.size = Vector2(size.x - 70.0, 200.0)
	_report.rotation_degrees = -2.0
	_report.draw.connect(_draw_report)
	add_child(_report)
	_front.position.y = FRONT
	_front.size = Vector2(size.x, size.y - FRONT)
	_front.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, _front.size)
		_front.draw_rect(Rect2(Vector2(0.0, -4.0), Vector2(size.x, 4.0)), Color(S.paper_shadow, 0.2))
		_front.draw_texture_rect(S.kraft_texture, r, true, S.kraft_tint))
	add_child(_front)
	for piece: Control in [_report, _front]:
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = S.bury_title
	title.theme_type_variation = &"SheetTitle"
	title.position = Vector2(34.0, FRONT + 22.0)
	add_child(title)
	_lay(Vector2(34.0, FRONT + 86.0), size.x - 68.0, 26.0, S.bury_yes)


func play_out() -> void:
	var tween := create_tween()
	tween.tween_property(_report, ^"position:y", FRONT, S.card_sign_seconds)
	tween.parallel().tween_property(_report, ^"rotation", 0.0, S.card_sign_seconds)
	tween.tween_property(self, ^"position:y", get_viewport_rect().size.y + 40.0, S.card_go_seconds) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(finished.emit)


func _draw() -> void:
	draw_rect(Rect2(24.0, -26.0, 200.0, 30.0), S.manila.darkened(0.06))
	Ink.paper(self, Rect2(Vector2.ZERO, size), S.manila.darkened(0.06))


func _draw_report() -> void:
	Ink.paper(_report, Rect2(Vector2.ZERO, _report.size), S.dial_face)
	_report.draw_string(get_theme_font(&"font", &"FormHeader"), Vector2(22.0, 34.0), S.bury_report,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)
	# What it says is blacked out.
	var y := 46.0
	for share: float in LINES:
		_report.draw_rect(Rect2(22.0, y, (_report.size.x - 44.0) * share, 8.0), Color(S.ink, 0.85))
		y += 14.0
