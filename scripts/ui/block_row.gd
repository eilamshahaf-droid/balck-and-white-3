class_name BlockRow
extends Control
## The one picture of the whole district (the UI brief for it): a slot for every block that
## must be won. Free ones fill it from the left, crooked, in colours; taken ones from the
## right, straight gold; a red ribbon ties up one that City Hall wants back. The key at its
## end is still to be had, until a seal shows which ending is certain. On the number strip, on
## Continue, on the certificate.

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
## At its end hangs the key of the office that gave up, where the seal was (the certificate).
var shows_key := false
## That block came over by itself; else it was taken.
var newest_free := true

var _free := 0
var _taken := 0
var _tied_free := 0
var _tied_taken := 0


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


## How `districts` stands now, with the block City Hall appeals for tied up.
func show_wanted_back(districts: Districts) -> void:
	var free := districts.freed_count()
	var tied := districts.state_of(districts.block_of(districts.appealed)) if districts.appealed >= 0 \
			else Districts.State.CLOSED
	show_blocks(free, districts.settled_count() - free, int(tied == Districts.State.FREE),
			int(tied == Districts.State.TAKEN))


func _slots() -> int:
	return maxi(StageProfile.now().blocks_to_win, _free + _taken)


func _slot() -> Vector2:
	return Vector2(tall * 2.3, tall)


func _get_minimum_size() -> Vector2:
	var step := _slot().x + tall * S.row_gap
	return Vector2(_slots() * step + (tall * 2.6 if StageProfile.now().free_to_win > 0 else 0.0), tall * 2.1)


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
		var tied := false
		if k < _free:
			_draw_free(r, k)
			tied = k >= _free - _tied_free
		elif k >= slots - _taken:
			_draw_taken(r)
			tied = k < slots - _taken + _tied_taken
		else:
			draw_rect(r, Color(S.note_paper, 0.55))
			_dash(r)
		if tied:
			var mid := r.get_center()
			draw_line(Vector2(mid.x, r.position.y - 4.0), Vector2(mid.x, r.end.y + 4.0), S.red, tall * 0.3)
			draw_line(Vector2(r.position.x - 3.0, mid.y), Vector2(r.end.x + 3.0, mid.y), S.red, tall * 0.3)
	if shows_key:
		UiIcon.draw_on(self, UiIcon.Kind.KEY, Rect2(slots * step, 0.0, size.x - slots * step, size.y))
	elif StageProfile.now().free_to_win > 0:
		_draw_seal(Vector2(slots * step + tall * 1.3, size.y / 2.0))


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


func _dash(r: Rect2) -> void:
	var corners := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end,
			Vector2(r.position.x, r.end.y)])
	for k in 4:
		draw_dashed_line(corners[k], corners[(k + 1) % 4], S.ink, 1.5, 3.5)


## The key of the last office that gives up, still to be had.
func _dash_key(mid: Vector2) -> void:
	var r := tall * 0.5
	var bow := mid - Vector2(tall * 0.75, 0.0)
	for k in 7:
		draw_arc(bow, r, TAU * (k + 0.2) / 7.0, TAU * (k + 0.85) / 7.0, 4, S.ink, 2.0, true)
	var tip := bow + Vector2(tall * 2.0, 0.0)
	draw_line(bow + Vector2(r, 0.0), tip, S.ink, 2.0)
	for back: float in [0.0, 0.5]:
		var top := tip - Vector2(tall * back + 1.0, 0.0)
		draw_line(top, top + Vector2(0.0, tall * 0.5), S.ink, 2.0)


## A dashed key until one side has enough: then the coloured seal of Freedom, or the gold one of Control.
func _draw_seal(mid: Vector2) -> void:
	var r := tall * 0.95
	if _free >= StageProfile.now().free_to_win:
		for k in 12:
			draw_set_transform(mid, TAU * k / 12.0)
			draw_rect(Rect2(-r * 0.28, -r * 1.1, r * 0.56, r), S.free_colors[k % S.free_colors.size()])
		draw_set_transform(Vector2.ZERO)
	elif _taken >= StageProfile.now().taken_to_win:
		for k in 6:
			draw_set_transform(mid, TAU * k / 24.0)
			draw_rect(Rect2(-Vector2.ONE * r * 0.8, Vector2.ONE * r * 1.6), S.taken_gold.darkened(0.2))
		draw_set_transform(Vector2.ZERO)
	else:
		_dash_key(mid)
		return
	draw_circle(mid, r * 0.62, S.taken_gold, true, -1.0, true)
	draw_circle(mid, r * 0.62, S.taken_edge, false, 1.2, true)


## The words for the hand at `at` on the screen: over the seal, who leads.
func words_at(at: Vector2, free: int, taken: int) -> String:
	var slots := _slots() * (_slot().x + tall * S.row_gap)
	var stage := StageProfile.now()
	if at.x - global_position.x > slots and free != taken and free < stage.free_to_win and taken < stage.taken_to_win:
		return S.row_leads_free if free > taken else S.row_leads_taken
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
