class_name ConversionNotes
extends Node
## Scraps of tape that rise from the city (FloatingNote): "+ Rep" over a person who was
## made one and "Lost a ..." over one who left, what an inspector did, rooms closing and
## the Fixer's news over their building. Only people on the street (with a body) get a
## note, and only so many a second.

const M: MiracleSettings = preload("res://data/miracles.tres")
const U: UnitSettings = preload("res://data/units.tres")
const I: InspectorSettings = preload("res://data/inspectors.tres")
const ABOVE := Vector3(0, 2.6, 0)

@export var population: Population
@export var inspectors: Inspectors
@export var rooms: Rooms
@export var breaches: Breaches
@export var districts: Districts

var _budget := 0.0


func _ready() -> void:
	population.rank_changed.connect(_on_rank_changed)
	inspectors.papers_shown.connect(func(b: Node3D, cost: float) -> void:
		_over(b, I.papers_note % roundi(cost)))
	inspectors.short_taken.connect(func(b: Node3D, taken: float) -> void:
		var line := I.short_return_note if inspectors.return_seconds > 0.0 else I.short_note
		_over(b, line % roundi(taken), FloatingNote.Look.BAD))
	rooms.room_closed.connect(func(i: int, kind: RoomKind) -> void:
		_over(districts.buildings[i], "%s closed: no money for upkeep" % kind.title, FloatingNote.Look.BAD))
	rooms.room_reopened.connect(func(i: int, kind: RoomKind) -> void:
		_over(districts.buildings[i], "%s open again" % kind.title))
	breaches.action_started.connect(func(b: Node3D, action: FixerAction) -> void:
		_over(b, "%s\n%s" % [action.title, action.joke]))
	breaches.opened.connect(func(b: Node3D) -> void:
		_over(b, breaches.settings.open_note))
	inspectors.fixer_caught.connect(func(b: Node3D) -> void:
		_over(b, breaches.settings.caught_note, FloatingNote.Look.BAD))
	inspectors.gave_up.connect(func(at: Vector3) -> void:
		FloatingNote.pop(self, at + ABOVE, I.gave_up_note))


func _physics_process(delta: float) -> void:
	_budget = minf(_budget + M.notes_per_second * delta, M.notes_per_second)


func _on_rank_changed(r: Resident, old: Resident.Rank, new: Resident.Rank) -> void:
	if r.body == null or not is_instance_valid(r.body) or _budget < 1.0:
		return
	var text := "+ " + U.title(new)
	var look := FloatingNote.Look.GAIN
	if new < old:
		text = "Lost a " + U.title(old)
		look = FloatingNote.Look.PLAIN
	_budget -= 1.0
	FloatingNote.pop(self, r.body.global_position + ABOVE, text, look)


func _over(building: Node3D, line: String, look := FloatingNote.Look.PLAIN) -> void:
	var top := BuildingBox.size_of(building).y / 2.0
	FloatingNote.pop(self, building.global_position + Vector3.UP * top + ABOVE, line, look)
