class_name ShrineHand
extends Control
## The Shrine's statue once more, on the desk at the lower left: with the candles its fingers open, and
## from the first twenty on a yawn lies in it for each twenty. A click takes one (Yawns).

const S: ShrineSettings = preload("res://data/shrine.tres")
const U: UiSettings = preload("res://data/ui.tres")
const Sfx := preload("res://scripts/sfx.gd")
const PLATE := 30.0        # high, or with the yawn's name on it
const PLATE_READY := 54.0

@export var shrine: Shrine
@export var yawns: Yawns
@export var hand: GodHand
@export var rig: GodCamera
@export var cards: EdictCards   # while the decrees lie there its words wait

var _clock := 0.0
var _had := 0        # so many yawns lay there
var _mouths := 0     # whose mouth is open
var _is_hot := false
var _news := 0.0     # seconds it still says what lit the first candle
var _is_mute := false

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	get_viewport().size_changed.connect(_lay)
	shrine.changed.connect(_look)
	shrine.lit.connect(func() -> void: _news = S.news_seconds)
	mouse_entered.connect(_point.bind(true))
	mouse_exited.connect(_point.bind(false))
	visibility_changed.connect(func() -> void:
		if not visible:
			_point(false))
	_look()


## So much of the screen it takes; empty while it isn't there.
func taken() -> Rect2:
	return get_rect() if visible else Rect2()


func _look() -> void:
	visible = shrine.is_lit
	var have := shrine.yawns()
	if have > _had and visible and not FloatingNote.quiet:
		_clock = S.yawns_every - S.yawns_for   # the new one yawns at once
		if not BackgroundSound.is_hushed():
			Sfx.ui(get_tree(), &"yawn")
	_had = have
	_lay()
	queue_redraw()


func _lay() -> void:
	var screen := get_viewport_rect().size
	var wide := minf(S.desk_wide, screen.x * S.desk_share)
	size = Vector2(wide, wide * S.desk_part.size.y / S.desk_part.size.x + _plate() * 0.6)
	position = Vector2(S.desk_margin.x, screen.y - S.desk_margin.y - size.y)


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	if cards.visible != _is_mute:
		_is_mute = cards.visible
		queue_redraw()
	if _news > 0.0 and not _is_mute:
		_news -= delta
		if _news <= 0.0:
			queue_redraw()
	var mouths := 0
	for k in shrine.yawns():   # each yawns in its turn
		mouths += (1 << k) if S.picture_at(_clock - k * S.yawns_for) == S.yawn_wide else 0
	if mouths != _mouths:
		_mouths = mouths
		queue_redraw()


func _point(on: bool) -> void:
	_is_hot = on
	yawns.offer(on and shrine.yawns() > 0)
	Pointer.ask(self, on)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
		return
	accept_event()
	if shrine.yawns() < 1:
		rig.show_place(shrine.house().global_position, false, shrine.house())
	elif not yawns.take():
		Sfx.ui(get_tree(), &"error")


func _plate() -> float:
	return PLATE_READY if shrine.yawns() > 0 else PLATE


func _draw() -> void:
	var picture := S.desk_hand(shrine.look())
	var part := Rect2(S.desk_part.position * picture.get_size(), S.desk_part.size * picture.get_size())
	var whole := size.x / S.desk_part.size.x
	var room := Rect2(Vector2.ZERO, Vector2(size.x, whole * S.desk_part.size.y))
	draw_texture_rect_region(picture, room, part)
	var have := shrine.yawns()
	if have > 0:
		for k in S.desk_places(have).size():
			var place := S.desk_places(have)[k]
			var wide := place.z * whole
			var at := (Vector2(place.x, place.y) - S.desk_part.position) * whole
			draw_texture_rect(S.picture_at(_clock - k * S.yawns_for), Rect2(at - Vector2.ONE * wide / 2.0, Vector2.ONE * wide), false)
	_draw_plate(have)
	if _is_mute:
		return
	if _news > 0.0:
		_draw_note(S.news)
	elif _is_hot:
		_draw_note(S.few_words % ceili(S.yawn_cost - shrine.candles) if have == 0
				else S.yawn_words if yawns.reaches_anybody() else S.yawn_words + "\n" + S.offer_nobody)


## What a yawn is good for, or how many candles are missing yet and who lights them.
func _draw_note(words: String) -> void:
	var font := get_theme_font(&"font", &"Label")
	var lines := words.split("\n")
	var wide := 0.0
	for line in lines:
		wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x)
	var tall := lines.size() * 21.0 + 16.0
	var r := Rect2(Vector2(size.x + U.frame_gap, (size.y - tall) / 2.0), Vector2(wide + 28.0, tall))
	Ink.paper(self, r, U.god_paper, U.god_ink)
	for k in lines.size():
		draw_string(font, r.position + Vector2(14.0, 25.0 + k * 21.0), lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, U.ink)


## Under it how many candles there are, or that a yawn is ready and what it costs.
func _draw_plate(have: int) -> void:
	var high := _plate()
	var price := S.plate_price % roundi(S.yawn_cost)
	var words := S.plate_words % [floori(shrine.candles), roundi(S.yawn_cost)]
	if have > 0:
		words = S.plate_most if shrine.candles >= S.most else price
	var wide := IconText.width(words, _number, 16)
	if have > 0:
		wide = maxf(wide, _head.get_string_size(S.plate_title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20).x)
	var r := Rect2(Vector2((size.x - wide) / 2.0 - 12.0, size.y - high), Vector2(wide + 24.0, high))
	if have == 0:
		Ink.paper(self, r, U.god_paper, U.god_ink)
	else:
		r = Ink.button(self, r, U.yellow if _is_hot else U.god_paper, _is_hot)
		draw_string(_head, Vector2(0.0, r.position.y + 25.0), S.plate_title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, U.ink)
	IconText.draw(self, Vector2((size.x - IconText.width(words, _number, 16)) / 2.0, r.end.y - 9.0), words, _number, 16, U.ink)
