class_name BlockRow
extends Control
## The one picture of the whole district (the UI brief for it): a slot for every block that
## must be won. Free ones fill it from the left, crooked, in colours; taken ones from the
## right, straight gold; one that City Hall wants back is tied with its red tape. On
## the number strip, on Continue, and on the certificate with the last office's key at its end.

## A click on slot `slot`.
signal pressed(slot: int)

const S: UiSettings = preload("res://data/ui.tres")
const D: DistrictSettings = preload("res://data/districts.tres")

## The height of a slot; everything else follows from it.
var tall := 13.0:
	set(v):
		tall = v
		update_minimum_size()

## The slot of the block won last falls in: 0 it is still large over its place, 1 it lies there.
var arrival := 1.0:
	set(v):
		arrival = v
		queue_redraw()
## At its end hangs the key of the office that gave up (the certificate).
var shows_key := false:
	set(v):
		shows_key = v
		update_minimum_size()
## That block came over by itself; else it was taken.
var newest_free := true

var _free := 0
var _taken := 0
var _tied_free := 0
var _tied_taken := 0
## Seconds until City Hall has it.
var wanted_in := 0.0


func _init(p_tall := 13.0) -> void:
	tall = p_tall
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Show `free` and `taken` blocks, of which City Hall wants so many back.
func show_blocks(free: int, taken: int, tied_free := 0, tied_taken := 0) -> void:
	if free == _free and taken == _taken and tied_free == _tied_free and tied_taken == _tied_taken:
		return
	_free = free
	_taken = taken
	_tied_free = tied_free
	_tied_taken = tied_taken
	update_minimum_size()
	queue_redraw()


## Its slots are buttons.
func take_clicks() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _slot_at(event.position) >= 0:
			pressed.emit(_slot_at(event.position))


## The slot at `at`, -1 for none.
func _slot_at(at: Vector2) -> int:
	var slot := floori(at.x / (_slot().x + tall * S.row_gap))
	return slot if slot < _slots() else -1


## The block of `districts` that slot `slot` stands for: a won one, tied ones as they are drawn;
## -1 for one still to be won.
func block_of(slot: int, districts: Districts) -> int:
	for state: Districts.State in [Districts.State.FREE, Districts.State.TAKEN]:
		var blocks := range(districts.block_count()).filter(func(b: int) -> bool: return districts.state_of(b) == state)
		var wanted := districts.block_of(districts.appealed) if districts.appealed >= 0 else -1
		if blocks.has(wanted):
			blocks.erase(wanted)
			if state == Districts.State.FREE:
				blocks.append(wanted)
			else:
				blocks.push_front(wanted)
		var k := slot if state == Districts.State.FREE else slot - _slots() + blocks.size()
		if k >= 0 and k < blocks.size():
			return blocks[k]
	return -1


## How the district stands now, with the block that one of `appeals` is about marked.
func show_wanted_back(appeals: Appeals) -> void:
	var districts := appeals.districts
	wanted_in = appeals.seconds_left()
	var free := districts.freed_count()
	var tied := districts.state_of(districts.block_of(districts.appealed)) if districts.appealed >= 0 \
			else Districts.State.CLOSED
	show_blocks(free, districts.settled_count() - free, int(tied == Districts.State.FREE),
			int(tied == Districts.State.TAKEN))


## The slot of the block City Hall wants back, or -1.
func _tied_slot() -> int:
	return _free - 1 if _tied_free > 0 else (_slots() - _taken if _tied_taken > 0 else -1)


func _slots() -> int:
	return maxi(StageProfile.now().blocks_to_win, _free + _taken)


func _slot() -> Vector2:
	return Vector2(tall * 2.3, tall)


func _get_minimum_size() -> Vector2:
	var step := _slot().x + tall * S.row_gap
	return Vector2(_slots() * step + (tall * 2.6 if shows_key else 0.0), tall * 2.1)


func _draw() -> void:
	var slots := _slots()
	var box := _slot()
	var step := box.x + tall * S.row_gap
	var top := (size.y - box.y) / 2.0
	var hot := _slot_at(get_local_mouse_position()) if mouse_filter == Control.MOUSE_FILTER_STOP \
			and Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()) else -1
	if hot >= 0:
		draw_rect(Rect2(Vector2(hot * step, top), box).grow(3.0), S.yellow)
	for k in slots:
		var r := Rect2(Vector2(k * step, top), box)
		if arrival < 1.0 and k == (_free - 1 if newest_free else slots - _taken):
			_dash(r)
			var large := box * lerpf(S.row_falls_from, 1.0, arrival)
			r = Rect2(r.get_center() - large / 2.0, large)
		if k < _free:
			_draw_free(r, k)
		elif k >= slots - _taken:
			_draw_taken(r)
		else:
			draw_rect(r, Color(S.note_paper, 0.55))
			_dash(r)
		if k == _tied_slot():
			_tie_up(r)
	if shows_key:
		UiIcon.draw_on(self, UiIcon.Kind.KEY, Rect2(slots * step, 0.0, size.x - slots * step, size.y))


func _draw_free(r: Rect2, k: int) -> void:
	draw_set_transform(r.get_center(), deg_to_rad(S.row_tilts[k % S.row_tilts.size()]))
	var at := Rect2(-r.size / 2.0, r.size)
	draw_rect(Rect2(at.position + Vector2(1.0, 2.0), at.size), S.paper_shadow)
	var part := Vector2(at.size.x / S.free_colors.size(), at.size.y)
	for c in S.free_colors.size():
		draw_rect(Rect2(at.position + Vector2(part.x * c, 0.0), part), S.free_colors[c])
	draw_rect(at, Color(S.ink, 0.65), false, 1.0)
	draw_set_transform(Vector2.ZERO)


func _draw_taken(r: Rect2) -> void:
	draw_rect(Rect2(r.position + Vector2(1.0, 2.0), r.size), S.paper_shadow)
	draw_rect(r, S.taken_gold)
	draw_line(r.position + Vector2(2.0, 3.0), Vector2(r.end.x - 2.0, r.position.y + 3.0),
			Color(1.0, 0.97, 0.82, 0.85), 2.0)
	draw_rect(r, S.taken_edge, false, 1.4)


## City Hall's tape round flag `r`, with a bow.
func _tie_up(r: Rect2) -> void:
	var wide := tall * S.row_tape
	var mid := r.get_center()
	draw_rect(Rect2(r.position.x - 2.0, mid.y - wide / 2.0, r.size.x + 4.0, wide), S.red)
	draw_rect(Rect2(mid.x - wide / 2.0, r.position.y - 2.0, wide, r.size.y + 4.0), S.red)
	for side: float in [-1.0, 1.0]:
		var loop := PackedVector2Array([mid, mid + Vector2(side * 0.3, -0.75) * tall, mid + Vector2(side * 0.68, -0.42) * tall])
		draw_colored_polygon(loop, S.red)


func _dash(r: Rect2) -> void:
	var corners := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end,
			Vector2(r.position.x, r.end.y)])
	for k in 4:
		draw_dashed_line(corners[k], corners[(k + 1) % 4], S.ink, 1.5, 3.5)


## The words for the hand at `at` on the screen: over the block the clerk is after they are others.
func words_at(at: Vector2, free: int, taken: int) -> String:
	if _tied_slot() >= 0 and _slot_at(at - global_position) == _tied_slot():
		var left := ceili(wanted_in)
		return S.row_wanted % [floori(left / 60.0), left % 60]
	return words(free, taken)


## What the row says in words, under the hand and when a block changes.
static func words(free: int, taken: int) -> String:
	var to_go := maxi(StageProfile.now().blocks_to_win - free - taken, 0)
	if StageProfile.now().free_to_win > 0 and free >= StageProfile.now().free_to_win:
		return S.row_free_all if to_go == 0 else S.row_free_sure % [S.number_word(free), S.number_word(to_go)]
	if StageProfile.now().free_to_win > 0 and taken >= StageProfile.now().taken_to_win:
		return S.row_taken_all if to_go == 0 else S.row_taken_sure % [S.number_word(taken), S.number_word(to_go)]
	if StageProfile.now().free_to_win > 0 and taken == StageProfile.now().taken_to_win - 1:
		return S.row_taken_near
	var line := S.row_words % [free, taken, to_go]
	return line + S.row_goal if StageProfile.now().free_to_win > 0 else line
