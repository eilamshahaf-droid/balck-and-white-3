class_name PlotPapers
extends Control
## The papers about the special plots (Plots). On an empty lawn that is yours a handwritten sign
## asks what goes there; a click on it, or anywhere on the lawn, brings the camera near and lays
## down four cards, and the kind under the hand stands on the lawn to look at. After that a click
## on a free part puts up the next piece, with a small tag that says what it would really give.
## The tag of the plot shows who comes: a square for each piece, filled by its visitors. A click
## on a piece keeps that tag open, with a button to take the piece out; its photograph then lies
## in its place, with Undo, for as long as everything comes back. A lawn of a block that isn't won only says so.

signal opened

const Sfx := preload("res://scripts/sfx.gd")
const U: UiSettings = preload("res://data/ui.tres")
const NONE := -1
const TEXT := 16
const TITLE := 22

@export var plots: Plots
@export var lawns: PlotLawns
@export var wishes: Wishes
@export var districts: Districts
@export var economy: Economy
@export var rooms: Rooms
@export var camera: Camera3D
@export var hand: GodHand
@export var frame: DeskFrame
@export var petition: Petition
@export var party: BlockParty
@export var held: HeldCards
@export var help: CanvasItem   # makes room for the cards

var pictures: PlotPictures

var _choosing := NONE     # the plot the four cards are for
var _hides_help := false
var _bought_on: PlotLawn   # what stands there now is seen first: no next one until the hand has left
var _over: PlotLawn       # the lawn under the hand
var _place := NONE        # and the place on it
var _open: PlotLawn       # whose tag is up
var _piece := NONE        # the piece that was clicked: the tag stays, with the button for it
var _stays := 0.0
var _refused: PlotLawn   # a click on it is answered: not yet
var _refuses := 0.0
var _hot_card := NONE
var _meant: PlotKind      # whose picture on a lawn's sign the hand is on,
var _front := NONE        # and so whose card lies in front until the hand is on another
var _signs: Dictionary[PlotLawn, Rect2] = {}   # where they hang on the screen
var _tag := Rect2()
var _photo := Rect2()
var _early := EarlyClick.new()
var _back := Button.new()
var _from := Vector3.INF    # how the city was seen before the lawn: turned, from above, how far away
var _from_at := Vector3.ZERO
var _seen_at := Vector3.INF   # where the camera stands before the lawn, once it is there

@onready var s: PlotSettings = plots.settings
@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP   # only over its papers (_has_point)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pictures = PlotPictures.new(s)
	add_child(pictures)
	add_child(_early)
	_back.theme_type_variation = &"TapeButton"
	_back.text = "Back"
	_back.focus_mode = Control.FOCUS_NONE
	_back.visible = false
	_back.pressed.connect(_go_back)
	add_child(_back)
	_back.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_back.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, s.back_margin)
	hand.papers.append(_lawn_at)
	plots.changed.connect(func(k: int) -> void:
		if k == _choosing and not plots.asks(k):
			_choose_for(NONE)
		if _open and _open.k == k and (_piece < 0 or plots.all[k].pieces[_piece] == null):
			_close_tag())


## Are the four cards out, or the tag of a piece that was clicked.
func is_open() -> bool:
	return _choosing >= 0 or _piece >= 0


func put_away() -> void:
	_choose_for(NONE)
	_close_tag()


# --- What the hand is on ---

func _has_point(at: Vector2) -> bool:
	return _card_at(at) >= 0 or _photo.has_point(at) or _piece >= 0 and _tag.has_point(at)


## The lawn at `at` on the screen, by its sign or itself: the hand can do something there.
func _lawn_at(at: Vector2) -> PlotLawn:
	for lawn: PlotLawn in _signs:
		if _signs[lawn].has_point(at):
			return lawn
	return lawns.lawn_at(at)


## Where the signs hang now.
func sign_rects() -> Array[Rect2]:
	return _signs.values()


## Does a sign lie over label `r`: what an office holds waits for it (HeldCards).
func covers(r: Rect2) -> bool:
	return _signs.values().any(func(card: Rect2) -> bool: return card.intersects(r))


## Does one of the four cards lie over `r`.
func covers_with_cards(r: Rect2) -> bool:
	return _choosing >= 0 and _card_rect(0).merge(_card_rect(s.kinds.size() - 1)).intersects(r)


## A click on `lawn` (HandTools).
func press(lawn: PlotLawn) -> void:
	var k := lawn.k
	if not plots.is_open(k) and plots.all[k].kind == null:
		_refused = lawn
		_refuses = s.not_yet_seconds
		Sfx.ui(get_tree(), &"error")
		return
	if plots.asks(k):
		var meant := s.kinds.find(_meant)
		_choose_for(NONE if _choosing == k else k)
		_front = meant
		Sfx.ui(get_tree(), &"open")
		return
	if _signs.has(lawn) and _signs[lawn].has_point(get_viewport().get_mouse_position()):
		hand.rig.show_place(lawn.global_position)
		return
	var place := lawn.place_at(lawns.ground_at(get_viewport().get_mouse_position()))
	if plots.all[k].pieces[place]:
		_open = lawn
		_piece = place
		opened.emit()
		Sfx.ui(get_tree(), &"click")
	else:
		_buy(k, place, plots.all[k].kind)


## Put a piece of `kind` up; short of money by a moment the click waits for it.
func _buy(k: int, place: int, kind: PlotKind) -> void:
	if plots.build(k, place, kind):
		_bought_on = lawns.lawns[k]
		return
	Sfx.ui(get_tree(), &"error")
	if plots.is_open(k):
		_early.press(func() -> bool: return plots.why_not(k, place, kind) == "",
				func() -> void: plots.build(k, place, kind))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and (is_open() or _back.visible):
		_go_back()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT or _has_point(click.position):
		return
	_close_tag()
	if _choosing >= 0 and _lawn_at(click.position) == null:
		_choose_for(NONE)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	var card := _card_at(click.position)
	if card >= 0:
		_take_card(s.kinds[card])
	elif _photo.has_point(click.position):
		Sfx.ui(get_tree(), &"choose" if plots.undo() else &"error")
	elif _button().has_point(click.position):
		plots.take_out(_open.k, _piece)
	else:
		for place in Plots.PLACES:
			if _square(place).has_point(click.position) and plots.all[_open.k].pieces[place] == null:
				_buy(_open.k, place, plots.all[_open.k].kind)


func _take_card(kind: PlotKind) -> void:
	var elsewhere := plots.where_is(kind)
	if elsewhere >= 0:
		_choose_for(NONE)
		_look_at(lawns.lawns[elsewhere])
		return
	_buy(_choosing, 0, kind)


## Lay the cards down for plot `k`, or put them away.
func _choose_for(k: int) -> void:
	if k == _choosing:
		return
	if _choosing >= 0:
		lawns.lawns[_choosing].try_on(null)
	_choosing = k
	_hot_card = NONE
	_meant = null
	if k >= 0:
		_look_at(lawns.lawns[k])
		opened.emit()


## The papers go, and the city is seen as before.
func _go_back() -> void:
	put_away()
	if _from.is_finite():
		hand.rig.turn_to(Vector2(_from.x, _from.y))
		hand.rig.fly_to(_from_at, false, _from.z)
		_from = Vector3.INF


## "Back" is there until the player leaves the lawn by themselves.
func _look_after_back() -> void:
	if not _from.is_finite() or hand.rig.is_flying():
		_seen_at = Vector3.INF
	elif not _seen_at.is_finite():
		_seen_at = hand.rig.target_pivot
	elif _seen_at.distance_to(hand.rig.target_pivot) > s.back_until:
		_from = Vector3.INF
	_back.visible = _from.is_finite()
	var hides := _back.visible or _choosing >= 0   # they lie in the same corner
	if hides != _hides_help:
		_hides_help = hides
		help.modulate.a = 0.0 if hides else 1.0


## The camera comes near and round to where nothing hides `lawn`, which comes to lie over the cards.
func _look_at(lawn: PlotLawn) -> void:
	if not _from.is_finite():
		_from = Vector3(hand.rig.target_yaw, hand.rig.target_pitch, hand.rig.target_distance)
		_from_at = hand.rig.target_pivot
	var spots: Array[Vector3] = [lawn.global_position + Vector3.UP * 0.5]
	for corner in lawn.corners():   # and what is round it, so the camera stands in the open
		spots.append(corner + Vector3.UP * 0.5)
		spots.append(lawn.global_position.lerp(corner, s.look_round) + Vector3.UP * 0.5)
	var yaws: Array[float] = []
	for turn in s.look_turns:
		yaws.append(hand.rig.target_yaw + deg_to_rad(turn))
	var pitches: Array[float] = []
	for pitch in s.look_pitches:
		pitches.append(deg_to_rad(pitch))
	var view: Vector2 = hand.rig.best_view(spots, lawn.global_position, s.look_from, yaws, pitches, s.look_room)
	hand.rig.turn_to(view)
	hand.rig.fly_to(lawn.global_position + Vector3(sin(view.x), 0.0, cos(view.x)) * s.look_from * s.look_down,
			false, s.look_from)


func _close_tag() -> void:
	_piece = NONE
	_open = null


# --- Every frame ---

func _process(delta: float) -> void:
	var mouse := get_viewport().get_mouse_position()
	var on_paper := _has_point(mouse)
	_refuses -= delta
	_look_after_back()
	Pointer.ask(self, (on_paper or _back.visible and _back.is_hovered()) and economy.in_city)
	var before := _over
	var place_before := _place
	_over = null
	_place = NONE
	if economy.in_city and not on_paper and hand.held == null and not hand.is_pointing() \
			and get_viewport().gui_get_hovered_control() == null and hand.paper_at(mouse) is PlotLawn:
		_over = _lawn_at(mouse)
		if not plots.asks(_over.k) and _signs.has(_over) and _signs[_over].has_point(mouse):
			_over = null   # the sign only shows where it is
	if _over:
		_place = _over.place_at(lawns.ground_at(mouse))
	if before and before != _over and _choosing != before.k:
		before.try_on(null)
	if _over == null or _over != _bought_on:
		_bought_on = null
	if _choosing >= 0:
		_hot_card = _card_at(mouse)
		if _hot_card >= 0:
			_front = NONE
		_hot_card = maxi(_hot_card, _front)
		var free := _hot_card >= 0 and plots.where_is(s.kinds[_hot_card]) < 0
		lawns.lawns[_choosing].try_on(s.kinds[_hot_card] if free else null)
	elif _over:
		var free := plots.is_open(_over.k) and plots.all[_over.k].pieces[_place] == null
		_over.try_on(plots.all[_over.k].kind if free and _bought_on == null else null, _place)
	if _piece < 0:
		if _over and _choosing < 0 and plots.all[_over.k].pieces[_place]:
			_open = _over
			_stays = s.tag_stays
		else:
			_stays -= delta
			if _stays <= 0.0 or _over and _place != place_before:
				_open = null
	queue_redraw()


# --- Where they lie ---

func _card_rect(n: int) -> Rect2:
	var count := s.kinds.size()
	var wide := count * s.card.x + (count - 1) * s.card_gap
	return Rect2(Vector2((size.x - wide) / 2.0 + n * (s.card.x + s.card_gap), size.y - s.cards_up - s.card.y), s.card)


func _card_at(at: Vector2) -> int:
	if _choosing >= 0:
		for n in s.kinds.size():
			if _card_rect(n).has_point(at):
				return n
	return NONE


## What `corners` (in the world) take up on the screen; an empty one behind the camera.
func _bounds(corners: Array[Vector3]) -> Rect2:
	var out := Rect2()
	for n in corners.size():
		if camera.is_position_behind(corners[n]):
			return Rect2()
		var p := camera.unproject_position(corners[n])
		out = Rect2(p, Vector2.ZERO) if n == 0 else out.expand(p)
	return out


## A paper of `sheet` pixels beside `about`: on the right, or on the left where there is no room.
func _beside(about: Rect2, sheet: Vector2) -> Rect2:
	var x := about.end.x + s.tag_beside
	if x + sheet.x > size.x - U.frame_edge:
		x = about.position.x - s.tag_beside - sheet.x
	return frame.inside(Rect2(Vector2(x, about.get_center().y - sheet.y / 2.0), sheet), -Vector2.ONE * 1000.0)


# --- Drawing ---

func _draw() -> void:
	_signs.clear()
	_photo = Rect2()
	_tag = Rect2()
	if not economy.in_city or not visible:
		return
	for lawn in lawns.lawns:
		if plots.undo_left(lawn.k) > 0.0 and lawn.k != _choosing:
			_draw_photo(lawn)
		elif plots.asks(lawn.k) and lawn.k != _choosing:
			_draw_sign(lawn, s.asks_wanted if wishes.wants_lawn() else s.asks, true)
			for kind in s.kinds:   # taken now, so that no card comes without its picture
				pictures.picture(kind)
		elif districts.is_won() and lawn.k != _choosing and plots.is_open(lawn.k) and lawn != _over and plots.all[lawn.k].pieces.has(null):   # what is left to do
			_draw_sign(lawn, plots.all[lawn.k].kind.title)
	if _refuses > 0.0 and not plots.is_open(_refused.k):
		_draw_refusal(camera.unproject_position(_refused.global_position), s.theirs if districts.state_of(
				plots.all[_refused.k].block) == Districts.State.LEFT else s.not_yet)
	if _choosing >= 0:
		for n in s.kinds.size():
			if n != _hot_card:
				_draw_card(n)
		if _hot_card >= 0:
			_draw_card(_hot_card)
			_draw_note(_card_rect(_hot_card), s.kinds[_hot_card].note)
	elif _open:
		_draw_tag(_open)
	elif _over and plots.is_open(_over.k) and plots.all[_over.k].kind and plots.all[_over.k].pieces[_place] == null:
		_draw_offer(_over, _place)


## `words` over the lawn at `at` that belongs to somebody else.
func _draw_refusal(at: Vector2, words: String) -> void:
	var line := _number.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TITLE - 4)
	var r := Rect2(at - Vector2(line.x / 2.0 + 16.0, 60.0), Vector2(line.x + 32.0, 36.0))
	Ink.torn(self, r, U.tape_color)
	draw_string(_number, r.position + Vector2(16.0, 24.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TITLE - 4, U.ink)


## `words` on a post in the middle of the lawn. One that `asks` shows a picture of all that could stand there, from far
## away or where it would lie on another sign nothing else.
func _draw_sign(lawn: PlotLawn, words: String, asks := false) -> void:
	var top := lawn.global_position + Vector3.UP * s.asks_high
	if camera.is_position_behind(top) or party.is_on() or held.is_falling() or frame.is_open() \
			or frame.is_quiet(districts.buildings[districts.office_of(plots.all[lawn.k].block)]):
		return
	var foot := camera.unproject_position(lawn.global_position)
	var line := _asking_size(words, false) if asks else HandSign.line_size(self, words)
	var is_small := lawn != _over and (camera.global_position.distance_to(lawn.global_position) > U.ask_words_until \
			or _touches(Rect2(camera.unproject_position(top) - line * Vector2(0.5, 1.0), line)))
	var room := line if not is_small else _asking_size(words, true) if asks else U.ask_small
	var card := Rect2(camera.unproject_position(top) - Vector2(room.x / 2.0, room.y), room)
	card.position.y = minf(card.position.y, foot.y - room.y - 24.0)   # from far away the post still shows
	card = frame.posts.clear(card)
	if not get_rect().intersects(card) or frame.is_covered(card, null) \
			or petition.visible and petition.get_rect().intersects(card):
		return
	_signs[lawn] = card
	if lawn == _over:
		_draw_rim(lawn)
	var post := Vector2(card.get_center().x, card.end.y - 4.0)
	draw_line(foot, post, U.kraft_edge, 9.0, true)
	draw_line(foot, post, U.picket_wood, 7.0, true)
	if is_small and not asks:
		HandSign.draw(self, card, U.note_paper.lightened(0.6), U.ask_mark, roundi(card.size.y * 0.8), lawn.k * 2)
		return
	if not asks:
		HandSign.draw_line_on(self, card, words, false)
		return
	Ink.button(self, card, U.yellow if lawn == _over else U.note_paper.lightened(0.6), lawn == _over)
	if not is_small:
		draw_string(_head, Vector2(card.position.x, card.position.y + s.asks_room.y + s.asks_font * 0.8), words, HORIZONTAL_ALIGNMENT_CENTER,
				card.size.x, s.asks_font, U.ink)
	var free := _free_kinds()
	var mouse := get_local_mouse_position()
	if lawn == _over:
		_meant = null
	for n in free.size():
		var r := _asking_picture(card, n, is_small)
		var hot := lawn == _over and r.has_point(mouse)
		draw_picture(self, r, free[n], free[n].sign_piece)
		draw_rect(r, U.ink, false, 4.0 if hot else 1.5)
		if hot:
			_meant = free[n]
			var wide := _body.get_string_size(free[n].title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x + 18.0
			var tab := Rect2(r.get_center().x - wide / 2.0, r.end.y - 2.0, wide, 24.0)
			draw_rect(tab, U.ink)
			draw_string(_body, tab.position + Vector2(9.0, 17.0), free[n].title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, U.note_paper)


## What can still go on a lawn.
func _free_kinds() -> Array[PlotKind]:
	return s.kinds.filter(func(kind: PlotKind) -> bool: return plots.where_is(kind) < 0)


## Picture `n` on the sign `card`: in a row under the words, or two and two where the sign is far away.
func _asking_picture(card: Rect2, n: int, is_small: bool) -> Rect2:
	var step := s.asks_picture + Vector2.ONE * s.asks_picture_gap
	@warning_ignore("integer_division")
	var at := Vector2(n % 2, n / 2) if is_small else Vector2(n, 0.0)
	var wide := (_columns(is_small) * step.x - s.asks_picture_gap)
	return Rect2(Vector2(card.get_center().x - wide / 2.0, card.position.y + s.asks_room.y + (0.0 if is_small else s.asks_font * 1.25))
			+ at * step, s.asks_picture)


func _columns(is_small: bool) -> int:
	return mini(_free_kinds().size(), 2) if is_small else _free_kinds().size()


func _asking_size(words: String, is_small: bool) -> Vector2:
	var step := s.asks_picture + Vector2.ONE * s.asks_picture_gap
	var wide := _columns(is_small) * step.x - s.asks_picture_gap
	if is_small:
		return Vector2(wide, ceili(_free_kinds().size() / 2.0) * step.y - s.asks_picture_gap) + s.asks_room * 2.0
	wide = maxf(wide, _head.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, s.asks_font).x)
	return Vector2(wide, s.asks_font * 1.25 + s.asks_picture.y) + s.asks_room * 2.0


## Would a sign at `r` lie on one that hangs already.
func _touches(r: Rect2) -> bool:
	return frame.posts.is_on_one(r) or covers(r)


## Round the grass under the hand: a click anywhere on it is one on the sign.
func _draw_rim(lawn: PlotLawn) -> void:
	var rim := PackedVector2Array()
	for corner in lawn.corners():
		if camera.is_position_behind(corner):
			return
		rim.append(camera.unproject_position(corner))
	rim.append(rim[0])
	draw_polyline(rim, U.ink, U.join_line, true)
	draw_polyline(rim, U.yellow, U.join_line * 0.6, true)


func _draw_card(n: int) -> void:
	var kind := s.kinds[n]
	var r := _card_rect(n)
	var elsewhere := plots.where_is(kind) >= 0
	var hot := n == _hot_card
	if elsewhere:
		Ink.paper(self, r, U.yellow if hot else U.note_paper, U.ink)
	else:
		r = Ink.button(self, r, U.yellow if hot else s.card_paper, hot)
	if hot:
		draw_rect(r, U.ink, false, 3.0)
	var inner := Rect2(r.position + Vector2.ONE * 9.0, Vector2(r.size.x - 18.0, s.card_picture))
	draw_picture(self, inner, kind, PlotPictures.ALL, Color(1.0, 1.0, 1.0, 0.45 if elsewhere else 1.0))
	var at := Vector2(inner.position.x + 3.0, inner.end.y + 26.0)
	draw_string(_head, at, kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TITLE, U.muted if elsewhere else U.ink)
	var ink := U.muted if elsewhere else U.ink
	var by_shops := kind.gives == PlotKind.Gives.SHOP_PULL
	var shops := economy.open_shops() if by_shops else 0
	var gives := kind.step if by_shops and shops == 0 else plots.step_of(kind)   # what the first shop brings
	_write(at + Vector2(0.0, s.tag_line), plots.words(kind, gives) if kind.is_pull() else kind.gain,
			inner.size.x - 3.0, ink)
	if by_shops:
		draw_string(_body, at + Vector2(0.0, s.tag_line * 2.0 - 3.0),
				s.no_shop if shops == 0 else kind.gain % [roundi(kind.step), shops, "" if shops == 1 else "s"],
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, ink)
	var price := plots.price_of(_choosing, 0, kind)
	var last := _steps(0)
	var why := plots.why_not(_choosing, 0, kind)
	if why == s.too_dear:
		last = "$%d   %s" % [roundi(price), _wait(price)]
	elif why != "":
		last = why
	IconText.draw(self, at + Vector2(_early.shift() if hot else 0.0, s.tag_line * 3.0 - 3.0), last, _body, TEXT,
			U.ink if elsewhere or why == "" else U.muted)


## What the four pieces of a lawn cost one after another, the `paid` ones struck out.
func _steps(paid: int) -> String:
	var out := PackedStringArray()
	for k in s.prices.size():
		out.append(("{~$%d}" if k < paid else "$%d") % roundi(s.prices[k]))
	return " ".join(out)


## How long until there is `price`: a piece can't wait in the line like a room (Pencil).
func _wait(price: float) -> String:
	return PlotPictures.D.wait_text(rooms.wait_of(price, 0.0, economy.money_rate, 0.0).seconds)


## The longer sentence, on a yellow note under the card.
func _draw_note(card: Rect2, words: String) -> void:
	var wide := _body.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT).x + 24.0
	var r := Rect2(Vector2(clampf(card.get_center().x - wide / 2.0, U.frame_edge, size.x - U.frame_edge - wide),
			card.end.y + 10.0), Vector2(wide, 32.0))
	Ink.paper(self, r, U.yellow)
	draw_string(_body, r.position + Vector2(12.0, 22.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, U.ink)


## Photograph `place` of `kind` (PlotPictures) over `r`, on any paper `on`; cut to its shape.
func draw_picture(on: CanvasItem, r: Rect2, kind: PlotKind, place: int, tint := Color.WHITE) -> void:
	var picture := pictures.picture(kind, place)
	if picture == null:
		on.draw_rect(r, U.house_empty * tint)
		return
	var shape := picture.get_size()
	var cut := r.size * minf(shape.x / r.size.x, shape.y / r.size.y)
	on.draw_texture_rect_region(picture, r, Rect2((shape - cut) / 2.0, cut), tint)


## IconText in the number font, as small as it must be to fit into `room`.
func _write(at: Vector2, words: String, room: float, ink: Color) -> void:
	var px := TEXT + 1
	while px > 15 and IconText.width(words, _number, px) > room:
		px -= 1
	IconText.draw(self, at, words, _number, px, ink)


## A kraft tag of `sheet` pixels beside `about`, with its hole.
func _kraft(about: Rect2, sheet: Vector2) -> Rect2:
	var r := _beside(about, sheet)
	draw_style_box(get_theme_stylebox(&"normal", &"TagLabel"), r)
	var hole := Vector2(r.position.x + s.tag_inset / 2.0, r.get_center().y)
	draw_circle(hole, U.cuff_eyelet, U.kraft_edge.lightened(0.35), true, -1.0, true)
	draw_circle(hole, U.cuff_eyelet * 0.45, U.ink, true, -1.0, true)
	return r


## What the next piece on the free part under the hand is, costs and would give.
func _draw_offer(lawn: PlotLawn, place: int) -> void:
	var kind := plots.all[lawn.k].kind
	var title := kind.piece(place)
	var why := plots.why_not(lawn.k, place, kind)
	var price := plots.price_of(lawn.k, place, kind)
	var more := _more(kind, s.visitors - plots.left_for(lawn.k))
	var gain := plots.words(kind, plots.gain_to_be(lawn.k, kind))
	var words := s.brings_now % gain
	var steps := _steps(plots.all[lawn.k].count())
	var pays := s.buy_now % roundi(price) if why == "" else s.short_of % [roundi(price), _wait(price)] if why == s.too_dear else why
	var wide := maxf(maxf(_head.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TITLE).x,
			IconText.width(words, _number, TEXT + 1)), maxf(IconText.width(steps, _body, TEXT), maxf(IconText.width(more, _body, TEXT), IconText.width(pays, _body, PayButton.TEXT_SIZE) + 24.0)))
	var r := _kraft(_bounds(lawn.corners(place)), Vector2(wide + s.tag_inset + 20.0,
			72.0 + s.tag_line * (1.0 if more == "" else 2.0) + s.button + 6.0))
	var at := r.position + Vector2(s.tag_inset, 30.0)
	draw_string(_head, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TITLE, U.ink)
	IconText.draw(self, at + Vector2(0.0, s.tag_line + 2.0), words, _number, TEXT + 1, U.ink)
	PayButton.draw(self, Rect2(at.x + _early.shift(), r.end.y - s.button - 12.0, r.end.x - at.x - 14.0, s.button), pays, why == "", why == "")
	if more != "":
		IconText.draw(self, at + Vector2(0.0, s.tag_line * 2.0 + 2.0), more, _body, TEXT, U.ink)
	IconText.draw(self, at + Vector2(0.0, s.tag_line * (2.0 if more == "" else 3.0) + 2.0), steps, _body, TEXT, U.muted)


## What a piece of `kind` would give with its `missing` visitors too; "" when it has them all.
func _more(kind: PlotKind, missing: int) -> String:
	return s.with_more % [plots.words(kind, plots.step_of(kind)), missing] if missing > 0 and plots.step_of(kind) > 0.0 else ""


## The square of piece `place` on the open tag.
func _square(place: int) -> Rect2:
	return Rect2(_tag.position + Vector2(s.tag_inset + place * (s.square + s.square_gap), 44.0), Vector2.ONE * s.square)


## The button on it that takes the clicked piece out.
func _button() -> Rect2:
	if _piece < 0 or not plots.is_open(_open.k):
		return Rect2()
	return Rect2(_tag.position.x + s.tag_inset, _tag.end.y - s.button - 14.0, _tag.size.x - s.tag_inset - 18.0, s.button)


func _draw_tag(lawn: PlotLawn) -> void:
	var plot := plots.all[lawn.k]
	if lawn == _bought_on and _piece < 0:   # what stands there now, and nothing to do about it
		var gives := plots.words(plot.kind, plots.gain_of(lawn.k))
		var wide := maxf(_head.get_string_size(plot.kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TITLE).x + 34.0,
				IconText.width(gives, _number, TEXT + 2))
		_tag = _kraft(_bounds(lawn.corners()), Vector2(s.tag_inset + wide + 20.0, 74.0))
		var from := _tag.position + Vector2(s.tag_inset, 30.0)
		IconText.draw(self, from, plot.kind.title + " {tick}", _head, TITLE, U.ink)
		IconText.draw(self, from + Vector2(0.0, 28.0), gives, _number, TEXT + 2, U.ink)
		return
	var lines := _lines_of(lawn.k)
	var row := Plots.PLACES * (s.square + s.square_gap) - s.square_gap
	for line in lines:
		row = maxf(row, IconText.width(line, _body, TEXT))
	var sheet := Vector2(s.tag_inset + row + 20.0, 44.0 + s.square + 30.0 + lines.size() * 21.0 + 8.0)
	if _piece >= 0 and plots.is_open(lawn.k):
		sheet.y += s.button + 10.0
	_tag = _kraft(_bounds(lawn.corners()), sheet)
	var at := _tag.position + Vector2(s.tag_inset, 30.0)
	draw_string(_head, at, plot.kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TITLE, U.ink)
	IconText.draw_back(self, Vector2(_tag.end.x - 20.0, at.y), plots.words(plot.kind, plots.gain_of(lawn.k)),
			_number, TEXT + 2, U.ink)
	for place in Plots.PLACES:
		_draw_square(lawn.k, place)
	for n in lines.size():
		IconText.draw(self, Vector2(at.x, _square(0).end.y + 42.0 + n * 21.0), lines[n], _body, TEXT, U.ink)
	var button := _button()
	if button.has_area():
		PayButton.draw(self, button, s.take_out % roundi(plots.refund_of(lawn.k, _piece)), true,
				button.has_point(get_local_mouse_position()))


## Who comes to plot `k`, and from where.
func _lines_of(k: int) -> PackedStringArray:
	var plot := plots.all[k]
	if not plots.is_open(k):
		return PackedStringArray([s.stands_still])
	var lines := PackedStringArray()
	if plot.kind.what != "":
		lines.append(plot.kind.what)
	var filling: Plots.Piece = null   # the oldest that isn't full: the next to come go there
	for piece in plot.pieces:
		if piece and piece.visitors < s.visitors and (filling == null or piece.order < filling.order):
			filling = piece
	if filling:
		lines.append(s.people_line % [filling.visitors, s.visitors])
		var more := _more(plot.kind, s.visitors - filling.visitors)
		if more != "":
			lines.append(more)
	var free := districts.freed_count()
	lines.append(s.from_free % [free, "" if free == 1 else "s"] if districts.state_of(plot.block) == Districts.State.FREE
			else s.from_taken)
	return lines


func _draw_square(k: int, place: int) -> void:
	var r := _square(place)
	var piece := plots.all[k].pieces[place]
	var under := ""
	if piece:
		var share := float(piece.visitors) / s.visitors
		draw_rect(r, s.empty_color)
		draw_rect(Rect2(r.position.x, r.end.y - r.size.y * share, r.size.x, r.size.y * share), s.full_color)
		UiIcon.draw_on(self, UiIcon.Kind.PERSON, r.grow(-10.0))
		draw_rect(r, U.ink, false, 3.5 if place == _piece else 1.5)
		under = plots.words(plots.all[k].kind, plots.gain_at(k, place)).get_slice("}", 1)
	else:
		var hot := _piece >= 0 and r.has_point(get_local_mouse_position())
		if hot:
			draw_rect(r, U.yellow)
		var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for n in 4:
			draw_dashed_line(corners[n], corners[(n + 1) % 4], U.ink, 1.5, 5.0)
		for arm: Vector2 in [Vector2(8.0, 0.0), Vector2(0.0, 8.0)]:
			draw_line(r.get_center() - arm, r.get_center() + arm, U.ink, 2.5, true)
		under = "$%d" % roundi(plots.price_of(k, place, plots.all[k].kind))
	var wide := _number.get_string_size(under, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT).x
	draw_string(_number, Vector2(r.get_center().x - wide / 2.0, r.end.y + 18.0), under, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			TEXT, U.ink)


## The piece just taken out, as a photograph over the place it stood on, and Undo.
func _draw_photo(lawn: PlotLawn) -> void:
	var about := _bounds(lawn.corners())
	if not about.has_area() or not get_rect().intersects(about) or _open == lawn:
		return
	var place := _bounds(lawn.corners(plots.undo_place())).get_center()
	_photo = frame.inside(Rect2(place - Vector2(s.photo.x / 2.0, s.photo.y), s.photo), -Vector2.ONE * 1000.0)
	Ink.paper(self, _photo, s.card_paper, U.ink)
	var inner := Rect2(_photo.position + Vector2.ONE * 8.0, Vector2(s.photo.x - 16.0, s.photo.y - 78.0))
	draw_picture(self, inner, plots.undo_kind(), plots.undo_place())
	var words := s.paid_back % roundi(plots.price_of(lawn.k, plots.undo_place(), plots.undo_kind()))
	var wide := _number.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT).x
	draw_string(_number, Vector2(_photo.get_center().x - wide / 2.0, inner.end.y + 20.0), words,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, U.ink)
	PayButton.draw(self, Rect2(inner.position.x, _photo.end.y - s.button - 6.0, inner.size.x, s.button),
			s.undo % ceili(plots.undo_left(lawn.k)), true, _photo.has_point(get_local_mouse_position()))
