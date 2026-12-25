class_name AppealLabel
extends Control
## The label on the ribbon round the building City Hall wants back (Appeals): which block goes back, in
## how long and, for a free block, how far your homes are from their answer, on City Hall's pink; or on
## cream that the Rep at the door will answer. When his office closes before he can get in it is
## green and asks for nothing. Once your homes have answered a scrap of tape there
## says so for a while. It is the open paper beside the building (OpenPaper) while the hand is on nothing else, and one
## line on its roof otherwise. When the building is out of sight the pink one hangs at that edge of the
## screen, and a click on it flies there; else a click on it gives the answers.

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
		rig.show_place(who.global_position, false)


func _process(delta: float) -> void:
	_timer -= delta
	if appeals.clerk == null and appeals.parting == null and appeals.said_no < 0 and _blank or _timer > 0.0 and camera.global_transform == _seen:
		return
	_timer = S.refresh
	queue_redraw()


func _is_at(at: Vector2) -> bool:
	return appeals.clerk != null and ribbon.visible and not appeals.is_too_late() and _shown.has_point(at)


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
	var more := LINE if appeals.is_too_late() else _race_tall() if appeals.is_free() and _well().is_empty() else 0.0
	var wide := _face.get_string_size(_name(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + (POINT + 12.0) * 2.0
	return Vector2(maxf(A.label_size.x, wide), A.label_size.y + more)


## The bar and the lines under it.
func _race_tall() -> float:
	return A.race_height + (LINE if _coming() > 0 and appeals.points_missing() > 0 else 0.0)


## The pull of the people who are moving in.
func _coming() -> int:
	return maxi(roundi(appeals.economy.points_to_be - appeals.economy.points), 0)


## The block he wants back.
func _name() -> String:
	return appeals.districts.block_name(appeals.districts.block_of(appeals.districts.appealed)).to_upper()


## Where it lies: beside the building, or at the edge.
func _rect() -> Rect2:
	if is_far():
		return EdgeLabel.place(camera, frame, _size() + Vector2(S.edge_arrow * 3.0, 0.0), ribbon.knot())
	return frame.open.place(appeals.building(), _size())


## Another paper is open: one line says it.
func _is_folded() -> bool:
	return not is_far() and not frame.open.is_at(appeals.building())


func _clock(seconds := appeals.seconds_left()) -> String:
	var left := ceili(seconds)
	return "%d:%02d" % [floori(left / 60.0), left % 60]


func _draw_folded() -> void:
	var late := appeals.is_too_late()
	var words := (A.label_fold_closes if late else A.label_fold) % _clock()
	var knot := camera.unproject_position(ribbon.knot())
	var r := frame.posts.at(appeals.building(), RoofPosts.Rank.CLERK, frame.signs.heads.off_rings(frame.fold(words, knot)), knot)
	if frame.is_covered(r, appeals.building()) or answers.visible and answers.get_rect().intersects(r):
		return
	_shown = r
	frame.posts.hang(appeals.building(), RoofPosts.Rank.CLERK, r)
	DeskFrame.tie(self, r, frame.posts.foot_of(appeals.building(), RoofPosts.Rank.CLERK, knot))
	var hot := r.has_point(get_local_mouse_position())
	if late:
		Ink.paper(self, r, A.green, S.freedom_ink)
	else:
		r = Ink.button(self, r, S.yellow if hot else S.pink, hot, S.red)
	draw_string(_number, Vector2(r.position.x + 8.0, r.get_center().y + 6.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			S.fold_font, S.ink)


func _draw() -> void:
	_seen = camera.global_transform
	var is_over := appeals.clerk == null or not ribbon.visible
	_blank = is_over and appeals.said_no < 0   # "They said no." has to be taken down too
	_shown = Rect2()
	frame.posts.begin(RoofPosts.Rank.CLERK)
	if appeals.is_said():
		_draw_no(appeals.districts.buildings[appeals.said_no])
	if is_over:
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
	var middle := r.get_center().y
	var point := POINT if far else 0.0   # beside its house its tip points there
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
	if not far:
		frame.open.draw_tip(self, r, appeals.building(), S.god_paper if asleep else S.pink if well.is_empty() else A.green if late else A.cream)
	if far:
		EdgeLabel.draw_arrow(self, camera, Vector2(r.end.x - S.edge_arrow * 1.7, middle), ribbon.knot(), S.ink)
		r.size.x -= S.edge_arrow * 3.0
	var x := r.position.x + POINT + 12.0
	var y := middle - 4.0
	if well.is_empty():
		if appeals.is_free():
			y -= _race_tall() / 2.0
			var bar := Rect2(Vector2(x, y + LINE + 10.0), A.race_bar)
			Ink.bar(self, bar, appeals.race_share(), appeals.race_share(appeals.economy.points_to_be - appeals.economy.points),
					S.freedom)
			var under := bar.end.y + 18.0
			if _coming() > 0:
				Ink.bar(self, Rect2(x, under - 13.0, 18.0, 15.0), 0.0, 1.0, S.freedom)
				draw_string(_face, Vector2(x + 26.0, under), A.race_comes % _coming(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)
				under += LINE
			if appeals.points_missing() > 0:
				IconText.draw(self, Vector2(x, under), A.race_missing % appeals.points_missing(), _face, 16, S.ink)
		if asleep:
			_draw_time(Vector2(x, y), A.label_asleep, S.god_ink, yawns.seconds_left())
			draw_string(get_theme_font(&"font", &"Label"), Vector2(x, y + LINE), A.label_stops % _clock(),
					HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, S.ink)
			return
		draw_string(_face, Vector2(x, y), _name(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)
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


## "They said no." over the house the clerk was after.
func _draw_no(house: Node3D) -> void:
	var roof := house.global_position + Vector3.UP * BuildingBox.size_of(house).y / 2.0
	if EdgeLabel.is_out(camera, roof):
		return
	var at := camera.unproject_position(roof)
	var r := frame.inside(Rect2(at - Vector2(A.said_size.x / 2.0, A.label_string + A.said_size.y), A.said_size), at)
	for sign_ in frame.flags.cards_but(house):
		if sign_.intersects(r):
			r.position.y = sign_.position.y - r.size.y - 6.0
	if frame.is_covered(r, house):
		return
	Ink.tie_under(self, Vector2(at.x, r.end.y), at)
	Ink.paper(self, r, S.tape_color)
	var font := get_theme_font(&"font", &"Label")
	var wide := IconText.width(A.said_words, font, 20)
	IconText.draw(self, Vector2(r.get_center().x - wide / 2.0, r.get_center().y + 7.0), A.said_words, font, 20, S.ink)
