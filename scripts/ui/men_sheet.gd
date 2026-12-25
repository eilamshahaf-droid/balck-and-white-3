class_name MenSheet
extends PinkSlip
## City Hall's one pink paper about all inspectors while two or more are out (AuditForms): at the top what each
## of them takes, under that a line for each with the house he is after and how soon, the soonest first; last, grey and
## without a clock, whoever gives up on the way. A click on a line goes to him. The lines keep their places while the hand is on them.

## A click on the line that says what `form` would.
signal asked_about(form: AuditForm)

var _rows: Array[AuditForm] = []   # the slips it stands for; null where one has gone under the hand
var _hot := -1                     # the line under the hand
var _have := 0.0


func _ready() -> void:
	theme_type_variation = &"PinkForm"
	mouse_entered.connect(_on_pointed.bind(true))
	mouse_exited.connect(func() -> void:
		_on_pointed(false)
		_hot = -1)
	tree_exiting.connect(_on_pointed.bind(false))


## It stands for `forms` now, of whom each wants his share of the `have` sheets there are.
func update(forms: Array[AuditForm], have: float) -> void:
	_have = have
	if _is_hot:
		for k in _rows.size():
			if not forms.has(_rows[k]):
				_rows[k] = null
		_rows.append_array(forms.filter(func(form: AuditForm) -> bool: return not _rows.has(form)))
	else:
		_rows = forms.duplicate()
		_rows.sort_custom(func(a: AuditForm, b: AuditForm) -> bool:
			return a.seconds_left() < b.seconds_left() if a.gives_up() == b.gives_up() else b.gives_up())
	custom_minimum_size = Vector2(S.form_size.x, _top() + _rows.size() * S.men_line + S.men_pad)
	size = custom_minimum_size
	queue_redraw()


## What everybody on his way takes, or -1 when they don't all want the same.
func _each() -> int:
	var out := -1
	for form in _rows:
		if form == null or form.wants() < 0 or form.gives_up():
			continue
		if out >= 0 and out != form.wants():
			return -1
		out = form.wants()
	return out


func _top() -> float:
	return S.men_pad + (S.men_head if _each() >= 0 else 0.0)


func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	var at := floori((mouse.position.y - _top()) / S.men_line)
	if at < 0 or at >= _rows.size() or _rows[at] == null:
		at = -1
	if at != _hot:
		_hot = at
		queue_redraw()
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		accept_event()
		if _hot >= 0 and not leaving:
			asked_about.emit(_rows[_hot])


func _draw() -> void:
	var typed := get_theme_font(&"font", &"Number")
	var words := get_theme_font(&"font", &"Label")
	var each := _each()
	var x := S.men_pad + S.men_face.x + 10.0
	var first := _rows.filter(func(form: AuditForm) -> bool: return form != null)
	if not first.is_empty() and (each >= 0 or first.all(func(form: AuditForm) -> bool: return form.house_number() > 0)):
		draw_texture_rect(_head_of(first[0]), Rect2(Vector2(S.men_pad, S.men_pad), S.men_face), false)
	if each >= 0:
		IconText.draw(self, Vector2(x, S.men_pad + S.men_base), I.men_take % [each, floori(_have)], words, 17,
				S.red if _have < each else S.ink)
	for k in _rows.size():
		var form := _rows[k]
		if form == null:
			continue
		var line := Rect2(4.0, _top() + k * S.men_line, size.x - 8.0, S.men_line)
		if k == _hot:
			draw_rect(line, S.yellow)
		var base := line.position.y + S.men_base
		var end := x
		var ink := S.muted if form.gives_up() else S.ink
		if form.house_number() > 0:
			var plate := Rect2(Vector2(x, line.get_center().y - S.plate_size.y / 2.0), S.plate_size)
			HousePlate.draw_on(self, plate, str(form.house_number()), false, S.plate_font, form.gives_up())
			end = plate.end.x
		else:
			draw_string(words, Vector2(S.men_pad, base), form.office(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, ink)   # a long name needs it all
			end = S.men_pad + words.get_string_size(form.office(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x
		var says := form.says_in_line(each)
		if form.count > 1:
			says = (S.form_many % form.count + "  " + says).strip_edges()
		IconText.draw(self, Vector2(end + 10.0, base), says, words, 16, ink)
		if form.seconds_left() < INF and not form.gives_up():
			var clock := PayScrap.clock(form.seconds_left())
			draw_string(typed, Vector2(size.x - S.men_pad - typed.get_string_size(clock, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x, base),
					clock, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, S.ink)


static func _head_of(form: AuditForm) -> Texture2D:
	return S.head_of(form.inspector.wears() if is_instance_valid(form.inspector) else Inspector.Wear.HAT)
