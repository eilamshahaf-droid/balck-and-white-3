class_name LoanTicket
extends OfficeCard
## The Office's loan as a pawn ticket. Signing it writes the god's "G." on the line; then
## the stub tears off and flies to the money on the numbers strip, where what is owed
## hangs until it is paid.

const STUB := 120.0

## Where the stub flies to on the screen.
var stub_to := Vector2.ZERO

var _stub := Control.new()
var _signature := Label.new()


func _init() -> void:
	size = S.loan_size
	_stub.size = Vector2(STUB, size.y)
	_stub.pivot_offset = _stub.size / 2.0
	_stub.draw.connect(_draw_stub)
	add_child(_stub)
	var left := STUB + 30.0
	for line: Array in [[S.loan_header, &"FormHeader", 28.0], [S.loan_title % roundi(_loan().loan_money), &"SignBig", 44.0]]:
		var label := Label.new()
		label.text = line[0]
		label.theme_type_variation = line[1]
		label.position = Vector2(left, line[2])
		add_child(label)
	_lay(Vector2(left, 138.0), size.x - left - 36.0, 26.0, S.loan_yes)
	_signature.text = S.loan_signature
	_signature.theme_type_variation = &"Handwriting"
	_signature.position = Vector2(left + 20.0, 276.0)
	_signature.visible_ratio = 0.0
	add_child(_signature)


static func _loan() -> FollowersSettings:
	return load("res://data/followers.tres")


## A click on the line signs too.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and _line().grow_individual(0.0, 44.0, 0.0, 10.0).has_point(event.position) and not _yes.disabled:
		agreed.emit()


func play_out() -> void:
	var tween := create_tween()
	tween.tween_property(_signature, ^"visible_ratio", 1.0, S.card_sign_seconds)
	tween.tween_interval(S.card_sign_seconds)
	tween.tween_property(_stub, ^"global_position", stub_to - _stub.size / 2.0, S.card_go_seconds) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_stub, ^"scale", Vector2.ONE * 0.15, S.card_go_seconds)
	tween.parallel().tween_property(_stub, ^"rotation", -1.4, S.card_go_seconds)
	tween.tween_callback(finished.emit)


func _line() -> Rect2:
	return Rect2(STUB + 30.0, 322.0, 300.0, 1.0)


func _draw() -> void:
	Ink.paper(self, Rect2(STUB, 0.0, size.x - STUB, size.y), S.ticket_paper)
	var line := _line()
	draw_line(line.position, Vector2(line.end.x, line.position.y), S.ink, 1.5)
	draw_string(get_theme_font(&"font", &"Label"), line.position + Vector2(0.0, 20.0), S.loan_sign_here,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.muted)


func _draw_stub() -> void:
	Ink.paper(_stub, Rect2(Vector2.ZERO, _stub.size), S.ticket_paper.darkened(0.08))
	_stub.draw_dashed_line(Vector2(STUB, 0.0), Vector2(STUB, size.y), S.kraft_edge, 3.0, 5.0)
	for y: float in [48.0, size.y - 48.0]:
		_stub.draw_circle(Vector2(32.0, y), 8.0, S.ink)
	var font := get_theme_font(&"font", &"FormHeader")
	var wide := font.get_string_size(S.loan_stub, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x
	_stub.draw_set_transform(Vector2(72.0, (size.y + wide) / 2.0), -PI / 2.0)
	_stub.draw_string(font, Vector2.ZERO, S.loan_stub, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, S.kraft_edge.darkened(0.2))
	_stub.draw_set_transform(Vector2.ZERO)
