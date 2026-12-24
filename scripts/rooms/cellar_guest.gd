class_name CellarGuest
extends RefCounted
## The man who waits in the cellar with a favour (Favour): alone in the light from the hatch, with
## nothing on the wall yet that his words could be about. He or his tag, clicked, goes along on the hand. Once
## he has done it he writes what a room here costs and climbs the ladder. CellarPainter draws him over its chalk.

const S: FavourSettings = preload("res://data/favour.tres")
const U: UiSettings = preload("res://data/ui.tres")
const LINE := 27.0
const FONT := 20
const FOOT := 34.0   # how high the yellow foot of his tag is

var favour: Favour
var head: Font
var words: Font
var rooms: Rooms
## The hand is on him.
var is_hot := false

var _on: CanvasItem
var _place: Callable        # a place -> where its picture is
var _clock := -1.0          # seconds since he began to write; -1 before
var _shown := false         # all of the cellar is to be seen


func _init(on: CanvasItem, place: Callable) -> void:
	_on = on
	_place = place


## Does he stand in the cellar of building `index`.
func is_here(index: int) -> bool:
	return favour != null and index == favour.districts.headquarters \
			and (favour.is_waiting() or favour.state == Favour.State.LEAVING)


## He waits, and nothing else in the cellar speaks: the player's own drawings there stand rolled up.
func is_alone(index: int) -> bool:
	return is_here(index) and favour.is_waiting()


## How much is written on the wall: 0 while he waits.
func written(index: int) -> float:
	return clampf(_clock / S.writes, 0.0, 1.0) if is_here(index) else 1.0


## The cellar of building `index` can be seen now, or no more: then he does what he came back for.
func show(index: int, on: bool) -> void:
	_shown = on
	is_hot = is_hot and on
	if not on or not is_here(index) or favour.state != Favour.State.LEAVING or _clock >= 0.0:
		return
	_clock = 0.0
	var all := S.writes + S.waits + S.walks + S.climbs
	var leaving := (_on as Node).create_tween()
	leaving.tween_method(func(clock: float) -> void:
		_clock = clock
		_on.queue_redraw(), 0.0, all, all)
	leaving.tween_callback(func() -> void:
		_clock = -1.0
		favour.gone())


## The hand is at screen point `at`; true when that changes something.
func point_to(index: int, at: Vector2) -> bool:
	var hot := _shown and is_here(index) and favour.is_waiting() \
			and (_man(_stands_at(index), S.man_waves).has_point(at) or _tag(index).has_point(at))
	if hot == is_hot:
		return false
	is_hot = hot
	return true


## The `cellar` while he waits: dark but for where he stands, under the open hatch.
func draw_light(index: int, cellar: Rect2) -> void:
	var man := _man(_stands_at(index), S.man_waves).get_center().x
	var near := lerpf(cellar.position.x, man, 0.45)
	var clear := Color(S.gloom, 0.0)
	_on.draw_rect(Rect2(cellar.position, Vector2(near - cellar.position.x, cellar.size.y)), S.gloom)
	_shade(near, man, cellar, S.gloom, clear)
	var hatch: Rect2 = _place.call(Vector2i(floori(S.ladder_at), -1))
	var under := hatch.position.x + hatch.size.x * fposmod(S.ladder_at, 1.0)
	_on.draw_polygon(PackedVector2Array([Vector2(under - S.beam_wide.x * hatch.size.x, cellar.position.y),
			Vector2(under + S.beam_wide.x * hatch.size.x, cellar.position.y),
			Vector2(minf(under + S.beam_wide.y * hatch.size.x, cellar.end.x), cellar.end.y),
			Vector2(minf(man, under) - S.beam_wide.y * hatch.size.x, cellar.end.y)]),
			PackedColorArray([S.beam, S.beam, Color(S.beam, S.beam.a * 0.3), Color(S.beam, S.beam.a * 0.3)]))


func _shade(from: float, to: float, cellar: Rect2, a: Color, b: Color) -> void:
	_on.draw_polygon(PackedVector2Array([Vector2(from, cellar.position.y), Vector2(to, cellar.position.y), Vector2(to, cellar.end.y),
			Vector2(from, cellar.end.y)]), PackedColorArray([a, b, b, a]))


## He waits under the hatch, or where a room is there already, beside it.
func _stands_at(index: int) -> float:
	var is_built := rooms.layout_of(index).piece_at(Vector2i(floori(S.stands_at), -2)) != null
	return S.stands_aside if is_built else S.stands_at


func draw(index: int) -> void:
	if not is_here(index):
		return
	if favour.is_waiting():
		if rooms.layout_of(index).drawings.any(func(drawing: BuildingLayout.Piece) -> bool: return drawing.origin.y < 0):
			_draw_roll()
		_draw_man(_stands_at(index), S.man_waves)
		_draw_tag(index)
		return
	var clock := maxf(_clock, 0.0) - S.writes
	if clock < S.waits:
		_draw_man(S.chalks_at, S.man_chalks)
		return
	var walk := clampf((clock - S.waits) / S.walks, 0.0, 1.0)
	_draw_man(lerpf(S.chalks_at, S.ladder_at, walk), S.man_stands,
			maxf(clock - S.waits - S.walks, 0.0) / S.climbs, absf(sin(walk * PI * 4.0)) * 0.03)


## The player's own drawing for down here, tracing paper with a red band, leans in the corner till he is gone.
func _draw_roll() -> void:
	var place: Rect2 = _place.call(Vector2i(rooms.layout_of(favour.districts.headquarters).columns - 1, -2))
	var size := place.size.y * S.roll_size
	_on.draw_set_transform(Vector2(place.end.x - size.y * 0.35, place.end.y), -S.roll_leans)
	var roll := Rect2(Vector2(-size.x / 2.0, -size.y), size)
	_on.draw_rect(roll, S.roll_paper)
	for k: float in [0.3, 0.62]:
		_on.draw_line(roll.position + size * Vector2(k, 0.12), roll.position + size * Vector2(k, 0.9), S.roll_pencil, 1.0)
	_on.draw_rect(Rect2(roll.position + size * Vector2(0.0, 0.45), size * Vector2(1.0, 0.09)), U.red)
	_on.draw_circle(Vector2(0.0, -size.y), size.x / 2.0, S.roll_paper.darkened(0.12))
	_on.draw_set_transform(Vector2.ZERO)


## He at `along` the row, `up` the ladder (1: out of the cellar).
func _draw_man(along: float, picture: Texture2D, up := 0.0, hop := 0.0) -> void:
	var r := _man(along, picture)
	var ceiling: float = (_place.call(Vector2i(0, -1)) as Rect2).position.y
	r.position.y -= up * (r.end.y - ceiling) + hop * r.size.y
	var above := clampf((ceiling - r.position.y) / r.size.y, 0.0, 1.0)
	if above < 1.0:   # what is over the ceiling is on the street
		var whole := picture.get_size()
		_on.draw_texture_rect_region(picture, Rect2(r.position + Vector2(0.0, r.size.y * above), r.size * Vector2(1.0, 1.0 - above)),
				Rect2(Vector2(0.0, whole.y * above), whole * Vector2(1.0, 1.0 - above)))


func _man(along: float, picture: Texture2D) -> Rect2:
	var place: Rect2 = _place.call(Vector2i(floori(along), -2))
	var tall := place.size.y * S.man_high
	var size := Vector2(tall * picture.get_width() / picture.get_height(), tall)
	return Rect2(place.position + Vector2(place.size.x * fposmod(along, 1.0) - size.x / 2.0, place.size.y - tall), size)


## His tag, on his left with its point at him.
func _tag(index: int) -> Rect2:
	var man := _man(_stands_at(index), S.man_waves)
	var wide := words.get_string_size(S.cellar_foot, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.tag_text).x + S.tag_pad
	for line in S.cellar_words:
		wide = maxf(wide, head.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT).x)
	var tag := Vector2(wide + S.tag_pad * 2.0, LINE * S.cellar_words.size() + FOOT + 30.0)
	return Rect2(Vector2(man.position.x - S.tag_point - tag.x, minf(man.position.y + man.size.y * 0.42 - tag.y / 2.0, man.end.y - tag.y)), tag)


func _draw_tag(index: int) -> void:
	var r := _tag(index)
	var mid := r.get_center().y
	var shape := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, mid - S.tag_point * 0.7),
			Vector2(r.end.x + S.tag_point, mid), Vector2(r.end.x, mid + S.tag_point * 0.7), r.end, Vector2(r.position.x, r.end.y)])
	_on.draw_colored_polygon(Transform2D(0.0, Vector2(2.0, 4.0)) * shape, U.paper_shadow)
	_on.draw_colored_polygon(shape, U.help_kraft)
	shape.append(shape[0])
	_on.draw_polyline(shape, U.kraft_edge, 1.5, true)
	for k in S.cellar_words.size():
		_on.draw_string(head, r.position + Vector2(S.tag_pad, 29.0 + LINE * k), S.cellar_words[k],
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT, U.ink)
	var foot := Rect2(r.position.x + S.tag_pad, r.end.y - FOOT - 10.0, r.size.x - S.tag_pad * 2.0, FOOT)
	_on.draw_rect(foot, U.yellow)
	_on.draw_rect(foot, U.ink, false, 3.0 if is_hot else 2.0)
	_on.draw_string(words, Vector2(foot.position.x, foot.get_center().y + S.tag_text * 0.33), S.cellar_foot,
			HORIZONTAL_ALIGNMENT_CENTER, foot.size.x, S.tag_text, U.ink)
