class_name TapeScraps
extends Control
## City Hall's tape on a room of yours as the screen shows it: over the roof waves the loose
## end, and on it hangs a white scrap with the glove, the room and what it doesn't bring. The
## scrap, the end and the strips on the wall (RoomTape) are one handle (`GodHand.ends`): one pull or a
## click and all of it comes off in the hand, and flutters away when that lets go.

const S: UiSettings = preload("res://data/ui.tres")
const LINE := 21.0
const HAND := "{hand}%s"   # folded

## Strips that are off the wall, in the hand or falling.
class Loose:
	var at: Vector2
	var speed := Vector2.ZERO
	var turn := 0.0
	var age := -1.0   # below 0 in the hand

@export var tapes: Tapes
@export var camera: Camera3D
@export var hand: GodHand
@export var frame: DeskFrame

var _shown: Dictionary[RoomTape, Rect2] = {}   # where their scraps hang
var _loose: Array[Loose] = []
var _blank := true
var _rest := 0.0   # seconds the house's own tag still stays away
var _time := 0.0

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.ends.append(_tape_at)
	hand.papers.append(func(at: Vector2) -> Node3D:
		var tape := _scrap_at(at)
		return tape.building if tape else null)
	hand.end_pulled.connect(_on_pulled)
	hand.end_let_go.connect(func() -> void:
		for strips in _loose:
			if strips.age < 0.0:
				strips.age = 0.0
				strips.speed = Vector2(S.tape_drift, 0.0))


## The hand is at a tape, or was a moment ago: what else its house has to say can wait.
func is_at_hand() -> bool:
	return _rest > 0.0


func _process(delta: float) -> void:
	_rest -= delta
	if tapes.on.is_empty() and _loose.is_empty() and _blank:
		return
	_time += delta
	for k in range(_loose.size() - 1, -1, -1):
		_move(_loose[k], delta)
		if _loose[k].age > S.fall_seconds:
			_loose.remove_at(k)
	var under := _tape_at(get_local_mouse_position())
	for tape: RoomTape in tapes.on.values():
		tape.hot = tape == under
	if under or not _loose.is_empty():
		_rest = S.tape_rest
	queue_redraw()


## In the hand it trails a little; let go, it sways down like a leaf.
func _move(strips: Loose, delta: float) -> void:
	if strips.age < 0.0:
		var goal := get_local_mouse_position()
		strips.turn = lerpf(strips.turn, clampf((goal.x - strips.at.x) * 0.02, -0.8, 0.8), 1.0 - exp(-10.0 * delta))
		strips.at = strips.at.lerp(goal, 1.0 - exp(-18.0 * delta))
		return
	strips.age += delta
	strips.speed.y = minf(strips.speed.y + S.fall_speed_up * 0.4 * delta, S.tape_falls)
	strips.at += Vector2(sin(strips.age * 6.0) * S.tape_drift, strips.speed.y) * delta
	strips.turn += cos(strips.age * 6.0) * 2.0 * delta


func _draw() -> void:
	_blank = tapes.on.is_empty() and _loose.is_empty()
	_shown.clear()
	for tape: RoomTape in tapes.on.values():
		var edge := tape.roof_edge()
		if not EdgeLabel.is_out(camera, edge) and not frame.is_quiet(tape.building):
			_place_scrap(tape, camera.unproject_position(edge))
	if not frame.is_open():   # every tape lies behind every scrap
		for tape in _shown:
			_draw_end(tape, _shown[tape])
	for tape in _shown:
		_draw_scrap(tape, _shown[tape])
	for strips in _loose:
		var clear := clampf((1.0 - strips.age / S.fall_seconds) * 3.0, 0.0, 1.0)
		var half := S.tape_loose / 2.0
		modulate.a = clear if _loose.size() == 1 and _shown.is_empty() else 1.0
		TapePrint.loose(self, _wave(strips.at, strips.at + Vector2(half.x * 1.6, half.y * 1.4).rotated(strips.turn), S.tape_loose_wide),
				S.tape_loose_wide * 0.8)
		TapePrint.strip(self, -half, half, S.tape_loose_wide, strips.at, strips.turn)
		TapePrint.strip(self, Vector2(-half.x, half.y), Vector2(half.x, -half.y), S.tape_loose_wide, strips.at, strips.turn)
	if _loose.is_empty():
		modulate.a = 1.0


## Its scrap says it all only while that house has the open paper.
func _is_folded(tape: RoomTape) -> bool:
	return not frame.open.is_at(tape.building)


## Where the scrap of `tape` hangs, its house's roof being at `roof`; beside those that hang there already.
func _place_scrap(tape: RoomTape, roof: Vector2) -> void:
	var loss := Tapes.loss_of(tape.piece)
	if _is_folded(tape):
		_hang(tape, frame.fold(HAND % loss, roof))
		return
	var wide := maxf(_head.get_string_size(tape.piece.kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.tape_name_font).x,
			_number.get_string_size(S.tape_shut, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.fold_font).x
			+ IconText.width(loss, _number, S.fold_font)) + S.tape_hand + 34.0
	var side := -1.0 if roof.x > size.x / 2.0 else 1.0
	var r := Rect2(roof + Vector2(S.tape_aside * side - wide / 2.0, -S.tape_up - S.tape_tall), Vector2(wide, S.tape_tall))
	for other: Rect2 in _shown.values():
		if other.grow(S.tape_between).intersects(r):
			r.position.x = other.end.x + S.tape_between if r.get_center().x > other.get_center().x \
					else other.position.x - S.tape_between - wide
	_hang(tape, frame.inside(r, roof))


func _hang(tape: RoomTape, r: Rect2) -> void:
	if not frame.is_covered(r, tape.building):
		_shown[tape] = r


## The end that waves from the roof to the scrap at `r`.
func _draw_end(tape: RoomTape, r: Rect2) -> void:
	var roof := camera.unproject_position(tape.roof_edge())
	var thick := clampf(_width_at(tape), S.tape_thin, S.tape_thick)
	var far := Vector2(r.end.x if r.get_center().x > roof.x else r.position.x, r.get_center().y)
	far.x += signf(far.x - r.get_center().x) * thick * 0.8
	TapePrint.loose(self, _wave(roof, far, thick), thick)


func _draw_scrap(tape: RoomTape, r: Rect2) -> void:
	var loss := Tapes.loss_of(tape.piece)
	if _is_folded(tape):
		DeskFrame.draw_fold(self, r, HAND % loss, camera.unproject_position(tape.roof_edge()), tape.hot, true)
		return
	if tape.hot:
		draw_rect(r.grow(4.0), S.yellow)
	r = Ink.button(self, r, S.yellow if tape.hot else S.note_paper, tape.hot)
	draw_texture_rect(S.icon(UiIcon.Kind.HAND), Rect2(r.position + Vector2(10.0, (r.size.y - S.tape_hand) / 2.0),
			Vector2.ONE * S.tape_hand), false)
	var at := r.position + Vector2(S.tape_hand + 20.0, 27.0)
	draw_string(_head, at, tape.piece.kind.title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.tape_name_font, S.ink)
	at.y += LINE
	draw_string(_number, at, S.tape_shut, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.fold_font, S.ink)
	at.x += _number.get_string_size(S.tape_shut, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.fold_font).x
	IconText.draw(self, at, loss, _number, S.fold_font, S.red)


## A line that waves from `from` to `to`: more in its middle than at its ends.
func _wave(from: Vector2, to: Vector2, thick: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := (to - from).orthogonal().normalized()
	for k in S.tape_points + 1:
		var far := float(k) / S.tape_points
		var up := Vector2(from.x, lerpf(from.y, to.y, 0.5)).lerp(Vector2(from.x, to.y), 0.5)   # it leaves the wall upward
		var at := from.lerp(up, far).lerp(up.lerp(to, far), far)
		out.append(at + side * sin(far * 7.0 - _time * S.tape_wave_speed) * sin(far * PI) * thick * S.tape_wave)
	return out


## How wide the tape on the wall looks from here, in pixels.
func _width_at(tape: RoomTape) -> float:
	var edge := tape.roof_edge()
	return camera.unproject_position(edge).distance_to(
			camera.unproject_position(edge + camera.global_basis.y * RoomTape.I.tape_width))


## The tape whose scrap is at `at`, or null.
func _scrap_at(at: Vector2) -> RoomTape:
	for tape: RoomTape in tapes.on.values():
		if _shown.has(tape) and _shown[tape].has_point(at):
			return tape
	return null


## The tape that is at `at` on the screen with any part of it, or null.
func _tape_at(at: Vector2) -> RoomTape:
	var scrap := _scrap_at(at)
	if scrap or get_viewport().gui_get_hovered_control() != null:
		return scrap
	for tape: RoomTape in tapes.on.values():
		var edge := tape.roof_edge()
		if EdgeLabel.is_out(camera, edge):
			continue
		var near := maxf(_width_at(tape) / 2.0, S.tape_near)
		if _shown.has(tape) and not frame.is_open():
			var end := _shown[tape].get_center()
			if Geometry2D.get_closest_point_to_segment(at, camera.unproject_position(edge), end).distance_to(at) < near:
				return tape
		if tape.is_seen_from(camera.global_position) and _is_on_wall(tape, at, near):
			return tape
	return null


func _is_on_wall(tape: RoomTape, at: Vector2, near: float) -> bool:
	var ends := tape.lines()
	for k in range(0, ends.size(), 2):
		if EdgeLabel.is_out(camera, ends[k]) and EdgeLabel.is_out(camera, ends[k + 1]):
			continue
		var close := Geometry2D.get_closest_point_to_segment(at, camera.unproject_position(ends[k]),
				camera.unproject_position(ends[k + 1]))
		if close.distance_to(at) < near:
			return hand.pointed_part == null or BuildingBox.building_of(hand.pointed_part) == tape.building
	return false


func _on_pulled(what: Node3D) -> void:
	var tape := what as RoomTape
	if tape and tapes.pull(tapes.districts.index_of(tape.building)):
		var strips := Loose.new()
		strips.at = get_local_mouse_position()
		_loose.append(strips)
