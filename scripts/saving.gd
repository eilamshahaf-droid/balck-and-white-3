class_name Saving
extends Node
## One automatic save of the city, and the way back to it (Continue on the title screen).
## Every system says what it must keep (`to_save`) and takes it back (`from_save`); this
## node only gathers the pieces, writes them to one file and puts them back in the order
## they need each other. It saves every half minute, when the Esc menu opens, when the
## window loses its focus (a browser tab gives no other warning) and when it closes.
##
## The file is a header the title screen reads (what the city is, which FORMAT) and the
## state. An old file is refused only when it can't be read: FORMAT changes when a
## system's `from_save` could not take an older state, and the map must be the same one,
## as buildings are kept by their number. A new build alone never costs anyone a city.

const S: SavingSettings = preload("res://data/saving.tres")
const Sfx := preload("res://scripts/sfx.gd")
## Not the Alpha's file: in the browser both games keep theirs in one place.
const PATH := "user://trial.save"
const BACKUP := "user://trial.old.save"
## A won district as it was when the player left it, by its id: they all come back for the last one.
const KEPT := "user://trial.%s.save"
const FORMAT := 1

## The title screen's Continue: the next city opened is the saved one.
static var wanted := false

@export var districts: Districts
@export var decrees: Decrees
@export var rooms: Rooms
@export var pencil: Pencil
@export var economy: Economy
@export var training: Training
@export var pull: Pull
@export var events: EventLog
@export var treasury: Treasury
@export var faith: Faith
@export var population: Population
@export var campaigns: Campaigns
@export var breaches: Breaches
@export var inspectors: Inspectors
@export var appeals: Appeals
@export var mission: MissionCard
@export var hud: Hud
@export var camera: GodCamera
@export var screens: StageScreens
@export var farewell: Farewell
@export var stamps: Stamps
@export var plots: Plots
@export var tapes: Tapes
@export var seals: Seals
@export var wishes: Wishes
@export var grants: Grants
@export var favour: Favour
@export var surprise: Surprise
@export var shrine: Shrine
@export var yawns: Yawns
@export var along: Along
@export var sills: Sills
@export var arrival: HouseArrival
@export var street: StreetLife
@export var edicts: Edicts
@export var pen: Pen
@export var knocks: Knocks
@export var cabs: Cabs

## The last save worked (or none was tried yet).
var works := true
## Seconds this city has been played.
var played := 0.0

var _ready_to_save := false
var _next := S.every_seconds
var _since := 0.0


func _ready() -> void:
	population.cult_founded.connect(_on_cult_founded, CONNECT_ONE_SHOT)


func _process(delta: float) -> void:
	played += delta
	_since += delta
	_next -= delta
	if _next <= 0.0:
		save()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			save()
		NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT, \
				NOTIFICATION_APPLICATION_PAUSED:
			if _since >= S.least_seconds:
				save()


## Write the city to the file. False when it could not be written (and `works` says so).
func save() -> bool:
	_next = S.every_seconds
	if not _ready_to_save or screens.is_open() or arrival.is_on():
		return works
	_since = 0.0
	works = write(PATH)
	if works and played > S.backup_minutes * 60.0 and FileAccess.file_exists(BACKUP):
		DirAccess.remove_absolute(BACKUP)
	return works


## Never write this city again: another one takes its place.
func close() -> void:
	_ready_to_save = false


## Write the city to `path`: to a file beside it first, so a save cut short never costs the
## one before it.
func write(path: String) -> bool:
	var fresh := path + ".new"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		return false
	file.store_var(_header())
	file.store_var(state())
	var error := file.get_error()
	file.close()
	return error == OK and DirAccess.rename_absolute(fresh, path) == OK


## Everything that makes this city this city, as plain values.
func state() -> Dictionary:
	return {
		"districts": districts.to_save(), "decrees": decrees.to_save(), "rooms": rooms.to_save(), "pencil": pencil.to_save(),
		"economy": economy.to_save(), "training": training.to_save(),
		"pull": pull.to_save(), "events": events.to_save(), "treasury": treasury.to_save(), "faith": faith.to_save(),
		"population": population.to_save(), "campaigns": campaigns.to_save(),
		"breaches": breaches.to_save(), "inspectors": inspectors.to_save(), "appeals": appeals.to_save(),
		"mission": mission.to_save(), "strip": hud.to_save(), "camera": camera.to_save(), "farewell": farewell.to_save(), "stamps": stamps.to_save(), "plots": plots.to_save(), "tapes": tapes.to_save(), "seals": seals.to_save(), "wishes": wishes.to_save(), "grants": grants.to_save(), "favour": favour.to_save(), "surprise": surprise.to_save(), "shrine": shrine.to_save(), "yawns": yawns.to_save(), "along": along.to_save(), "sills": sills.to_save(), "street": street.to_save(), "edicts": edicts.to_save(), "pen": pen.to_save(), "knocks": knocks.to_save(), "cabs": cabs.to_save(),
		"played": played,
	}


## Put a saved city back over the new one that has just been built.
func restore(saved: Dictionary) -> void:
	# What it was like is no news: no sounds and no notes over the buildings.
	Sfx.muted = true
	FloatingNote.quiet = true
	districts.from_save(saved.districts)
	plots.from_save(saved.get("plots", {}))
	decrees.from_save(saved.decrees)
	seals.from_save(saved.get("seals", {}))
	rooms.from_save(saved.rooms)
	var pencilled: Variant = saved.get("pencil", {})
	pencil.from_save(pencilled if pencilled is Dictionary else {"line": pencilled, "drawn": true})   # a list until 0.15
	tapes.from_save(saved.get("tapes", {}))
	economy.from_save(saved.economy)
	population.from_save(saved.population)
	training.from_save(saved.training)
	appeals.from_save(saved.get("appeals", {}))
	campaigns.from_save(saved.campaigns)
	wishes.from_save(saved.get("wishes", {}))
	breaches.from_save(saved.breaches)
	pull.from_save(saved.pull)
	inspectors.from_save(saved.inspectors)
	mission.from_save(saved.mission)
	shrine.from_save(saved.get("shrine", {}))
	hud.from_save(saved.get("strip", [true, true, true, true, true]))
	camera.from_save(saved.camera)
	# Last: taking buildings over raises the exposure.
	treasury.from_save(saved.treasury)
	faith.from_save(saved.faith)
	events.from_save(saved.events)
	grants.from_save(saved.get("grants", {}))
	favour.from_save(saved.get("favour", {}))
	surprise.from_save(saved.get("surprise", {}))
	yawns.from_save(saved.get("yawns", {}))
	along.from_save(saved.get("along", {}))
	sills.from_save(saved.get("sills", {}))
	street.from_save(saved.get("street", {}))
	edicts.from_save(saved.get("edicts", {}))
	pen.from_save(saved.get("pen", {}))
	knocks.from_save(saved.get("knocks", []))
	cabs.from_save(saved.get("cabs", {}))
	stamps.from_save(saved.get("stamps", {}))
	farewell.from_save(saved.get("farewell", false))
	played = saved.played
	Sfx.muted = false
	FloatingNote.quiet = false


## What is in the save at `path`: its header (blocks free and taken, minutes, version), with "fits"
## whether this build can open it. Empty when there is none.
static func look(path := PATH) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var header: Variant = file.get_var()
	if not header is Dictionary or not (header as Dictionary).has("format"):
		return {}
	var stage: StringName = header.get("stage", StageProfile.FIRST)
	header.stage = stage
	header.fits = header.format == FORMAT and StageProfile.exists(stage) \
			and header.map == _map_mark(StageProfile.of(stage))
	return header


## The state in the save at `path`; empty when there is none this build can open.
static func read(path := PATH) -> Dictionary:
	if not look(path).get("fits", false):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	file.get_var()
	var saved: Variant = file.get_var()
	return saved if saved is Dictionary else {}


## Where the won district `stage` is kept.
static func kept(stage: StringName) -> String:
	return KEPT % stage


## New Game over a saved city: that one is kept aside for the first minutes of the new one.
static func set_aside() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.rename_absolute(PATH, BACKUP)


## A new city left before its first save never was: the one kept aside is the city again.
static func take_back() -> void:
	if FileAccess.file_exists(BACKUP) and not FileAccess.file_exists(PATH):
		DirAccess.rename_absolute(BACKUP, PATH)


func _header() -> Dictionary:
	return {"format": FORMAT, "stage": StageProfile.now().id, "map": _map_mark(StageProfile.now()),
			"version": ProjectSettings.get_setting("application/config/version"),
			"free": districts.freed_count(), "taken": districts.settled_count() - districts.freed_count(),
			"minutes": floori(played / 60.0), "carried": Carried.now().to_save() if Carried.now() else {}}


## Which map a city stands on: buildings are kept by their number on it.
static func _map_mark(stage: StageProfile) -> String:
	return FileAccess.get_md5(stage.map_path)


func _on_cult_founded(_office: Node3D) -> void:
	var saved := read() if wanted else {}
	wanted = false
	if not saved.is_empty():
		restore(saved)
	elif Carried.now():
		arrival.begin()
	else:
		along.arrive()
	# The checks and the balance bot run headless and must not touch the player's city.
	_ready_to_save = DisplayServer.get_name() != "headless"
