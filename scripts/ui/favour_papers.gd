class_name FavourPapers
extends Control
## What the man with the favour (Favour) says in the city: a kraft tag beside the hatch he looks out
## of, which like himself opens the headquarters on its cellar; and him, hanging from the hand and at his work.
## Meanwhile the city's other papers are out of sight but for where he can go (WayPapers): a click sends him on his
## way there; on the headquarters, a right click or Esc has him wait in the cellar again. While City Hall is at the
## door of the headquarters only his hat looks out.

## He was taken along.
signal opened

const S: UiSettings = preload("res://data/ui.tres")
const F: FavourSettings = preload("res://data/favour.tres")
const Sfx := preload("res://scripts/sfx.gd")
const BESIDE := Vector2(0.34, 0.12)    # of the tag from the top of his hat, in his heights
## The hole in the pavement, its front edge at the origin, drawn for a man so high.
const HOLE: PackedVector2Array = [Vector2(-58.0, -42.0), Vector2(58.0, -42.0), Vector2(72.0, 0.0), Vector2(-72.0, 0.0)]
const HATCH_FOR := 132.0
## His feet are so far down his picture, and he is so much of its height.
const FEET_IN_PICTURE := 0.93
const MAN_IN_PICTURE := 0.86
## Where the finger ends in the glove's picture, a little over the hat's crown.
const FINGERTIP := Vector2(0.455, 0.06)
const EDGE_STEPS := 8
const CLICK := 8.0                     # a right button that moved farther turned the camera

@export var favour: Favour
@export var districts: Districts
@export var economy: Economy
@export var man: CellarMan
@export var way: WayAhead
@export var hand: GodHand
@export var camera: Camera3D
@export var frame: DeskFrame
@export var editor: RoomEditor
@export var mission: MissionCard
@export var inspectors: Inspectors

var _quiet: QuietDesk
var _shown := Rect2()   # where the tag lies now
var _is_there := false  # can he be clicked in his hatch
var _right_at := Vector2.INF
var _clock := 0.0       # seconds since the hatch began to open
var _duck := 0.0        # 1 when only his hat is to be seen
var _mouse := Vector2.ZERO
var _sway := 0.0        # how far he hangs aside, in radians

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")


## A tag with its point to the left and a brass eyelet, for a click; with a dark edge under the hand.
static func draw_tag(on: CanvasItem, r: Rect2, color: Color, hot: bool) -> void:
	var shape := PackedVector2Array([Vector2(r.position.x, r.position.y + r.size.y * 0.5),
			Vector2(r.position.x + F.tag_point, r.position.y), Vector2(r.end.x, r.position.y), r.end,
			Vector2(r.position.x + F.tag_point, r.end.y)])
	on.draw_colored_polygon(Transform2D(0.0, Vector2(2.0, 4.0)) * shape, S.paper_shadow)
	on.draw_colored_polygon(shape, color)
	shape.append(shape[0])
	on.draw_polyline(shape, S.ink if hot else S.kraft_edge, 2.0 if hot else 1.5, true)
	on.draw_circle(Vector2(r.position.x + F.tag_point * 0.9, r.get_center().y), 4.0, S.kraft_edge, true, -1.0, true)


## The glove whose fingertip is at `at`, `turn` radians from pointing up, with a dark edge so that it can be
## seen on anything.
static func draw_glove(on: CanvasItem, at: Vector2, turn: float, high: float) -> void:
	var glove := F.glove.get_size() * high / F.glove.get_height()
	for k in EDGE_STEPS:
		on.draw_set_transform(at + Vector2.from_angle(TAU * k / EDGE_STEPS) * F.glove_edge, turn)
		on.draw_texture_rect(F.glove, Rect2(-glove * FINGERTIP, glove), false, Color(0.0, 0.0, 0.0, 0.5))
	on.draw_set_transform(at, turn)
	on.draw_texture_rect(F.glove, Rect2(-glove * FINGERTIP, glove), false)
	on.draw_set_transform(Vector2.ZERO)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.papers.append(func(at: Vector2) -> Node3D: return man if _is_on_him(at) else null)
	hand.carried_to.connect(_on_carried_to)
	mission.cellar_asked.connect(editor.open_cellar)
	mission.gift_asked.connect(func() -> void: editor.open(districts.buildings[districts.gift]))
	favour.changed.connect(_on_changed)
	favour.came.connect(func() -> void: _clock = 0.0)
	_quiet = QuietDesk.new(get_parent() as Control)
	set_process(false)


## Does he hang from the hand, or work: then nothing else is on the desk.
func is_open() -> bool:
	return favour.is_out()


## Where his words lie while he waits in his hatch.
func tag() -> Rect2:
	return _shown if favour.is_waiting() else Rect2()


func put_away() -> void:
	favour.put_back()


func _on_changed() -> void:
	var out := favour.is_out()
	_clock = F.rises_from + F.rises   # unless he is only coming now
	if out:
		_quiet.hush([self, frame.way, frame.way.marks], F.hushes)
	else:
		_quiet.speak(F.hushes)
	set_process(out or favour.is_waiting())
	z_index = 0 if out else -1   # in his hatch he is under everything else that is said there
	queue_redraw()
	if favour.state != Favour.State.CARRIED:
		return
	opened.emit()
	var offices := favour.offices()
	if offices.all(func(office: Node3D) -> bool: return EdgeLabel.is_out(camera, office.global_position)):
		var home := districts.start_building().global_position
		offices.sort_custom(func(a: Node3D, b: Node3D) -> bool:
			return a.global_position.distance_squared_to(home) < b.global_position.distance_squared_to(home))
		hand.rig.show_place(offices[0].global_position, false, offices[0])


func _process(delta: float) -> void:
	_clock += delta
	var mouse := get_local_mouse_position()
	var back := clampf((_mouse.x - mouse.x) / maxf(delta, 0.001) * F.sway, -F.sway_most, F.sway_most)
	_sway = lerpf(_sway, back, 1.0 - exp(-8.0 * delta))
	_mouse = mouse
	_duck = move_toward(_duck, 1.0 if _hides() else 0.0, delta / F.ducks)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if favour.state != Favour.State.CARRIED:
		return
	if event.is_action_pressed(&"ui_cancel"):
		favour.put_back()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			_right_at = event.position
		elif event.position.distance_to(_right_at) < CLICK:
			favour.put_back()


func _on_carried_to(_building: Node3D) -> void:
	if favour.state != Favour.State.CARRIED:
		return
	if not favour.do_at(way.to):
		favour.put_back()   # over the headquarters: he waits downstairs


## Are several of City Hall's men about: then he only looks out, and speaks to the hand on him.
func _is_busy() -> bool:
	var awake := 0
	for man_out in inspectors.out:
		awake += int(not man_out.is_asleep)
	return awake > 1


## Is an inspector at the headquarters' door, or nearly.
func _hides() -> bool:
	var home := districts.start_building()
	return favour.is_waiting() and inspectors.out.any(func(i: Inspector) -> bool:
		return i.building == home and (i.arrived or i.global_position.distance_to(man.global_position) < F.ducks_from))


## Is screen point `at` on him looking out of the hatch, or on his tag.
func _is_on_him(at: Vector2) -> bool:
	if not favour.is_waiting() or not _is_there:
		return false
	var foot := camera.unproject_position(man.global_position)
	var tall := _tall()
	return _shown.has_point(at) or Rect2(foot - Vector2(tall * 0.55, tall * 0.8), Vector2(tall * 1.1, tall * 0.8)).has_point(at)


## How high he is drawn: as if he were larger than life, and never a speck.
func _tall() -> float:
	var foot := man.global_position
	return clampf(camera.unproject_position(foot + camera.global_basis.y * F.man_metres).distance_to(
			camera.unproject_position(foot)), F.man_least, F.man_most)


func _draw() -> void:
	_shown = Rect2()
	_is_there = false
	if not economy.in_city or not (favour.is_waiting() or favour.is_out()):
		return
	if favour.state == Favour.State.CARRIED:
		_draw_hanging()
		return
	if EdgeLabel.is_out(camera, man.global_position):
		return
	var foot := camera.unproject_position(man.global_position)
	var tall := _tall()
	if favour.state == Favour.State.WORKING:
		if man.is_walking():
			_draw_man(Vector2(0.0, -absf(sin(_clock * F.steps)) * tall * 0.06), tall, INF, Transform2D(sin(_clock * F.steps) * 0.06, foot))
			return
		_draw_man(Vector2(0.0, 0.0), tall, INF, Transform2D(0.0, foot))
		_write(_deed(favour.office), 1, S.yellow, foot + Vector2(0.0, -tall), tall)
	elif not frame.is_taken() and not frame.is_covered(Rect2(foot - Vector2.ONE * tall / 2.0, Vector2.ONE * tall),
			districts.start_building()):
		_draw_hatch(foot, tall)
		if _duck <= 0.0:
			_is_there = true
			if not _is_busy() or _is_on_him(get_local_mouse_position()):
				_write(F.hatch_words, F.hatch_words.size(), S.envelope_paper.lightened(0.18), foot + Vector2(0.0, -tall * 0.75), tall)


## By his hat from the glove's finger.
func _draw_hanging() -> void:
	var at := get_local_mouse_position()
	_draw_man(Vector2(0.0, F.man_least), F.man_least, INF, Transform2D(_sway, at))
	draw_glove(self, at, PI * 0.96, F.glove_high)


func _deed(office: Node3D) -> Array:
	return [districts.key_name(districts.index_of(office))] + F.deed_words


## The hatch with its front edge at `foot`, its doors falling open, and he in it down to the chest.
func _draw_hatch(foot: Vector2, tall: float) -> void:
	var u := tall / HATCH_FOR
	var turn := smoothstep(F.opens_from, F.opens_from + F.opens, _clock) ** 2.0 * F.falls_back
	draw_set_transform(foot, 0.0, Vector2.ONE * u)
	draw_colored_polygon(HOLE, F.dark)
	draw_polyline(HOLE, S.ink, 2.5, true)
	draw_set_transform(Vector2.ZERO)
	var up := smoothstep(F.rises_from, F.rises_from + F.rises, _clock)
	_draw_man(Vector2(0.0, lerpf(1.02, lerpf(0.25, F.ducks_to, _duck), up) * tall), tall, 0.0, Transform2D(0.0, foot))
	draw_set_transform(foot, 0.0, Vector2.ONE * u)
	for side: float in [-1.0, 1.0]:
		var hinge := [Vector2(HOLE[0].x * side, HOLE[0].y), Vector2(HOLE[3].x * side, 0.0)]
		var swing := Vector2(-side * cos(turn), -sin(turn) * 0.8) * lerpf(1.0, 0.72, turn / F.falls_back)
		var door := PackedVector2Array([hinge[0], hinge[1], hinge[1] + swing * absf(HOLE[3].x), hinge[0] + swing * absf(HOLE[0].x)])
		draw_colored_polygon(door, F.wood)
		door.append(door[0])
		draw_polyline(door, S.ink, 2.5, true)
	draw_line(HOLE[3], HOLE[2], S.ink, 4.0)
	draw_set_transform(Vector2.ZERO)


## He with his feet at `feet`, `tall` pixels high, nothing of him below `floor_at`; all of it in `place`.
func _draw_man(feet: Vector2, tall: float, floor_at: float, place: Transform2D) -> void:
	var picture := F.man_stands
	var whole := picture.get_size()
	var drawn := whole * tall / (whole.y * MAN_IN_PICTURE)
	var r := Rect2(feet - Vector2(drawn.x / 2.0, drawn.y * FEET_IN_PICTURE), drawn)
	var share := clampf((floor_at - r.position.y) / r.size.y, 0.0, 1.0)
	if share <= 0.0:
		return
	draw_set_transform_matrix(place)
	draw_texture_rect_region(picture, Rect2(r.position, r.size * Vector2(1.0, share)),
			Rect2(Vector2.ZERO, whole * Vector2(1.0, share)))
	draw_set_transform(Vector2.ZERO)


## The tag beside him, whose hat is at `hat` and who is `tall` high: `lines`, the first `loud` of them in marker.
func _write(lines: Array, loud: int, color: Color, hat: Vector2, tall: float) -> void:
	var beside := BESIDE * tall * (Vector2(2.4, 1.0) if favour.is_waiting() else Vector2.ONE)   # past the hatch's door
	var room := _size_of(lines, loud)
	_shown = frame.inside(Rect2(hat + beside, room), Vector2.INF)
	if frame.is_on_man(_shown):   # on his other side
		var there := frame.inside(Rect2(hat + Vector2(-beside.x - room.x, beside.y), room), Vector2.INF)
		if not frame.is_on_man(there):
			_shown = there
	_fill_tag(_shown, lines, loud, color, favour.is_waiting() and _is_on_him(get_local_mouse_position()))


func _size_of(lines: Array, loud: int) -> Vector2:
	var wide := 0.0
	for k in lines.size():
		wide = maxf(wide, _face(k < loud).get_string_size(lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, _size(k < loud)).x)
	return Vector2(wide + F.tag_point + F.tag_pad * 2.0, F.tag_line * lines.size() + 18.0)


func _fill_tag(r: Rect2, lines: Array, loud: int, color: Color, hot: bool) -> void:
	draw_tag(self, r, color, hot)
	for k in lines.size():
		draw_string(_face(k < loud), r.position + Vector2(F.tag_point + F.tag_pad, 28.0 + F.tag_line * k), lines[k],
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, _size(k < loud), S.ink)


func _face(loud: bool) -> Font:
	return _head if loud else _body


func _size(loud: bool) -> int:
	return F.tag_title if loud else F.tag_text
