class_name ConversionNotes
extends Node
## Scraps of tape that rise from the city (FloatingNote): "+ Rep" over a person who was
## made one and "Lost a ..." over one who left, what an inspector did, rooms closing and
## the Fixer's news over their building. Only people on the street (with a body) get a
## note, and only so many a second.

const U: UnitSettings = preload("res://data/units.tres")
const I: InspectorSettings = preload("res://data/inspectors.tres")
const UI: UiSettings = preload("res://data/ui.tres")
const ABOVE := Vector3(0, 2.6, 0)
const PER_SECOND := 6.0   # notes over people

@export var population: Population
@export var inspectors: Inspectors
@export var rooms: Rooms
@export var breaches: Breaches
@export var districts: Districts
@export var campaigns: Campaigns
@export var appeals: Appeals
@export var pencil: Pencil
@export var tapes: Tapes
@export var wishes: Wishes
@export var pull: Pull

var _budget := 0.0
var _heard := -1   # the house that has its note already
var _shown: Dictionary[Node3D, float] = {}   # building -> the papers shown there in this moment


func _ready() -> void:
	population.rank_changed.connect(_on_rank_changed)
	inspectors.papers_shown.connect(_on_papers_shown)
	inspectors.short_taken.connect(func(b: Node3D, taken: float) -> void:
		_over(b, I.short_note % roundi(taken), FloatingNote.Look.BAD))
	rooms.room_closed.connect(func(i: int, piece: BuildingLayout.Piece, lack: StringName) -> void:
		_over(districts.buildings[i], "%s closed: no %s" % [piece.kind.title, lack], FloatingNote.Look.BAD))
	rooms.room_reopened.connect(func(i: int, piece: BuildingLayout.Piece) -> void:
		_over(districts.buildings[i], "%s open again" % piece.kind.title))
	pencil.built.connect(func(i: int, piece: BuildingLayout.Piece, _drawing: BuildingLayout.Piece) -> void:
		_over(districts.buildings[i], "+ %s" % piece.kind.title, FloatingNote.Look.GAIN))
	tapes.complained.connect(func(b: Node3D) -> void: _over(b, I.tape_complaint))
	campaigns.taken.connect(_over_soon.bind(UI.note_taken))
	districts.building_joined.connect(_on_building_joined)
	pull.heard_a_word.connect(func(i: int, part: int) -> void:
		_heard = i
		if part > 0:
			_over_soon(districts.buildings[i], UI.heard_note)
		else:   # after the blinds and the name
			get_tree().create_timer(Surprise.S.seen_after, false).timeout.connect(
					_over.bind(districts.buildings[i], Surprise.S.seen_note, FloatingNote.Look.GAIN)))
	breaches.given_back.connect(func(b: Node3D, money: float, paperwork: float) -> void:
		_over_soon(b, breaches.settings.back_note % (("$%d" % roundi(money)) if money > 0.0 else "%d papers" % roundi(paperwork))))
	appeals.set_back.connect(func(at: Vector3, seconds: float) -> void:
		FloatingNote.pop(self, at + ABOVE, Appeals.S.note_set_back % [floori(seconds / 60.0), floori(seconds) % 60], FloatingNote.Look.GAIN))
	inspectors.fixer_caught.connect(func(b: Node3D) -> void:
		_over(b, breaches.settings.caught_note, FloatingNote.Look.BAD))
	appeals.answered.connect(func(b: Node3D, how: Appeals.How) -> void:
		if how != Appeals.How.HOMES:   # AppealLabel has a scrap for that
			_over(b, Appeals.S.note_answered, FloatingNote.Look.GAIN))
	appeals.lost.connect(func(b: Node3D, _office: bool) -> void:
		_over(b, Appeals.S.note_lost, FloatingNote.Look.BAD))
	inspectors.gave_up.connect(func(at: Vector3) -> void:
		FloatingNote.pop(self, at + ABOVE, I.gave_up_note))


## Several men at one door ask one after the other in a moment: that is one note.
func _on_papers_shown(building: Node3D, cost: float) -> void:
	if not _shown.has(building):
		get_tree().create_timer(I.papers_within, false).timeout.connect(func() -> void:
			_over(building, I.papers_note % roundi(_shown[building]))
			_shown.erase(building))
	_shown[building] = _shown.get(building, 0.0) + cost


func _physics_process(delta: float) -> void:
	_budget = minf(_budget + PER_SECOND * delta, PER_SECOND)


func _on_rank_changed(r: Resident, old: Resident.Rank, new: Resident.Rank) -> void:
	if maxi(old, new) <= Resident.Rank.BELIEVER or r.body == null or not is_instance_valid(r.body) or _budget < 1.0:
		return
	var text := "+ " + U.title(new)
	var look := FloatingNote.Look.GAIN
	if new < old:
		text = "Lost a " + U.title(old)
		look = FloatingNote.Look.PLAIN
	_budget -= 1.0
	FloatingNote.pop(self, r.body.global_position + ABOVE, text, look)


## A house signed. One that waited for its wish waves; the last of a block has the banner for it.
func _on_building_joined(index: int) -> void:
	if _heard != index:
		_over_soon(districts.buildings[index], UI.note_joined % districts.name_of(index))
	_heard = -1
	var block := districts.block_of(index)
	if wishes.is_glad(block) and districts.joined_in(block) < districts.block_members(block).size() and not FloatingNote.quiet:
		GladWave.at(districts.buildings[index], districts.joined_in(block) == wishes.anyway(block) + 1)


## Once the house has been seen by itself for a moment.
func _over_soon(building: Node3D, line: String) -> void:
	if not FloatingNote.quiet:
		get_tree().create_timer(UI.join_alone, false).timeout.connect(_over.bind(building, line, FloatingNote.Look.GAIN))


func _over(building: Node3D, line: String, look := FloatingNote.Look.PLAIN) -> void:
	var top := BuildingBox.size_of(building).y / 2.0
	FloatingNote.pop(self, building.global_position + Vector3.UP * top + ABOVE, line, look)
