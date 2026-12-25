class_name SurprisePapers
extends Control
## While an inspector hangs from the hand: a yellow line round every office he could be set down at (Surprise) and
## round no other house, a scrap at its door, with that door ajar on it and what there is to gain, and under the one he
## is near a yellow tag that says so in full. With none of them on the screen a flag at its edge points to the nearest.
## Nothing else in the city changes, as throwing him stays the first thing one does. Set down at another house of that
## block he says so, and the line stays round the office a little longer. A door that can't take him says why while he is held there, and when he is
## set down.

## He is near enough to a door: the tag there is the one open paper.
signal opened

const Sfx := preload("res://scripts/sfx.gd")
const S: SurpriseSettings = preload("res://data/surprise.tres")
const U: UiSettings = preload("res://data/ui.tres")
const AJAR := 0.35
const WIDE := 1.0

@export var surprise: Surprise
@export var marks: WorldMarks
@export var camera: Camera3D
@export var frame: DeskFrame

var _near: Node3D
var _busy: Node3D       # where he went in,
var _busy_left := 0.0   # and how long that is to be watched
var _shut: Node3D       # the one that says no,
var _shut_left := 0.0   # and how long after he was set down
var _flag := Rect2()    # the one at the edge of the screen,
var _is_on_flag := false   # and whether he is held on it
var _meant: Node3D      # the one he should have gone to,
var _meant_left := 0.0  # and how long that is shown


## A red door in `r`: `open` of the way (0 to 1), its leaf swinging out to the left.
static func draw_door(on: CanvasItem, r: Rect2, open: float) -> void:
	on.draw_rect(r, S.inside if open > 0.0 else S.leaf)
	on.draw_rect(r, U.ink, false, 2.0)
	var wide := r.size.x * cos(minf(open * 2.6, PI * 0.8))
	var low := r.size.y * 0.1 * minf(open * 2.0, 1.0)
	var leaf := PackedVector2Array([r.position, r.position + Vector2(wide, low), Vector2(r.position.x + wide, r.end.y + low),
			Vector2(r.position.x, r.end.y)])
	on.draw_colored_polygon(leaf, S.leaf)
	leaf.append(leaf[0])
	on.draw_polyline(leaf, U.ink, 2.0, true)
	on.draw_circle(r.position + Vector2(wide * 0.8, r.size.y * 0.55 + low * 0.8), 2.5, S.knob, true, -1.0, true)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surprise.changed.connect(func() -> void:
		set_process(surprise.is_on())
		_near = null
		queue_redraw())
	surprise.goes_in.connect(func(office: Node3D) -> void:
		_busy = office
		_busy_left = S.quiet_seconds
		set_process(true))
	surprise.turned_away.connect(func(office: Node3D) -> void:
		_shut = office
		_shut_left = S.refuses_for
		Sfx.ui(get_tree(), &"error")
		set_process(true))
	surprise.pointed_out.connect(func(office: Node3D) -> void:
		_meant = office
		_meant_left = S.points_for
		set_process(true))
	set_process(false)


## Nothing else is said at `building`: he is about to be set down there, or was, until it is over and the hand
## has gone elsewhere.
func hides(building: Node3D) -> bool:
	return building != null and (building == _near or building == _busy or building == _shut)


## Is he near a door.
func is_open() -> bool:
	return _near != null


## The hand keeps what it holds.
func put_away() -> void:
	pass


func _process(delta: float) -> void:
	_busy_left -= delta
	if _busy and _busy_left <= 0.0 and surprise.hand.pointed_part != _busy:
		_busy = null
	_shut_left -= delta
	if surprise.is_on() or _shut_left <= 0.0:
		_shut = surprise.near_shut()
	_meant_left -= delta
	if _meant_left <= 0.0:
		_meant = null
	_is_on_flag = surprise.is_on() and _flag.has_area() and frame.hanging.rect().grow(-S.flag_takes).intersects(_flag)
	surprise.hand.rig.led = EdgeLabel.way_to(camera, surprise.nearest().global_position) if _is_on_flag else Vector2.ZERO
	set_process(_busy != null or _shut != null or _meant != null or surprise.is_on())
	var before := _near
	_near = surprise.near()
	if _near and before == null:
		opened.emit()
	queue_redraw()


func _draw() -> void:
	var before := _flag
	_flag = Rect2()
	if _shut:
		_draw_no(_shut)
	if _meant:
		_draw_line(_meant)
	var seen := surprise.offices().filter(func(office: Node3D) -> bool:
		return not camera.is_position_behind(BuildingBox.door_of(office)) and not EdgeLabel.is_out(camera, office.global_position))
	for office: Node3D in seen:
		_draw_line(office)
	for office: Node3D in seen:
		var at := camera.unproject_position(BuildingBox.door_of(office))
		if office == _near:
			_draw_tag(office, at)
		else:
			_draw_scrap(at)
	if seen.is_empty() and not surprise.offices().is_empty():
		_draw_flag(surprise.nearest(), before)


func _draw_line(office: Node3D) -> void:
	HouseLine.of(camera, office, surprise.hand.rig.glass.rids()).draw_marked(self)


func _draw_scrap(door: Vector2) -> void:
	var r := frame.inside(Rect2(door + Vector2(-S.scrap.x / 2.0, S.under_door), S.scrap), Vector2.INF)
	Ink.tie_under(self, Vector2(door.x, r.position.y), door)
	Ink.paper(self, r, U.tape_color, U.kraft_edge)
	_write_gain(r)


## At the edge of the screen, with a tip toward `office`, which lies beyond it. It says no prize, or it is taken for the
## place itself; while he is held on it the city moves there, and it stays where it was (`before`).
func _draw_flag(office: Node3D, before: Rect2) -> void:
	var r := before if _is_on_flag else EdgeLabel.place(camera, frame, S.flag + Vector2.ONE * S.flag_tip * 2.0, office.global_position).grow(-S.flag_tip)
	var way := EdgeLabel.way_to(camera, office.global_position)
	var across := absf(way.x) * size.y > absf(way.y) * size.x
	var tip := Vector2(signf(way.x), 0.0) if across else Vector2(0.0, signf(way.y))
	var from := r.get_center() + tip * r.size / 2.0
	var half := tip.orthogonal().abs() * r.size / 2.0
	var edge := PackedVector2Array([r.get_center() - tip * r.size / 2.0 - half, from - half, from + tip * S.flag_tip, from + half,
			r.get_center() - tip * r.size / 2.0 + half])
	_flag = r
	draw_colored_polygon(edge, U.yellow)
	edge.append(edge[0])
	draw_polyline(edge, U.ink, 2.5, true)
	var x := _draw_ajar(r)
	for k in S.flag_words.size():
		draw_string(get_theme_font(&"font", &"Label"), Vector2(x, r.position.y + 26.0 + 21.0 * k), S.flag_words[k],
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, 19, U.ink)


## The door on the left of paper `r`; where the words beside it begin.
func _draw_ajar(r: Rect2) -> float:
	var picture := Rect2(r.position + Vector2(14.0, (r.size.y - S.door_drawn.y) / 2.0 - 2.0), S.door_drawn)
	draw_door(self, picture, AJAR)
	return picture.end.x + 12.0


## The door and what there is to gain, on paper `r`.
func _write_gain(r: Rect2) -> void:
	var x := _draw_ajar(r)
	draw_string(get_theme_font(&"font", &"Number"), Vector2(x, r.position.y + 24.0), S.gain, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 19, U.ink)
	draw_string(get_theme_font(&"font", &"Label"), Vector2(x, r.position.y + 44.0), S.gain_words, HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, 17, U.ink)


## The door of `office` stays shut, and says why.
func _draw_no(office: Node3D) -> void:
	var words := surprise.why_not(office)
	var door := BuildingBox.door_of(office)
	if words == "" or camera.is_position_behind(door):
		return
	var at := camera.unproject_position(door)
	var font := get_theme_font(&"font", &"Heading")
	var first := S.too_early_first if words == S.too_early else ""
	var body := get_theme_font(&"font", &"Label")
	var wide := maxf(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.no_font).x,
			body.get_string_size(first, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x)
	var room := Vector2(S.door_drawn.x + wide + 42.0, S.scrap.y + (8.0 if first else 0.0))
	var r := frame.inside(Rect2(at + Vector2(-room.x / 2.0, S.under_door), room), Vector2.INF)
	var man := frame.hanging.rect()
	if man.intersects(r):   # he hangs beside it, not over it
		r.position.x = man.end.x + 8.0 if man.end.x + 8.0 + r.size.x < size.x else man.position.x - 8.0 - r.size.x
	Ink.tie_under(self, Vector2(clampf(at.x, r.position.x + 20.0, r.end.x - 20.0), r.position.y), at)
	Ink.torn(self, r, U.tape_color)
	draw_door(self, Rect2(r.position + Vector2(14.0, (r.size.y - S.door_drawn.y) / 2.0), S.door_drawn), 0.0)
	var start := Vector2(r.position.x + S.door_drawn.x + 28.0, r.get_center().y + S.no_font * 0.35 - (11.0 if first else 0.0))
	draw_string(font, start, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.no_font, U.ink)
	draw_string(body, start + Vector2(0.0, 23.0), first, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, U.ink)


## Over the roof of `office`, or on the side away from its `door`: the door, the man, the glove and the signs of the others
## stay to be seen.
func _tag_at(office: Node3D, door: Vector2) -> Rect2:
	var box := marks.bounds_of(office)
	var keep := Rect2(door, Vector2.ZERO).grow(S.door_free)
	var gap := U.open_gap
	var left := Vector2(box.position.x - gap - S.tag_room.x, box.get_center().y - S.tag_room.y / 2.0)
	var right := Vector2(box.end.x + gap, left.y)
	var sides: Array[Vector2] = [Vector2(box.get_center().x - S.tag_room.x / 2.0, box.position.y - gap - S.tag_room.y)]
	sides.append_array([left, right] if door.x > box.get_center().x else [right, left])
	var others := frame.signs.taken()
	var free: Array[Rect2] = []
	for at in sides:
		var r := frame.inside(Rect2(at, S.tag_room), Vector2.INF)
		if not r.intersects(keep) and r.position.distance_to(at) < gap * 2.0:
			if not others.any(func(other: Rect2) -> bool: return other.intersects(r)):
				return r
			free.append(r)
	if not free.is_empty():
		return free[0]
	return frame.inside(Rect2(Vector2(door.x - S.tag_room.x / 2.0, door.y - S.door_free - gap - S.tag_room.y), S.tag_room), Vector2.INF)


func _draw_tag(office: Node3D, door: Vector2) -> void:
	var r := _tag_at(office, door)
	frame.open.draw_tip(self, r, office, U.yellow)
	Ink.paper(self, r, U.yellow)
	draw_rect(r, U.ink, false, 2.5)
	var at := r.position + Vector2(16.0, 32.0)
	draw_string(get_theme_font(&"font", &"Heading"), at, S.tag_title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 23, U.ink)
	for k in S.tag_words.size():
		draw_string(get_theme_font(&"font", &"Label"), at + Vector2(0.0, 24.0 * (k + 1)), S.tag_words[k], HORIZONTAL_ALIGNMENT_LEFT,
				-1.0, 17, U.ink)
