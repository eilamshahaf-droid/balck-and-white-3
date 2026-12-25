class_name LastName
extends Control
## The last name of a petition where the player paid the Fixer too (Pull.waits_last): a sheet in the upper middle
## with the two ways it can end, on two cards of the same weight. It opens by itself once for each block, as soon
## as nobody is busy; nothing pauses for it. A click beside it or Esc puts it away, and then "The last name"
## stays on the roof of that house (TakeoverBars) and on its tags, which open it again.

signal opened

const Sfx := preload("res://scripts/sfx.gd")
const S: UiSettings = preload("res://data/ui.tres")
const TITLE_SIZE := 28
const HEAD_SIZE := 21
const LINE_SIZE := 17

enum Way { SIGN, TAKE }

@export var pull: Pull
@export var districts: Districts
@export var economy: Economy
@export var party: BlockParty
@export var hand: GodHand
@export var frame: DeskFrame

var _block := -1
var _shown := -1    # the block it has opened by itself for
var _hot := -1
var _timer := 0.0
var _since := 0.0   # seconds it has been open


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	size = S.last_size


## Open it for `block`, whose last name waits.
func open_for(block: int) -> void:
	if not pull.waits_last(block):
		return
	_block = block
	_shown = block
	_since = 0.0
	position = Vector2((get_viewport_rect().size.x - size.x) / 2.0, S.last_top)
	visible = true
	queue_redraw()
	opened.emit()


func put_away() -> void:
	visible = false
	Pointer.ask(self, false)


func _process(delta: float) -> void:
	_timer -= delta
	if visible:
		_since += delta
		if not pull.waits_last(_block) or not economy.in_city:
			put_away()
			return
		Pointer.ask(self, get_rect().has_point(get_global_mouse_position()))
		var hot := _card_at(get_local_mouse_position())
		if hot != _hot or _timer <= 0.0:
			_hot = hot
			queue_redraw()
	if _timer > 0.0:
		return
	_timer = S.refresh
	var asks := pull.asking()
	if asks < 0:
		_shown = -1
	elif asks != _shown and not _is_busy():
		open_for(asks)


## The player is at something else: it waits.
func _is_busy() -> bool:
	return not economy.in_city or party.is_on() or hand.held != null or hand.carried != null \
			or frame.is_taken() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _input(event: InputEvent) -> void:
	if visible and event is InputEventMouseButton and event.pressed \
			and not get_rect().has_point((event as InputEventMouseButton).position):
		put_away()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		put_away()
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	var way := _card_at((event as InputEventMouseButton).position)
	if way < 0 or _since < S.last_grace:   # that click was meant for the city it opened over
		return
	Sfx.ui(get_tree(), &"choose" if (pull.let_sign(_block) if way == Way.SIGN else pull.aim(_block)) else &"error")
	put_away()


func _card(way: int) -> Rect2:
	var wide := (size.x - S.last_inset * 2.0 - S.last_gap) / 2.0
	return Rect2(S.last_inset + way * (wide + S.last_gap), S.last_cards_at, wide, size.y - S.last_cards_at - S.last_inset)


func _card_at(at: Vector2) -> int:
	return Way.SIGN if _card(Way.SIGN).has_point(at) else Way.TAKE if _card(Way.TAKE).has_point(at) else -1


func _draw() -> void:
	draw_set_transform(size / 2.0, deg_to_rad(S.last_tilt))
	draw_rect(Rect2(-size / 2.0 + Vector2(4.0, 7.0), size), S.paper_shadow)
	Ink.paper(self, Rect2(-size / 2.0, size), S.note_paper, S.ink)
	draw_set_transform(Vector2.ZERO)
	var all := districts.block_members(_block).size()
	_centred(size.x / 2.0, 44.0, S.last_title, &"Heading", TITLE_SIZE)
	SignedRow.draw(self, Vector2((size.x - SignedRow.width(all)) / 2.0, 74.0), districts.joined_in(_block), all)
	for way: int in Way.values():
		_draw_card(way, all)


func _draw_card(way: int, houses: int) -> void:
	var r := _card(way)
	var hot := way == _hot
	r = Ink.button(self, r, S.yellow if hot else S.way_paper(way), hot)
	var middle := r.get_center().x
	var tile := Rect2(middle - S.last_tile.x / 2.0, r.position.y + 14.0, S.last_tile.x, S.last_tile.y)
	if way == Way.SIGN:   # the colours of a free block, or your gold (BlockRow)
		for k in 4:
			draw_rect(Rect2(tile.position + Vector2(k * tile.size.x / 4.0, 0.0), Vector2(tile.size.x / 4.0, tile.size.y)), S.free_color(k))
	else:
		draw_rect(tile, S.taken_gold)
	draw_rect(tile, S.ink, false, 1.5)
	_centred(middle, r.position.y + 64.0, S.last_way(way), &"Label", HEAD_SIZE)
	var lines := S.way_leaves(way, houses).split("\n")
	for k in lines.size():
		_centred(middle, r.position.y + 90.0 + k * 22.0, lines[k], &"Label", LINE_SIZE)


func _centred(x: float, y: float, text: String, face: StringName, px: int) -> void:
	var font := get_theme_font(&"font", face)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
	draw_string(font, Vector2(x - wide / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, S.ink)
