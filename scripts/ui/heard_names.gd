class_name HeardNames
extends Control
## The Fixer filled a part of his bar, or an inspector inspects his own office (Surprise), and somebody in that block heard of it: the name of who
## signs now hangs on a scrap under City Hall's card (KeyCases), below the mark, with a tick, and then
## flies to their line on the petition, or to their house while that is not open.

const S: UiSettings = preload("res://data/ui.tres")
const TEXT := 24

class Flight:
	var words := ""
	var from := Vector2.ZERO
	var house: Node3D
	var block := -1
	var age := 0.0


@export var pull: Pull
@export var districts: Districts
@export var population: Population
@export var cases: KeyCases
@export var petition: Petition
@export var camera: Camera3D

var _flights: Array[Flight] = []

@onready var _pen: Font = get_theme_font(&"font", &"Handwriting")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	pull.heard_a_word.connect(_on_heard)


func _on_heard(index: int, part: int) -> void:
	var flight := Flight.new()
	flight.house = districts.buildings[index]
	flight.block = districts.block_of(index)
	var office := districts.buildings[districts.office_of(flight.block)]
	if part == 0:   # it came out of the door
		flight.from = Vector2.INF if EdgeLabel.is_out(camera, office.global_position) \
				else camera.unproject_position(BuildingBox.door_of(office))
	else:
		flight.from = cases.mark_at(office, part)
	if flight.from == Vector2.INF:   # out of sight
		return
	if part > 0:
		flight.from.y = cases.card_of(office).end.y   # nothing on the card is covered
	var who := population.head_of(flight.house)
	flight.words = S.petition_office if index == districts.office_of(flight.block) \
			else who.full_name() if who else S.petition_nobody
	_flights.append(flight)
	set_process(true)


func _process(delta: float) -> void:
	for flight in _flights:
		flight.age += delta
	_flights = _flights.filter(func(f: Flight) -> bool: return f.age < S.heard_hangs + S.heard_flies)
	queue_redraw()
	set_process(not _flights.is_empty())


func _draw() -> void:
	for flight in _flights:
		var way := smoothstep(S.heard_hangs, S.heard_hangs + S.heard_flies, flight.age)
		var to := petition.get_rect().get_center() if petition.is_for(flight.block) else Vector2.INF
		if to == Vector2.INF:
			var roof := flight.house.global_position + Vector3.UP * BuildingBox.size_of(flight.house).y / 2.0
			to = flight.from if camera.is_position_behind(roof) else camera.unproject_position(roof)
		var wide := _pen.get_string_size(flight.words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT).x + 48.0
		var r := Rect2(flight.from.lerp(to, way) + Vector2(-wide / 2.0, S.heard_string * (1.0 - way)), Vector2(wide, 36.0))
		if way == 0.0:
			draw_line(flight.from, Vector2(flight.from.x, r.position.y), S.note_paper, 3.0)
		Ink.paper(self, r, S.tape_color, S.kraft_edge)
		draw_string(_pen, r.position + Vector2(12.0, 26.0), flight.words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, S.blue)
		var at := Vector2(r.end.x - 26.0, r.get_center().y)
		draw_polyline(PackedVector2Array([at, at + Vector2(5.0, 6.0), at + Vector2(15.0, -8.0)]), S.blue, 3.0, true)
