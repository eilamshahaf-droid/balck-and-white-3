class_name JoinOutline
extends Control
## Round the one house that signs over or joins next, or the one under the hand while it does,
## runs a line drawn over everything in the city (thin where another house stands before it), and it is the bar: white, filling between its
## white edges with green-blue, from the top left on. One paper stands beside the house and says how
## long it takes (what signing for it costs is on the petition); while somebody would answer there it is a button that knocks
## (Knocks), and after that it says for a moment what the knock took off. No other paper lies on that house
## (`clear`), and those near it fold to pins (`is_near`). Where the hand hurries an office the paper has a glove: the hand
## on it holds that door, and so does the hand a little beside the house (Campaigns.beside).
## When a house comes over its line closes and springs open round it, which is seen from anywhere. The next one waits until
## that is over, and its paper until the scrap over that house has been read.

const S: UiSettings = preload("res://data/ui.tres")
const K: KnockSettings = preload("res://data/knock.tres")
const Sfx := preload("res://scripts/sfx.gd")

@export var bars: TakeoverBars
@export var marks: WorldMarks
@export var frame: DeskFrame
@export var camera: Camera3D
@export var hand: GodHand

## The house on the screen, what one can see of it, with a little room round it; empty while there is none.
var clear := Rect2()

var _line := HouseLine.new()
var _paper := Rect2()   # that says how long,
var _is_left := false   # and on which side
var _seen := Transform3D()
var _timer := 0.0
var _over: Node3D         # the house that just came over,
var _open := 0.0          # and how far its line has sprung open
var _springs: Tween
var _alone := 0.0         # seconds the next one still waits, and its paper
var _paper_waits := 0.0
var _spared := ""         # what a knock took off, for so many seconds more
var _spared_left := 0.0
var _hot := false         # the hand is on the button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.papers.append(func(at: Vector2) -> Node3D: return bars.needed.building if is_on_button(at) else null)
	hand.shields.append(func(at: Vector2) -> bool:
		return clear.has_area() and _paper.has_point(at) and not frame.is_taken() and not is_on_button(at) and not frame.petition.tooltip.is_at(at))
	bars.districts.building_joined.connect(_on_building_joined)
	bars.campaigns.taken.connect(_leave_alone.unbind(1))
	bars.knocks.answered.connect(_on_answered)


func _process(delta: float) -> void:
	bars.campaigns.beside = _beside()
	_timer -= delta
	_alone -= delta
	_paper_waits -= delta
	_spared_left -= delta
	var is_hot := is_on_button(get_local_mouse_position())
	if is_hot != _hot:
		_hot = is_hot
		queue_redraw()
	if _timer > 0.0 and camera.global_transform == _seen:
		return
	_timer = S.refresh
	_seen = camera.global_transform
	var before := [clear, _paper]
	_find()
	if before != [clear, _paper]:
		frame.turned.emit()   # what made way for it looks again where it may lie
	queue_redraw()


func _on_building_joined(index: int) -> void:
	if Sfx.muted:   # the way back into a saved city
		return
	_leave_alone()
	_over = bars.districts.buildings[index]
	if _springs:
		_springs.kill()
	_springs = create_tween()
	_springs.tween_method(func(share: float) -> void:
		_open = share
		queue_redraw(), 0.0, 1.0, S.join_springs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_springs.tween_callback(func() -> void: _over = null)


func _on_answered(_building: Node3D, spared: float) -> void:
	_spared = K.spared % maxi(roundi(spared), 1)
	_spared_left = K.spared_shows
	bars.look()
	_timer = 0.0


func _leave_alone() -> void:
	_spared_left = 0.0
	if not Sfx.muted:
		_alone = S.join_alone
		_paper_waits = S.join_alone + FloatingNote.life_of(S.note_joined)
		_find()   # its line goes at once: the bars already speak of the next house
		queue_redraw()


## Is the screen place `at` on the paper of a house where a click knocks, or that the hand hurries.
func is_on_button(at: Vector2) -> bool:
	return clear.has_area() and _paper.has_point(at) and bars.needed != null and is_instance_valid(bars.needed.building) \
			and (bars.needed.by_hand or bars.needed.can_knock) and not frame.is_taken() and not frame.petition.tooltip.is_at(at)   # a house's tag lies over it


## The house, where the hand is only a little beside it.
func _beside() -> Node3D:
	var strip := bars.needed
	if not clear.has_area() or strip == null or not strip.by_hand or hand.held or hand.carried or hand.is_pointing() \
			or frame.is_taken() or not is_instance_valid(strip.building):
		return null
	var at := get_local_mouse_position()
	if not clear.grow(S.join_beside).has_point(at):
		return null
	var line := _line.points
	if Geometry2D.is_point_in_polygon(at, line):
		return strip.building
	for k in line.size() - 1:
		if Geometry2D.get_closest_point_to_segment(at, line[k], line[k + 1]).distance_to(at) <= S.join_beside:
			return strip.building
	return null


## Is label `r` on the house or close to it: then it folds to a pin.
func is_near(r: Rect2) -> bool:
	return clear.has_area() and clear.grow(S.join_near).intersects(r)


## Does `r` lie on the house, or on the paper beside it.
func is_on(r: Rect2) -> bool:
	return clear.has_area() and (clear.intersects(r) or _paper.intersects(r))


## Where what is said of the house lies.
func paper() -> Rect2:
	return _paper


## Label `r` moved the shortest way off the house and its paper.
func off(r: Rect2) -> Rect2:
	if not is_on(r):
		return r
	var best := r
	var least := INF
	var screen := get_rect().grow(-S.frame_edge)
	screen.position.y = S.frame_top
	for part: Rect2 in [clear, _paper, clear.merge(_paper)]:
		for at: Vector2 in [Vector2(part.position.x - S.frame_gap - r.size.x, r.position.y), Vector2(part.end.x + S.frame_gap, r.position.y),
				Vector2(r.position.x, part.position.y - S.frame_gap - r.size.y), Vector2(r.position.x, part.end.y + S.frame_gap)]:
			var there := Rect2(at, r.size)
			var far := at.distance_squared_to(r.position)
			if far < least and not is_on(there) and screen.encloses(there):
				least = far
				best = there
	return best


## Where the house is, and the side its paper stands on.
func _find() -> void:
	clear = Rect2()
	_paper = Rect2()
	_line = HouseLine.new()
	var strip := bars.needed
	if strip == null or not is_instance_valid(strip.building) or _alone > 0.0:
		return
	var box := marks.bounds_of(strip.building)
	if not get_rect().intersects(box) or box.size.x > size.x * S.join_too_wide:   # or the camera is right before it
		return
	_line = HouseLine.of(camera, strip.building, hand.rig.glass.rids())
	var is_behind := _line.hidden_share() > S.line_hidden
	clear = (_line.seen_bounds() if is_behind else box).grow(S.join_line)
	if _paper_waits > 0.0 or frame.petition.tooltip.speaks_of(strip.building):
		return
	var words := _words(strip)
	var wide := 0.0
	for line in words:
		wide = maxf(wide, IconText.width(line, _font(), S.join_font))
	var room := Vector2(wide + 24.0, words.size() * S.join_row + 12.0)
	var y := clear.get_center().y - room.y / 2.0
	var right := Rect2(Vector2(clear.end.x + S.frame_gap, y), room)
	var left := Rect2(Vector2(clear.position.x - S.frame_gap - room.x, y), room)
	var fits := func(r: Rect2) -> bool:
		return r.position.x > S.frame_edge and r.end.x < frame.forms.clear_to(r.position.y, r.end.y) - S.frame_edge \
				and not frame.is_covered(r, strip.building) and not frame.is_on_paper(r.grow(S.frame_gap))
	var sides: Array = [left, right] if _is_left else [right, left]   # it stays where it is as long as it can
	if is_behind:   # beside it stands the house that hides it: over its roof, if there is room
		sides.push_front(Rect2(Vector2(clear.get_center().x - room.x / 2.0, clear.position.y - S.frame_gap - room.y), room))
	var good: Array = sides.filter(fits)
	var free: Array = good.filter(func(r: Rect2) -> bool: return not frame.signs.would_cover(r))
	_paper = free[0] if not free.is_empty() else good[0] if not good.is_empty() else right
	_is_left = _paper == left
	_paper.position.y = clampf(_paper.position.y, frame.top_over(_paper), maxf(size.y - S.edge_foot - room.y, 0.0))
	_paper.position.x = clampf(_paper.position.x, S.frame_edge, maxf(size.x - S.frame_edge - room.x, 0.0))
	var tag := frame.petition.tooltip.get_rect() if frame.petition.tooltip.visible else Rect2()
	if tag.intersects(_paper) and tag.end.y + S.frame_gap + room.y < size.y - S.edge_foot:   # it hangs under the open tag
		_paper.position.y = tag.end.y + S.frame_gap
	for other: Rect2 in [frame.shrine_hand.taken(), frame.mission.said.taken()]:
		if _paper.intersects(other):
			_paper.position.y = other.position.y - S.frame_gap - room.y


func _font() -> Font:
	return get_theme_font(&"font", &"Number")


## How long it takes or what it waits for, with a glove where the hand would hurry it or can knock.
func _words(strip: TakeoverBars.Strip) -> PackedStringArray:
	var words := PackedStringArray([strip.line])
	if strip.pins + strip.coming_pins > 0:
		words[0] = "{rep}".repeat(mini(strip.pins + strip.coming_pins, S.strip_most_pins)) + " " + words[0]
	if strip.by_hand:
		words[0] = "{hand} " + words[0]
	elif strip.can_knock:
		words[0] = K.button % (words[0].left(1).to_upper() + words[0].substr(1) if strip.pins + strip.coming_pins == 0 else words[0])
	if bars.is_pressed_too_long(strip):
		words.append(S.strip_rest)
	elif _spared_left > 0.0 and not strip.can_knock:
		words.append(_spared)
	return words


func _draw() -> void:
	if _over:
		_draw_spring()
	var strip := bars.needed
	if not clear.has_area() or strip == null:
		return
	if _line.is_empty():
		return
	var share := strip.share
	UnderPaper.add(self, func(low: CanvasItem) -> void:
		_line.draw(low, S.ink, S.join_line + 3.0, S.line_thin + 2.0)
		_line.draw(low, S.note_paper, S.join_line, S.line_thin)
		_line.draw(low, S.freedom, S.join_line - S.join_edge * 2.0, S.line_thin, share))
	if not _paper.has_area() or frame.is_taken() or frame.is_under_sign(_paper):
		return
	var face := _paper
	if strip.can_knock:
		face = Ink.button(self, _paper, S.yellow if _hot else S.tape_color, _hot)
	else:
		Ink.torn(self, _paper, S.yellow if strip.fast else S.note_paper)   # being there is all it takes: nothing to press
	var words := _words(strip)
	for k in words.size():
		IconText.draw(self, face.position + Vector2(12.0, 6.0 + S.join_row * (k + 0.75)), words[k], _font(), S.join_font, S.ink)


## The line of the house that came over, whole, opening away from it and getting thin.
func _draw_spring() -> void:
	var line := marks.outline_of(_over)
	if line.is_empty():
		return
	var box := Rect2(line[0], Vector2.ZERO)
	for p in line:
		box = box.expand(p)
	var middle := box.get_center()
	var grown := 1.0 + _open * S.join_spring_px * 2.0 / maxf(box.size.length() / sqrt(2.0), 1.0)
	for k in line.size():
		line[k] = middle + (line[k] - middle) * grown
	draw_polyline(line, Color(S.note_paper, 1.0 - _open), (S.join_line + 6.0) * (1.0 - _open * 0.6), true)
	draw_polyline(line, Color(S.freedom, 1.0 - _open), S.join_line * (1.0 - _open * 0.6), true)
