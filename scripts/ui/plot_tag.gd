class_name PlotTag
extends Control
## The kraft tag beside a special plot (PlotPapers): what the next piece on the part under the hand would be, or what
## stands there and gives; and the photograph of a piece just taken out, with Undo. Says where its squares and its button are.

const U: UiSettings = preload("res://data/ui.tres")
const NONE := -1
const TEXT := 16
const TITLE := 22

var s: PlotSettings
var plots: Plots
var districts: Districts
var economy: Economy
var rooms: Rooms
var camera: Camera3D
var frame: DeskFrame
var early: EarlyClick
## PlotPapers.draw_picture
var draw_picture: Callable

var open: PlotLawn        # whose tag is up
var is_up := false        # not while the cards are out
var piece_on := NONE      # the piece that was clicked: the tag stays, with the button for it
var bought_on: PlotLawn   # what stands there now is seen first: no next one until the hand has left
var offered: PlotLawn     # with nothing open, the lawn whose next piece is offered,
var offered_at := NONE    # and where on it
var undone: Array[PlotLawn] = []   # where a piece was just taken out
var tag := Rect2()        # where it lies now
var photo := Rect2()

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _draw() -> void:
	photo = Rect2()
	tag = Rect2()
	for lawn in undone:
		_draw_photo(lawn)
	if open and is_up:
		_draw_tag(open)
	elif offered:
		_draw_offer(offered, offered_at)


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


## What the four pieces of a lawn cost one after another, the `paid` ones struck out.
func steps(paid: int) -> String:
	var out := PackedStringArray()
	for k in s.prices.size():
		out.append(("{~$%d}" if k < paid else "$%d") % roundi(s.prices[k]))
	return " ".join(out)


## How long until there is `price`: a piece can't wait in the line like a room (Pencil).
func wait(price: float) -> String:
	return PlotPictures.D.wait_text(rooms.wait_of(price, 0.0, economy.money_rate, 0.0).seconds)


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
	var prices := steps(plots.all[lawn.k].count())
	var pays := s.buy_now % roundi(price) if why == "" else s.short_of % [roundi(price), wait(price)] if why == s.too_dear else why
	var wide := maxf(maxf(_head.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TITLE).x,
			IconText.width(words, _number, TEXT + 1)), maxf(IconText.width(prices, _body, TEXT), maxf(IconText.width(more, _body, TEXT), IconText.width(pays, _body, PayButton.TEXT_SIZE) + 24.0)))
	var r := _kraft(_bounds(lawn.corners(place)), Vector2(wide + s.tag_inset + 20.0,
			72.0 + s.tag_line * (1.0 if more == "" else 2.0) + s.button + 6.0))
	var at := r.position + Vector2(s.tag_inset, 30.0)
	draw_string(_head, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TITLE, U.ink)
	IconText.draw(self, at + Vector2(0.0, s.tag_line + 2.0), words, _number, TEXT + 1, U.ink)
	PayButton.draw(self, Rect2(at.x + early.shift(), r.end.y - s.button - 12.0, r.end.x - at.x - 14.0, s.button), pays, why == "", why == "")
	if more != "":
		IconText.draw(self, at + Vector2(0.0, s.tag_line * 2.0 + 2.0), more, _body, TEXT, U.ink)
	IconText.draw(self, at + Vector2(0.0, s.tag_line * (2.0 if more == "" else 3.0) + 2.0), prices, _body, TEXT, U.muted)


## What a piece of `kind` would give with its `missing` visitors too; "" when it has them all.
func _more(kind: PlotKind, missing: int) -> String:
	return s.with_more % [plots.words(kind, plots.step_of(kind)), missing] if missing > 0 and plots.step_of(kind) > 0.0 else ""


## The square of piece `place` on the open tag.
func square(place: int) -> Rect2:
	return Rect2(tag.position + Vector2(s.tag_inset + place * (s.square + s.square_gap), 44.0), Vector2.ONE * s.square)


## The button on it that takes the clicked piece out.
func button_rect() -> Rect2:
	if piece_on < 0 or not plots.is_open(open.k):
		return Rect2()
	return Rect2(tag.position.x + s.tag_inset, tag.end.y - s.button - 14.0, tag.size.x - s.tag_inset - 18.0, s.button)


func _draw_tag(lawn: PlotLawn) -> void:
	var plot := plots.all[lawn.k]
	if lawn == bought_on and piece_on < 0:   # what stands there now, and nothing to do about it
		var gives := plots.words(plot.kind, plots.gain_of(lawn.k))
		var wide := maxf(_head.get_string_size(plot.kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TITLE).x + 34.0,
				IconText.width(gives, _number, TEXT + 2))
		tag = _kraft(_bounds(lawn.corners()), Vector2(s.tag_inset + wide + 20.0, 74.0))
		var from := tag.position + Vector2(s.tag_inset, 30.0)
		IconText.draw(self, from, plot.kind.title + " {tick}", _head, TITLE, U.ink)
		IconText.draw(self, from + Vector2(0.0, 28.0), gives, _number, TEXT + 2, U.ink)
		return
	var lines := _lines_of(lawn.k)
	var row := Plots.PLACES * (s.square + s.square_gap) - s.square_gap
	for line in lines:
		row = maxf(row, IconText.width(line, _body, TEXT))
	var sheet := Vector2(s.tag_inset + row + 20.0, 44.0 + s.square + 30.0 + lines.size() * 21.0 + 8.0)
	if piece_on >= 0 and plots.is_open(lawn.k):
		sheet.y += s.button + 10.0
	tag = _kraft(_bounds(lawn.corners()), sheet)
	var at := tag.position + Vector2(s.tag_inset, 30.0)
	draw_string(_head, at, plot.kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TITLE, U.ink)
	IconText.draw_back(self, Vector2(tag.end.x - 20.0, at.y), plots.words(plot.kind, plots.gain_of(lawn.k)),
			_number, TEXT + 2, U.ink)
	for place in Plots.PLACES:
		_draw_square(lawn.k, place)
	for n in lines.size():
		IconText.draw(self, Vector2(at.x, square(0).end.y + 42.0 + n * 21.0), lines[n], _body, TEXT, U.ink)
	var button := button_rect()
	if button.has_area():
		PayButton.draw(self, button, s.take_out % roundi(plots.refund_of(lawn.k, piece_on)), true,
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
	var r := square(place)
	var piece := plots.all[k].pieces[place]
	var under := ""
	if piece:
		var share := float(piece.visitors) / s.visitors
		draw_rect(r, s.empty_color)
		draw_rect(Rect2(r.position.x, r.end.y - r.size.y * share, r.size.x, r.size.y * share), s.full_color)
		UiIcon.draw_on(self, UiIcon.Kind.PERSON, r.grow(-10.0))
		draw_rect(r, U.ink, false, 3.5 if place == piece_on else 1.5)
		under = plots.words(plots.all[k].kind, plots.gain_at(k, place)).get_slice("}", 1)
	else:
		var hot := piece_on >= 0 and r.has_point(get_local_mouse_position())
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
	if not about.has_area() or not get_rect().intersects(about) or open == lawn:
		return
	var place := _bounds(lawn.corners(plots.undo_place())).get_center()
	photo = frame.inside(Rect2(place - Vector2(s.photo.x / 2.0, s.photo.y), s.photo), -Vector2.ONE * 1000.0)
	Ink.paper(self, photo, s.card_paper, U.ink)
	var inner := Rect2(photo.position + Vector2.ONE * 8.0, Vector2(s.photo.x - 16.0, s.photo.y - 78.0))
	draw_picture.call(self, inner, plots.undo_kind(), plots.undo_place())
	var words := s.paid_back % roundi(plots.price_of(lawn.k, plots.undo_place(), plots.undo_kind()))
	var wide := _number.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT).x
	draw_string(_number, Vector2(photo.get_center().x - wide / 2.0, inner.end.y + 20.0), words,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, U.ink)
	PayButton.draw(self, Rect2(inner.position.x, photo.end.y - s.button - 6.0, inner.size.x, s.button),
			s.undo % ceili(plots.undo_left(lawn.k)), true, photo.has_point(get_local_mouse_position()))
