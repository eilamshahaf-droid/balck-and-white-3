class_name EventLog
extends Node
## The minute each thing the trial asks about happened: the first shop, the first building
## that signed over and that came over, the first inspector, every block won, every room
## closed, every inspector paid. The debug panel shows it (F1), the balance bot prints it,
## and it goes to the browser's console.

## What a block that is in a new state (Districts.State) was.
const STATE_WORDS: Array[String] = ["lost again", "opened", "taken", "freed", "gave up"]

## A line was added.
signal logged

@export var districts: Districts
@export var rooms: Rooms
@export var campaigns: Campaigns
@export var inspectors: Inspectors
@export var appeals: Appeals
@export var pencil: Pencil
@export var plots: Plots

var lines := PackedStringArray()
var seconds := 0.0

var _seen := {}   # what is told only the first time


func _ready() -> void:
	rooms.placed.connect(func(_i: int, piece: BuildingLayout.Piece) -> void:
		if piece.kind.sort == RoomKind.Sort.SHOP:
			_first("first shop")
		_first("first %s" % piece.kind.title))
	pencil.changed.connect(func() -> void:
		if not pencil.line.is_empty():
			_first("first room in pencil"))
	rooms.room_closed.connect(func(_i: int, piece: BuildingLayout.Piece, lack: StringName) -> void:
		_log("%s closed: no %s" % [piece.kind.title, lack]))
	plots.built.connect(func(k: int, _place: int) -> void: _first("first piece of a %s" % plots.all[k].kind.title))
	campaigns.taken.connect(func(_b: Node3D) -> void: _first("first building signed over"))
	districts.building_joined.connect(func(_i: int) -> void: _first("first building came over"))
	districts.block_changed.connect(func(block: int, state: Districts.State) -> void:
		_log("%s %s" % [districts.block_name(block),
				STATE_WORDS[state]]))
	appeals.started.connect(func(_c: Clerk, _from: Node3D, _to: Node3D) -> void: _log("City Hall appeals"))
	appeals.answered.connect(func(_b: Node3D, how: Appeals.How) -> void:
		_log("the clerk goes home: %s" % (Appeals.How.find_key(how) as String).to_lower()))
	inspectors.sent.connect(func(_i: Inspector, _from: Node3D) -> void: _first("first inspector"))
	inspectors.short_taken.connect(func(_b: Node3D, _taken: float) -> void: _log("inspector: short of paperwork"))


func _physics_process(delta: float) -> void:
	seconds += delta


func text() -> String:
	return "\n".join(lines)


func _first(what: String) -> void:
	if not _seen.has(what):
		_seen[what] = true
		_log(what)


func _log(what: String) -> void:
	lines.append("%d:%02d  %s" % [floori(seconds / 60.0), floori(fmod(seconds, 60.0)), what])
	print("TRIAL ", lines[-1])
	logged.emit()


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"lines": lines, "seconds": seconds, "seen": _seen}


## Back to a saved city: last, as putting it back wrote lines of its own.
func from_save(saved: Dictionary) -> void:
	lines = saved.lines
	seconds = saved.seconds
	_seen = saved.seen
	logged.emit()
