class_name FixerCards
extends Control
## The Fixer's three cards, and once it is his the envelope, beside the key building he stands at, always in the same
## order: what each opens, costs and adds to the exposure. The one under the hand is
## yellow; the pink card over the building (KeyCases) and the exposure dial then say what
## it would change. A card that can't be had is grey and says why. With too many eyes on him
## all of them say so, and under them hangs the way out: bury the file (BuryButton). While the
## homes pull at that block the buttons that sign for its next house and stop its neighbours lie over them (`tags`).
## Over them he says that they have heard of him, once you hold an office: every order opens more.
## While he is still on his way one dashed line stands in their place.
## HandTools opens and closes them and asks which one was chosen.

const S: UiSettings = preload("res://data/ui.tres")
const SAID: SaidSettings = preload("res://data/said.tres")
const HEARD_INSET := 6.0   # round his face on that slip

## The Fixer has left the building the cards were for.
signal gone

@export var breaches: Breaches
@export var faith: Faith
@export var dial: ExposureDial
@export var forms: AuditForms
@export var cases: KeyCases
@export var marks: WorldMarks
@export var inspectors: Inspectors

## The card under the hand; -1 for none.
var highlighted := -1
## What can be done about the neighbours there (BuildingMenus); empty while the homes don't pull at them.
var tags: Array[Dictionary] = []

var _building: Node3D
var _actions: Array[FixerAction] = []
var _rects: Array[Rect2] = []
var _timer := 0.0
var _waits := Rect2()   # that line; empty once he is there
var _heard := Rect2()   # and what he says there then
var _low := false   # too many eyes on him
var _warn := ""      # what a loud one would bring (ExposureDial.warning)
var _bury := BuryButton.new()
var _signs: Array[Rect2] = []   # where those tags lie
var _on_sign := -1              # the one under the hand; -1 for none


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	set_process(false)
	_bury.inspectors = inspectors
	_bury.faith = faith
	_bury.dial = dial
	add_child(_bury)
	z_index = 1   # what the player opened himself lies on top


func open(building: Node3D, p_tags: Array[Dictionary]) -> void:
	_building = building
	tags = p_tags
	_on_sign = -1
	_actions = breaches.actions_at(building)
	cases.in_use = building
	_lay_out()
	highlighted = -1
	visible = true
	set_process(true)
	cases.foreseen = null


func close() -> void:
	visible = false
	set_process(false)
	highlighted = -1
	cases.in_use = null
	cases.foreseen = null
	dial.foresee(-1.0)


## The action under the hand, or null.
func picked() -> FixerAction:
	return _actions[highlighted] if highlighted >= 0 else null


## Where the card under the hand is.
func card_under_hand() -> Rect2:
	if _on_sign >= 0:
		return _signs[_on_sign]
	return _rects[highlighted] if highlighted >= 0 else Rect2()


## Is the hand on a card, or on the button under or over them.
func is_on_one() -> bool:
	return highlighted >= 0 or _on_sign >= 0 or _bury.is_hot()


## The tag under the hand, or an empty one.
func picked_tag() -> Dictionary:
	return tags[_on_sign] if _on_sign >= 0 else {}


## What the menus say of the neighbours by now.
func renew(p_tags: Array[Dictionary]) -> void:
	if p_tags == tags:
		return
	var shape := func(tag: Dictionary) -> Array: return [tag.id, tag.enabled]
	var moves := p_tags.map(shape) != tags.map(shape)
	tags = p_tags
	if moves:
		_on_sign = -1
		_lay_out()
	queue_redraw()


## Bury the file if the hand is on that button; false when it isn't.
func press_bury() -> bool:
	if not _bury.is_hot():
		return false
	_bury.press()
	return true


## Is one of them, or the pink card they go with, over `r`.
func covers(r: Rect2) -> bool:
	return _signs.any(func(one: Rect2) -> bool: return one.intersects(r)) or cases.card_of(_building).intersects(r) \
			or _rects.any(func(card: Rect2) -> bool: return card.intersects(r))


func point_at(at: Vector2) -> void:
	var pick := -1
	_bury.look(at)
	for i in _rects.size():
		if _rects[i].has_point(at):
			pick = i
	var on_sign := -1
	for i in _signs.size():
		if _signs[i].has_point(at):
			on_sign = i
	if pick != highlighted or on_sign != _on_sign:
		highlighted = pick
		_on_sign = on_sign
		_foresee()
		queue_redraw()


func _process(delta: float) -> void:
	if not breaches.has_fixer(_building):
		gone.emit()
		return
	point_at(get_local_mouse_position())
	_timer -= delta
	if _timer <= 0.0:   # prices, exposure and his way there change meanwhile
		_timer = S.refresh
		if _low != (breaches.lying_low() != "") or _warn != _warning() or _waits.has_area() == breaches.is_at(_building):
			_lay_out()
		_foresee()
		queue_redraw()


## Show what the card under the hand would change, unless it can't be had now.
func _foresee() -> void:
	if _bury.is_hot():
		cases.foreseen = null
		return
	var action := picked()
	if action and breaches.why_not_act(_building, action) != "":
		action = null
	if cases.foreseen != action:
		cases.foreseen = action
	dial.foresee(faith.exposure + breaches.settings.exposure(action) if action else -1.0)


## One column clear of the building and of the pink card: on the right if there is room, as the
## left is where the minutes and the petition are.
func _lay_out() -> void:
	var box := marks.bounds_of(_building)
	var card := cases.card_of(_building)
	var is_there := breaches.is_at(_building)
	_low = is_there and breaches.lying_low() != ""
	_warn = _warning()
	_bury.visible = _low
	var tall := S.bury_size.y if _low else -S.fixer_gap
	for tag in tags:
		tall += _sign_height(tag) + S.fixer_gap
	if not is_there:
		tall += S.fixer_waits + S.fixer_gap
	var is_heard := is_there and not _low and breaches.districts.taken_count() > 0
	if is_heard:
		tall += S.fixer_heard + S.fixer_gap
	for action in _actions if is_there else [] as Array[FixerAction]:
		tall += _height(action) + S.fixer_gap
	var left := minf(box.position.x - S.fixer_clear, card.position.x - S.fixer_gap) - S.fixer_width
	var right := maxf(box.end.x + S.fixer_clear, card.end.x + S.fixer_gap)
	var y := clampf(box.get_center().y - tall / 2.0, S.case_top, size.y - tall - S.fixer_gap)
	var furthest := forms.clear_to(y, y + tall) - S.fixer_width - S.fixer_gap
	var x := left if right > furthest and left > S.fixer_gap else right
	x = clampf(x, S.fixer_gap, furthest)
	_signs.clear()
	for tag in tags:
		_signs.append(Rect2(x, y, S.fixer_width, _sign_height(tag)))
		y += _sign_height(tag) + S.fixer_gap
	_rects.clear()
	_waits = Rect2(x, y, S.fixer_width, S.fixer_waits) if not is_there else Rect2()
	_heard = Rect2(x, y, S.fixer_width, S.fixer_heard) if is_heard else Rect2()
	if not is_there:
		return
	if is_heard:
		y += S.fixer_heard + S.fixer_gap
	for action in _actions:
		_rects.append(Rect2(x, y, S.fixer_width, _height(action)))
		y += _height(action) + S.fixer_gap
	_bury.position = Vector2(x + S.fixer_width - S.bury_size.x if x > box.get_center().x else x, y)


func _sign_height(tag: Dictionary) -> float:
	return S.fixer_sign if tag.enabled else S.fixer_low


func _height(action: FixerAction) -> float:
	if _low:
		return S.fixer_low
	return S.fixer_height + (S.fixer_loud + (S.fixer_warn if _warn != "" else 0.0) if action.loud else 0.0)


## What any of the loud ones would bring: they all add as much exposure.
func _warning() -> String:
	for action in _actions:
		if action.loud:
			return ExposureDial.warning(inspectors, breaches.settings.exposure(action))
	return ""


func _draw() -> void:
	for i in tags.size():
		_draw_tag(i)
	if _waits.has_area():
		draw_rect(_waits, S.waits_paper)
		Ink.dashed(self, _waits, S.card)
		var words := S.fixer_waits_words % S.number_word(_actions.size()).to_lower()
		_write(_waits.position + Vector2(18.0, 31.0), words, &"Label", 18, S.card)
	var f := breaches.settings
	if _heard.has_area():
		Ink.paper(self, _heard, S.card)
		var face := Rect2(_heard.position + Vector2.ONE * HEARD_INSET, Vector2.ONE * (_heard.size.y - HEARD_INSET * 2.0))
		draw_texture_rect(SAID.face(&"fixer"), face, false)
		var n := breaches.districts.taken_count()
		_write(Vector2(face.end.x + 12.0, _heard.position.y + 24.0), f.heard_words, &"Label", 18, S.ink)
		_write(Vector2(face.end.x + 12.0, _heard.position.y + 47.0), f.heard_office if n == 1 else f.heard_offices % n, &"Number", 17, S.ink)
	for i in _rects.size():
		var action := _actions[i]
		var r := _rects[i]
		var why := breaches.why_not_act(_building, action)
		var hot := i == highlighted
		var color := S.button_off if why != "" else (S.yellow if hot else S.card)
		if hot:
			draw_rect(r.grow(3.0), S.ink)
		if why == "":
			r = Ink.button(self, r, color, hot)
		else:
			Ink.paper(self, r, color, Color(S.ink, 0.6))
		var ink := S.ink if why == "" else S.muted.darkened(0.2)
		var x := r.position.x + 18.0
		var y := r.position.y + 38.0
		_write(Vector2(x, y), action.title, &"Heading", 25, ink)
		y += 28.0
		if _low:
			IconText.draw(self, Vector2(x, y), S.fixer_eyes, get_theme_font(&"font", &"Label"), 17, ink)
			continue
		var opens := roundi(breaches.progress(action) * 100.0)
		var alone := roundi(f.progress(action) * 100.0)
		if opens == alone:
			_write(Vector2(x, y), f.card_opens % opens, &"Number", 19, ink)
		else:   # good news: no red
			var end := IconText.draw(self, Vector2(x, y), f.card_opens_more % alone, get_theme_font(&"font", &"Number"), 19, ink, ink)
			_write(Vector2(end, y), f.card_opens_now % opens, &"Number", 19, S.good if why == "" else ink)
		# What costs only money says it here, where it still is on a card that can't be picked.
		var paper := f.paperwork(action)
		_right(r, y, f.card_paperwork % roundi(paper) if paper > 0.0 else f.card_money % roundi(f.money(action)), ink)
		y += 26.0
		if why != "":
			_write(Vector2(x, y), why, &"Label", 17, S.ink)
		else:
			if f.exposure(action) > 0.0:
				if action.loud:
					y += S.fixer_loud / 2.0   # his head is higher than a line
				var end := IconText.draw(self, Vector2(x, y), f.card_exposure % roundi(f.exposure(action) * 100.0),
						get_theme_font(&"font", &"Number"), 19, S.red)
				if action.loud:
					var head := Rect2(Vector2(end + 6.0, y - S.fixer_head.y * 0.72), S.fixer_head)
					draw_texture_rect(S.head_of(inspectors.next_wear()), head, false)
					_write(Vector2(head.end.x + 6.0, y), f.card_inspector, &"Label", 17, ink)
					_write(Vector2(x, y + S.fixer_warn), _warn, &"Label", 17, ink)
			else:
				IconText.draw(self, Vector2(x, y), f.card_clean, get_theme_font(&"font", &"Number"), 19, ink)
			if paper > 0.0:
				_right(r, y, f.card_money % roundi(f.money(action)), ink)


## A button of the petition's; one that can't be had says why.
func _draw_tag(i: int) -> void:
	var tag := tags[i]
	if tag.enabled:
		var is_stop: bool = tag.id == &"win"
		PayButton.draw(self, _signs[i], tag.label if is_stop else "%s %s" % [tag.label, tag.note], true, i == _on_sign,
				S.tape_color if is_stop else S.yellow)
		return
	Ink.paper(self, _signs[i], S.button_off, Color(S.ink, 0.6))
	var at := _signs[i].position + Vector2(18.0, 38.0)
	_write(at, tag.label, &"Heading", 25, S.muted.darkened(0.2))
	IconText.draw(self, at + Vector2(0.0, 28.0), tag.note, get_theme_font(&"font", &"Label"), 17, S.ink)


func _right(r: Rect2, y: float, text: String, color: Color) -> void:
	IconText.draw_back(self, Vector2(r.end.x - 18.0, y), text, get_theme_font(&"font", &"Number"), 19, color)


func _write(at: Vector2, text: String, face: StringName, px: int, color: Color) -> void:
	draw_string(get_theme_font(&"font", face), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, color)
