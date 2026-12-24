class_name AppealLabel
extends Control
## The label on the ribbon round the building City Hall wants back (Appeals): in how long it has
## it and, for a free block, how far your homes are from their answer, on City Hall's pink; or on
## cream that the Rep at the door will answer. When his office closes before he can get in it is
## green and asks for nothing. Once your homes have answered a scrap of tape there
## says so for a while. And when City Hall gives up before he is there, he says that himself. When the building is out of sight the pink one hangs at that edge of the
## screen, and a click on it flies there; else a click on it, or on the ring over that block's
## office, gives the answers.

const S: UiSettings = preload("res://data/ui.tres")
const A: AppealSettings = preload("res://data/appeals.tres")
const LINE := 21.0
const POINT := 14.0   # its pointed end

@export var appeals: Appeals
@export var ribbon: AppealRibbon
@export var camera: Camera3D
@export var hand: GodHand
@export var frame: DeskFrame
@export var answers: AppealAnswers
@export var rings: BlockMarks
@export var yawns: Yawns

var _timer := 0.0
var _seen := Transform3D()
var _blank := true
var _shown := Rect2()   # where it hangs; empty while something else lies there

@onready var _face: Font = get_theme_font(&"font", &"FormHeader")
@onready var _number: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.papers.append(func(at: Vector2) -> Node3D:
		return appeals.building() if _is_at(at) else null)
	appeals.gave_up.connect(_on_gave_up)
	hand.shields.append(func(at: Vector2) -> bool: return _shown.has_point(at))


## City Hall gave up: look at him, unless he is far.
func _on_gave_up(who: Clerk) -> void:
	var rig := hand.rig
	if EdgeLabel.is_out(camera, who.global_position) \
			and rig.target_pivot.distance_to(who.global_position) < A.never_far:
		rig.fly_to(who.global_position, false)


func _process(delta: float) -> void:
	_timer -= delta
	if appeals.clerk == null and appeals.parting == null and appeals.said_no < 0 and _blank or _timer > 0.0 and camera.global_transform == _seen:
		return
	_timer = S.refresh
	queue_redraw()


func _is_at(at: Vector2) -> bool:
	if appeals.clerk == null or not ribbon.visible or appeals.is_too_late():
		return false
	return _shown.has_point(at) \
			or not is_far() and rings.is_ring_at(appeals.districts.block_of(appeals.districts.appealed), camera, at)


## Where it hangs on the screen; empty when it doesn't.
func rect() -> Rect2:
	return _shown


## Does it hang at the edge: the building he is after is out of sight, and nobody answers yet.
func is_far() -> bool:
	return appeals.clerk != null and ribbon.visible and _well().is_empty() and EdgeLabel.is_out(camera, ribbon.knot())


## What it says when somebody will answer; nothing while nobody does.
func _well() -> Array[String]:
	if appeals.is_too_late():
		return A.label_closes
	return A.label_rep if appeals.has_rep() else ([] as Array[String])


## Taller while your homes can answer: their bar and what is missing.
func _size() -> Vector2:
	var more := LINE if appeals.is_too_late() else A.race_height if appeals.is_free() and _well().is_empty() else 0.0
	return A.label_size + Vector2(0.0, more)


## Where it hangs: up beside the knot, or at the edge.
func _rect() -> Rect2:
	if is_far():
		return EdgeLabel.place(camera, frame, _size() + Vector2(S.edge_arrow * 3.0, 0.0), ribbon.knot())
	var knot := camera.unproject_position(ribbon.knot())
	var r := Rect2(knot - Vector2(_size().x * 0.75, A.label_string + _size().y), _size())
	return frame.inside(r, knot)


## No room for all of it between the strip and the knot: one line says it.
func _is_folded() -> bool:
	return not is_far() and (_well().is_empty() or appeals.is_too_late()) \
			and camera.unproject_position(ribbon.knot()).y - A.label_string - _size().y < frame.top_over(_rect())


func _clock(seconds := appeals.seconds_left()) -> String:
	var left := ceili(seconds)
	return "%d:%02d" % [floori(left / 60.0), left % 60]


func _draw_folded() -> void:
	var late := appeals.is_too_late()
	var words := (A.label_fold_closes if late else A.label_fold) % _clock()
	if not late and appeals.is_free() and appeals.points_missing() > 0:
		words += A.fold_missing % appeals.points_missing()
	var knot := camera.unproject_position(ribbon.knot())
	var r := frame.fold(words, knot)
	if frame.is_covered(r, appeals.building()) or answers.visible and answers.get_rect().intersects(r):
		return
	_shown = r
	DeskFrame.tie(self, r, knot)
	Ink.paper(self, r, A.green if late else S.yellow if r.has_point(get_local_mouse_position()) else S.pink,
			S.freedom_ink if late else Color(S.red, 0.5))
	draw_string(_number, Vector2(r.position.x + 8.0, r.get_center().y + 6.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			S.fold_font, S.ink)


func _draw() -> void:
	_seen = camera.global_transform
	_blank = appeals.clerk == null or not ribbon.visible
	_shown = Rect2()
	if is_instance_valid(appeals.parting):
		_draw_never_mind(appeals.parting.global_position + Vector3.UP * S.speech_lift)
	if appeals.said_no >= 0:
		_draw_no(appeals.districts.buildings[appeals.said_no])
	if _blank:
		return
	var far := is_far()
	var well := _well()
	if not far and EdgeLabel.is_out(camera, ribbon.knot()):   # it asks for nothing
		return
	if _is_folded():
		_draw_folded()
		return
	var r := _rect()
	if not far and (frame.is_covered(r, appeals.building()) or answers.visible and answers.get_rect().intersects(r)):
		return
	_shown = r
	if not far:
		draw_line(r.get_center() + Vector2(r.size.x * 0.3, 0.0), camera.unproject_position(ribbon.knot()), S.string_color, 2.0, true)
	var middle := r.get_center().y
	var point := POINT if well.is_empty() else 0.0   # that one asks for no click
	var shape := PackedVector2Array([Vector2(r.position.x, middle), Vector2(r.position.x + point, r.position.y),
			Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x + point, r.end.y)])
	var late := appeals.is_too_late()
	if not late and r.has_point(get_local_mouse_position()):
		draw_rect(r.grow(4.0), S.yellow)
	draw_colored_polygon(Transform2D(0.0, Vector2(2.0, 4.0)) * shape, S.paper_shadow)
	var asleep := appeals.clerk.is_asleep
	draw_colored_polygon(shape, S.god_paper if asleep else S.pink if well.is_empty() else A.green if late else A.cream)
	shape.append(shape[0])
	draw_polyline(shape, Color(S.red, 0.5) if well.is_empty() else S.muted, 1.5, true)
	if far:
		EdgeLabel.draw_arrow(self, camera, Vector2(r.end.x - S.edge_arrow * 1.7, middle), ribbon.knot(), S.ink)
		r.size.x -= S.edge_arrow * 3.0
	var x := r.position.x + POINT + 12.0
	var y := middle - 4.0
	if well.is_empty():
		if appeals.is_free():
			y -= A.race_height / 2.0
			var bar := Rect2(Vector2(x, y + LINE + 10.0), A.race_bar)
			Ink.bar(self, bar, appeals.race_share(), appeals.race_share(appeals.economy.points_to_be - appeals.economy.points),
					S.freedom)
			var missing := appeals.points_missing()
			IconText.draw(self, Vector2(x, bar.end.y + 18.0), A.race_missing % missing if missing > 0 else A.race_moving,
					_face, 16, S.ink)
		if asleep:
			_draw_time(Vector2(x, y), A.label_asleep, S.god_ink, yawns.seconds_left())
			draw_string(get_theme_font(&"font", &"Label"), Vector2(x, y + LINE), A.label_stops % _clock(),
					HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, S.ink)
			return
		draw_string(_face, Vector2(x, y), A.label_takes, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)
		_draw_time(Vector2(x, y + LINE), A.label_back, S.red)
		return
	if late:
		y -= LINE / 2.0
		_draw_time(Vector2(x, y + LINE), A.label_closes[1], S.freedom_ink)
		draw_string(_face, Vector2(x, y), A.label_closes[0], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)
		draw_string(get_theme_font(&"font", &"Label"), Vector2(x, y + LINE * 2.0), A.label_late, HORIZONTAL_ALIGNMENT_LEFT,
				-1.0, 17, S.ink)
		return
	for k in well.size():
		draw_string(_face, Vector2(x, y + LINE * k), well[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)


## `words` and after them the time that is left.
func _draw_time(at: Vector2, words: String, color: Color, seconds := appeals.seconds_left()) -> void:
	draw_string(_face, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)
	var wide := _face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x
	draw_string(_number, at + Vector2(wide + 2.0, 1.0), _clock(seconds), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, color)


## What he says over his `head` when there is no office any more.
func _draw_never_mind(head: Vector3) -> void:
	if EdgeLabel.is_out(camera, head):
		return
	var at := camera.unproject_position(head)
	var room := Vector2(A.label_size.x, LINE * A.never_mind.size() + 16.0)
	var r := frame.inside(Rect2(at - Vector2(room.x / 2.0, A.label_string + room.y), room), at)
	draw_line(Vector2(at.x, r.end.y), at - Vector2(0.0, A.never_above), S.string_color, 2.0, true)
	Ink.paper(self, r, A.green, S.freedom_ink)
	for k in A.never_mind.size():
		draw_string(get_theme_font(&"font", &"Label"), r.position + Vector2(12.0, 8.0 + LINE * (k + 0.78)), A.never_mind[k],
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, S.ink)


## "They said no." over the house the clerk was after.
func _draw_no(house: Node3D) -> void:
	var roof := house.global_position + Vector3.UP * BuildingBox.size_of(house).y / 2.0
	if EdgeLabel.is_out(camera, roof):
		return
	var at := camera.unproject_position(roof)
	var r := frame.inside(Rect2(at - Vector2(A.said_size.x / 2.0, A.label_string + A.said_size.y), A.said_size), at)
	if frame.is_covered(r, house):
		return
	Ink.tie(self, Vector2(at.x, r.end.y), at)
	draw_rect(Rect2(r.position + Vector2(2.0, 3.0), r.size), S.paper_shadow)
	draw_rect(r, S.tape_color)
	var font := get_theme_font(&"font", &"Label")
	var wide := IconText.width(A.said_words, font, 20)
	IconText.draw(self, Vector2(r.get_center().x - wide / 2.0, r.get_center().y + 7.0), A.said_words, font, 20, S.ink)
