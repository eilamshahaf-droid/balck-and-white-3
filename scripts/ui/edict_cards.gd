class_name EdictCards
extends Control
## The three cards with the god's decrees for a block you took (Edicts), at the bottom of the desk: they come up once when the
## row of blocks has gone and the hand is free. The hand on one shows its ghost on the street, a click puts it there.
## "Later", Esc or a click on the street puts them away, and they wait at the lower left (EdictFans). Nothing pauses.
## While the decree stands up the desk is gone but for the strip and City Hall, until it stands or the player does something.

signal opened

const Sfx := preload("res://scripts/sfx.gd")
const U: UiSettings = preload("res://data/ui.tres")
const COUNT := 3
const LATER := 3
const HEAD := 54.0         # over the cards, for what they are about
const RISE_SECONDS := 0.25

@export var edicts: Edicts
@export var street: EdictShow
@export var economy: Economy
@export var party: BlockParty
@export var hand: GodHand
@export var frame: DeskFrame
@export var rig: GodCamera
@export var said: SaidLine

var pictures: EdictPictures

var _s: EdictSettings
var _block := -1
var _shown: Dictionary[int, bool] = {}   # the blocks they came up for by themselves
var _hot := -1
var _since := 0.0
var _timer := 0.0
var _quiet: QuietDesk
var _hushed := 0.0   # seconds the desk stays away


func _ready() -> void:
	_s = edicts.settings
	visible = false
	pictures = EdictPictures.new(_s)
	add_child(pictures)
	pictures.taken.connect(queue_redraw)
	_quiet = QuietDesk.new(get_parent() as Control)
	street.begun.connect(func(seconds: float) -> void:
		_hushed = seconds
		_quiet.hush([self, frame.strip, frame.signs, frame.forms, frame.forms.dial], _s.hushes))
	get_viewport().size_changed.connect(_lay)
	_lay()


## The cards for `block`, which waits for its decree.
func open_for(block: int) -> void:
	if not edicts.waiting.has(block):
		return
	_block = block
	_shown[block] = true
	_since = 0.0
	_hot = -1
	visible = true
	opened.emit()


## The player asked for them: fly there too.
func go_to(block: int) -> void:
	open_for(block)
	_look(block, Edicts.Edict.STATUE)


func put_away() -> void:
	if not visible:
		return
	visible = false
	street.offer_none()
	Pointer.ask(self, false)


func _lay() -> void:
	var wide := COUNT * _s.card.x + (COUNT - 1) * _s.card_gap + _s.later_from + _s.later_size.x
	var tall := HEAD + _s.card.y + _s.card_rises
	var screen := get_viewport_rect().size
	size = Vector2(wide, tall)
	position = Vector2(minf(_s.cards_left, maxf(screen.x - wide - U.frame_edge, 0.0)), screen.y - tall + _s.card_hangs)


func _process(delta: float) -> void:
	if _hushed > 0.0:
		_hushed -= delta
		if _hushed <= 0.0:
			_quiet.speak(_s.hushes)
	if visible:
		_since += delta
		if not edicts.waiting.has(_block) or not economy.in_city or party.is_on() or not is_visible_in_tree():   # the district may end meanwhile
			put_away()
			return
		_point(_at(get_local_mouse_position()))
		queue_redraw()
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = U.refresh
	for block in edicts.waiting:
		if not _shown.has(block):
			if not _is_busy():
				open_for(block)
			return


## The player is at something else, or somebody speaks: they wait.
func _is_busy() -> bool:
	return not economy.in_city or party.is_on() or hand.held != null or hand.carried != null or frame.is_open() or frame.is_rush(U.rush_decrees) \
			or not said.is_free() or edicts.districts.is_won() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _point(at: int) -> void:
	if at == _hot:
		return
	_hot = at
	Pointer.ask(self, at >= 0)
	if at < 0 or at == LATER:
		street.offer_none()
		return
	street.offer(_block, at as Edicts.Edict)
	if not _is_in_sight(at as Edicts.Edict):
		_look(_block, at as Edicts.Edict)


func _look(block: int, edict: Edicts.Edict) -> void:
	var sight := street.sight_of(block, edict)
	sight.look(rig)
	sight.queue_free()


## Can the player see the place the card is about, over the cards.
func _is_in_sight(edict: Edicts.Edict) -> bool:
	var sight := street.sight_of(_block, edict)
	var free := Rect2(Vector2.ZERO, Vector2(get_viewport_rect().size.x, position.y)).grow(-U.frame_edge)
	var out := sight.spots.all(func(spot: Vector3) -> bool:
		return not rig.camera.is_position_behind(spot) and free.has_point(rig.camera.unproject_position(spot)) and rig.sees(spot) \
				and rig.camera.global_position.distance_to(spot) < sight.away * 1.6)
	sight.queue_free()
	return out


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		if _hushed > 0.0:
			_hushed = 0.0
			_quiet.speak(_s.hushes)
		_quiet.settle()   # what the player does may hush it again
	if visible and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and _at(get_local_mouse_position()) < 0:
		put_away()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		put_away()
		get_viewport().set_input_as_handled()


func _has_point(at: Vector2) -> bool:
	return _at(at) >= 0


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	var at := _at((event as InputEventMouseButton).position)
	if at < 0 or _since < U.last_grace:   # that click was meant for the city they came up over
		return
	Sfx.ui(get_tree(), &"choose")
	var block := _block
	put_away()
	if at != LATER:
		edicts.choose(block, at as Edicts.Edict)


# --- How they look ---

func _card(n: int) -> Rect2:
	var up := _s.card_rises if n == _hot else 0.0
	return Rect2(n * (_s.card.x + _s.card_gap), HEAD + _s.card_rises - up, _s.card.x, _s.card.y)


func _later() -> Rect2:
	return Rect2(Vector2(size.x - _s.later_size.x, size.y - _s.card_hangs - _s.later_size.y - U.frame_edge), _s.later_size)


## The card at `at`, LATER, or -1.
func _at(at: Vector2) -> int:
	for n in COUNT:
		if _card(n).grow_side(SIDE_BOTTOM, _s.card_rises).has_point(at):
			return n
	return LATER if _later().has_point(at) else -1


func _draw() -> void:
	var under := (1.0 - ease(clampf(_since / RISE_SECONDS, 0.0, 1.0), 0.4)) * size.y
	draw_set_transform(Vector2(0.0, under))
	var font := get_theme_font(&"font", &"Label")
	var words := _s.heading % edicts.districts.block_name(_block)
	Ink.torn(self, Rect2(40.0, 4.0, font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 21).x + 32.0, 38.0), U.tape_color)
	draw_string(font, Vector2(56.0, 30.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 21, U.ink)
	for n in COUNT:
		if n != _hot:
			_draw_card(n, under)
	if _hot >= 0 and _hot < COUNT:
		_draw_card(_hot, under)
	draw_set_transform(Vector2(0.0, under))
	var r := Ink.button(self, _later(), U.yellow if _hot == LATER else U.tape_color, _hot == LATER)
	draw_string(font, Vector2(r.position.x, r.get_center().y + 7.0), _s.later, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, U.ink)


func _draw_card(n: int, under: float) -> void:
	var r := _card(n)
	var edict := n as Edicts.Edict
	var had := edicts.level(edict)
	draw_set_transform(r.get_center() + Vector2(0.0, under), deg_to_rad(_s.card_tilts[n]))
	r = Rect2(-r.size / 2.0, r.size)
	r = Ink.button(self, r, U.yellow if n == _hot else U.god_paper, n == _hot, U.god_ink)
	var place := Rect2(Vector2(r.get_center().x - _s.card_picture.x / 2.0, r.position.y + 12.0), _s.card_picture)
	draw_picture(self, place, pictures.picture(edict, mini(had + 1, Edicts.LEVELS)))
	var font := get_theme_font(&"font", &"Heading")
	var words := _s.title(edict, had + 1)
	var big := minf(1.0, (r.size.x - 16.0) / font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _s.title_font).x)
	draw_string(font, Vector2(r.position.x, place.end.y + 30.0), words, HORIZONTAL_ALIGNMENT_CENTER, r.size.x,
			floori(_s.title_font * big), U.ink)
	for k in Edicts.LEVELS:
		var at := Vector2(r.get_center().x + (k - 1) * _s.dot * 3.2, place.end.y + 50.0)
		draw_circle(at, _s.dot, U.god_ink if k < had + int(n == _hot) else Color(U.note_paper, 0.8), true, -1.0, true)
		draw_arc(at, _s.dot, 0.0, TAU, 20, U.ink, 2.0, true)


static func draw_picture(on: CanvasItem, place: Rect2, picture: Texture2D) -> void:
	if picture:
		on.draw_texture_rect(picture, place, false)
	on.draw_rect(place, U.ink, false, 2.0)
