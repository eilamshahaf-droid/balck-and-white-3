class_name CellarGuest
extends RefCounted
## The man who waits at the cellar's wall with a favour (Favour): he has rubbed out the price beside
## him, and his yellow tag or he himself, clicked, goes along on the hand. Once he has done it he
## writes the price again and climbs the ladder. CellarPainter draws him over its chalk.

const S: FavourSettings = preload("res://data/favour.tres")
const U: UiSettings = preload("res://data/ui.tres")
const LINE := 27.0
const FONT := 20
const RUBS := 7   # layers of the smear

var favour: Favour
var head: Font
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


## How much of the price is written: 0 while it is rubbed out.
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
			and (_man(S.stands_at, S.man_waves).has_point(at) or _tag().has_point(at))
	if hot == is_hot:
		return false
	is_hot = hot
	return true


## Where the price was, with its middle at `at`.
func draw_smear(at: Vector2, wide: float) -> void:
	_on.draw_set_transform(at, deg_to_rad(-7.0), Vector2(1.0, 0.26))
	for k in RUBS:
		_on.draw_circle(Vector2.ZERO, wide * 0.5 * (k + 1.0) / RUBS, Color(0.95, 0.94, 0.89, 0.085), true, -1.0, true)
	_on.draw_set_transform(Vector2.ZERO)


func draw(index: int) -> void:
	if not is_here(index):
		return
	if favour.is_waiting():
		_draw_man(S.stands_at, S.man_waves)
		_draw_tag()
		return
	var clock := maxf(_clock, 0.0) - S.writes
	if clock < S.waits:
		_draw_man(S.chalks_at, S.man_chalks)
		return
	var walk := clampf((clock - S.waits) / S.walks, 0.0, 1.0)
	_draw_man(lerpf(S.chalks_at, S.ladder_at, walk), S.man_stands,
			maxf(clock - S.waits - S.walks, 0.0) / S.climbs, absf(sin(walk * PI * 4.0)) * 0.03)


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


func _tag() -> Rect2:
	var man := _man(S.stands_at, S.man_waves)
	var wide := 0.0
	for line in S.cellar_words:
		wide = maxf(wide, head.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT).x)
	return Rect2(man.position + man.size * Vector2(0.86, 0.12),
			Vector2(wide + S.tag_point + S.tag_pad * 2.0, LINE * S.cellar_words.size() + 20.0))


func _draw_tag() -> void:
	var r := _tag()
	FavourPapers.draw_tag(_on, r, U.yellow, is_hot)
	for k in S.cellar_words.size():
		_on.draw_string(head, r.position + Vector2(S.tag_point + S.tag_pad, 29.0 + LINE * k), S.cellar_words[k],
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT, U.ink)
