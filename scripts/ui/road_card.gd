class_name RoadCard
extends Control
## The loading card between two districts: a road from the board of the one to the red board of the other, and on it
## the house on the hands of its people. How far they are is how much is loaded; there is no other word. When they travel
## light the Secretary walks there alone with a potted plant.

const S: AlongSettings = preload("res://data/along.tres")
const U: UiSettings = preload("res://data/ui.tres")
const BuildingVisual := preload("res://scripts/building_visual.gd")
const POINTS := 48

## How much is loaded, 0 to 1; they walk there at their own pace.
var share := 0.0

var _is := 0.0
var _clock := 0.0
var _what: Carried
var _from := ""
var _to := ""

@onready var _type: Font = get_theme_font(&"font", &"Label")
@onready var _marker: Font = get_theme_font(&"font", &"Heading")


func _init(what: Carried, to: StageProfile) -> void:
	_what = what
	_from = StageProfile.of(what.from).board
	_to = to.board
	size = S.road_card
	pivot_offset = size / 2.0
	rotation_degrees = S.road_tilt


func is_there() -> bool:
	return _is >= 1.0


func _process(delta: float) -> void:
	_clock += delta
	_is = move_toward(_is, share, minf(delta, 0.05) / S.road_seconds)
	queue_redraw()


func _road(at: float) -> Vector2:
	return Vector2(lerpf(130.0, size.x - 130.0, at), size.y - 56.0 + sin(at * TAU * 1.5 + 2.6) * 13.0)


func _draw() -> void:
	for k in 4:
		draw_rect(Rect2(Vector2(4.0, 6.0 + 4.0 * k), size), Color(0.0, 0.0, 0.0, 0.1))
	draw_rect(Rect2(Vector2.ZERO, size), U.note_paper.lightened(0.6))
	_draw_board(Vector2(92.0, 98.0), _from, S.road_from)
	_draw_board(Vector2(size.x - 92.0, 98.0), _to, S.road_to)
	var way := PackedVector2Array()
	for k in POINTS + 1:
		way.append(_road(float(k) / POINTS))
	draw_polyline(way, S.road_color, 32.0, true)
	for end: Vector2 in [way[0], way[POINTS]]:
		draw_circle(end, 16.0, S.road_color, true, -1.0, true)
	for k in range(1, POINTS, 2):
		draw_line(way[k].lerp(way[k + 1], 0.0), way[k].lerp(way[k + 1], 0.75), S.road_line, 3.0, true)
	var at := _road(lerpf(0.09, 0.91, _is))
	if _what.house.is_empty():
		_draw_one(at, 74.0, S.secretary_color, 0, false, true)
		_draw_plant(at + Vector2(24.0, -40.0))
		return
	_draw_house(at)


func _draw_board(at: Vector2, words: String, color: Color) -> void:
	draw_rect(Rect2(at.x - 4.0, at.y, 8.0, 112.0), Color("5e4022"))
	var lines := words.split("\n")
	var r := Rect2(at - Vector2(70.0, 26.0), Vector2(140.0, 52.0))
	draw_rect(r, color)
	draw_rect(r, U.ink, false, 3.0)
	for k in lines.size():
		draw_string(_type, Vector2(r.position.x, at.y + (k - lines.size() / 2.0 + 0.78) * 20.0), lines[k], HORIZONTAL_ALIGNMENT_CENTER,
				r.size.x, 17, Color.WHITE)


## Somebody on the road with the feet at `foot`, number `n`.
func _draw_one(foot: Vector2, tall: float, color: Color, n: int, carries: bool, bun := false) -> void:
	var in_step := _what.how == Carried.How.CONTROL
	var hop := absf(sin(_clock * S.steps * PI + (0.0 if in_step else n * 1.7))) * 5.0 * float(not is_there())
	foot.y -= hop
	var wide := tall * 0.34
	if carries:
		for side: float in [-1.0, 1.0]:
			draw_line(foot + Vector2(side * wide * 0.5, -tall * 0.55), foot + Vector2(side * wide * 0.75, -tall * 1.05), color, 6.0, true)
	draw_rect(Rect2(foot - Vector2(wide / 2.0, tall * 0.62), Vector2(wide, tall * 0.62)), color)
	draw_rect(Rect2(foot - Vector2(wide / 2.0, tall * 0.62), Vector2(wide, tall * 0.62)), U.ink, false, 1.5)
	var head := foot - Vector2(0.0, tall * 0.78)
	if bun:
		draw_circle(head - Vector2(0.0, tall * 0.23), tall * 0.08, Color("6b3f22"), true, -1.0, true)
	draw_circle(head, tall * 0.19, U.ink, true, -1.0, true)
	draw_circle(head, tall * 0.17, Neighbour.S.asker_skin, true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		draw_circle(head + Vector2(side * tall * 0.07, -1.0), 2.0, U.ink, true, -1.0, true)


func _draw_plant(foot: Vector2) -> void:
	for lean: float in [-0.5, 0.0, 0.5]:
		draw_line(foot, foot + Vector2(sin(lean) * 26.0, -cos(lean) * 26.0), Color("4d9a54"), 7.0, true)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-10, -4), foot + Vector2(10, -4), foot + Vector2(7, 14), foot + Vector2(-7, 14)]), Color("c4683c"))


## As many windows as it has places, in the colours of the old street.
func _draw_house(at: Vector2) -> void:
	var in_step := _what.how == Carried.How.CONTROL
	var floors: int = (_what.house.layout.stairs as PackedInt32Array).size()
	var columns: int = _what.house.layout.columns
	var body := Vector2(clampf(columns * 24.0, 90.0, 190.0), clampf(floors * 25.0, 70.0, 150.0))
	var row := 5
	if not in_step:
		_draw_one(at + Vector2(-body.x / 2.0 - 34.0, 0.0), 38.0, S.colors[6], 7, true)
		var sofa := Rect2(at + Vector2(-body.x / 2.0 - 60.0, -62.0), Vector2(52.0, 14.0))
		draw_rect(sofa, Color("d9788c"))
		draw_rect(Rect2(sofa.position - Vector2(0.0, 11.0), Vector2(52.0, 12.0)), Color("c9566d"))
	for k in row:
		_draw_one(at + Vector2((k / (row - 1.0) - 0.5) * (body.x - 20.0), 0.0), 38.0, S.rep_color if in_step else S.colors[k], k, true)
	var rock := 0.0 if in_step or is_there() else sin(_clock * TAU / S.rocks_every) * deg_to_rad(S.rocks)
	draw_set_transform(at - Vector2(0.0, 40.0), rock)
	var front := Rect2(-body.x / 2.0, -body.y, body.x, body.y)
	var side := 26.0
	var box: Vector3 = _what.house.box
	var skin := BuildingVisual.skin_of(Vector3(box.x, box.y * floors, box.z), _what.house.look, false)
	var walls := S.road_walls[skin]
	draw_colored_polygon(PackedVector2Array([Vector2(front.end.x, front.end.y), Vector2(front.end.x + side, front.end.y - 14.0),
			Vector2(front.end.x + side, front.position.y - 14.0), Vector2(front.end.x, front.position.y)]), walls.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([front.position, Vector2(front.end.x, front.position.y),
			Vector2(front.end.x + side, front.position.y - 14.0), Vector2(front.position.x + side, front.position.y - 14.0)]), S.road_roofs[skin])
	draw_rect(front, walls)
	var cell := front.size / Vector2(columns, floors)
	for y in floors:
		for x in columns:
			var pane := Rect2(front.position + Vector2(x, y) * cell + cell * 0.25, cell * 0.5)
			draw_rect(pane, S.road_awning if y == floors - 1 else S.road_pane)
			draw_rect(pane, U.ink, false, 1.0)
	draw_rect(front, U.ink, false, 2.0)
	draw_string(_marker, front.position + Vector2(side / 2.0, -1.0), "2", HORIZONTAL_ALIGNMENT_CENTER, front.size.x, 14, U.ink)
	draw_set_transform(Vector2.ZERO)
