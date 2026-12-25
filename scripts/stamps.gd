class_name Stamps
extends Node
## The six stamps on City Hall's certificate: ways to have won the district. It watches the
## game for them, and when the last office gives up it writes the ones this city earned into
## a file of their own, where they stay from game to game (`all_earned`).

enum Stamp { ALL_FREE, ALL_OURS, PAPERLESS, TWO_AT_ONCE, BEFORE_LUNCH, NO_PIGEON_HARMED }

const F: FarewellSettings = preload("res://data/farewell.tres")
const D: DistrictSettings = preload("res://data/districts.tres")
const PATH := "user://trial_stamps.cfg"
const SECTION := "stamps"
const CLERK := "clerk"
const LAYER_CRITTERS := 8

@export var city: City
@export var districts: Districts
@export var inspectors: Inspectors
@export var rooms: Rooms
@export var hand: GodHand
@export var events: EventLog

var thrown := 0            # inspectors, every throw
var won_at := -1.0         # seconds into the game when the last office gave up
## What this city earned, stamped before the player's eyes.
var fresh: Array[Stamp] = []

var _paid := false         # an inspector got a paper
var _two := false          # two blocks won within a minute
var _last_won := -INF      # when one was won last
var _pigeon := false       # one was hit by something the god threw
var _flying: Node3D        # what was thrown last, while it may still hit one
var _flies := 0.0          # and for how much longer
var _touch := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	var ball := SphereShape3D.new()
	ball.radius = F.pigeon_reach
	_touch.shape = ball
	_touch.collision_mask = LAYER_CRITTERS
	_touch.collide_with_areas = true
	_touch.collide_with_bodies = false
	inspectors.papers_shown.connect(func(_b: Node3D, _cost: float) -> void: _paid = true)
	inspectors.short_taken.connect(func(_b: Node3D, taken: float) -> void: _paid = _paid or taken >= 1.0)
	hand.released.connect(_on_released)
	districts.block_changed.connect(_on_block_changed)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_flies -= delta
	if _flies <= 0.0 or not is_instance_valid(_flying):
		set_physics_process(false)
		return
	_touch.transform.origin = _flying.global_position
	for hit in _flying.get_world_3d().direct_space_state.intersect_shape(_touch, 1):
		_pigeon = true
		(hit.collider as Node3D).call(&"startle", _flying.global_position)
		set_physics_process(false)


func _on_released(body: Node3D, speed: float) -> void:
	if speed <= 0.0:
		return
	thrown += int(body is Inspector and not body is Clerk)
	_flying = body
	_flies = F.pigeon_seconds
	set_physics_process(not _pigeon)


func _on_block_changed(_block: int, state: Districts.State) -> void:
	if FloatingNote.quiet:
		return
	match state:
		Districts.State.TAKEN, Districts.State.FREE:
			_two = _two or events.seconds - _last_won <= F.two_within
			_last_won = events.seconds
		Districts.State.LEFT:
			won_at = events.seconds
			_file.call_deferred()   # once every block says what it is


## People who live in the homes of all the houses you plan.
func housed() -> int:
	var n := 0
	for building in districts.planned_buildings():
		for piece in rooms.layout_of(districts.index_of(building)).pieces:
			n += piece.living
	return n


## Has this city earned `stamp`, once it is won.
func is_earned(stamp: Stamp) -> bool:
	match stamp:
		Stamp.ALL_FREE: return districts.freed_count() >= StageProfile.now().blocks_to_win
		Stamp.ALL_OURS: return districts.settled_count() - districts.freed_count() >= StageProfile.now().blocks_to_win
		Stamp.PAPERLESS: return not _paid
		Stamp.TWO_AT_ONCE: return _two
		Stamp.BEFORE_LUNCH: return won_at >= 0.0 and won_at <= F.lunch_at
	return not _pigeon


## The stamps any city has ever earned.
static func all_earned(path := PATH) -> Array[Stamp]:
	var out: Array[Stamp] = []
	var paper := ConfigFile.new()
	if paper.load(path) == OK:
		for stamp: Stamp in Stamp.values():
			if paper.has_section_key(SECTION, _key(stamp)):
				out.append(stamp)
	return out


## The city the player got `stamp` in first; "" when nobody wrote that down.
static func earned_in(stamp: Stamp, path := PATH) -> String:
	var paper := ConfigFile.new()
	if paper.load(path) != OK:
		return ""
	var where: Variant = paper.get_value(SECTION, _key(stamp), "")
	return where if where is String else ""   # it was only ticked off, once


## Write down what this city earned, with its name.
func file(path := PATH) -> void:
	var paper := ConfigFile.new()
	paper.load(path)
	fresh.clear()
	for stamp: Stamp in Stamp.values():
		if is_earned(stamp):
			fresh.append(stamp)
			if not paper.has_section_key(SECTION, _key(stamp)):
				paper.set_value(SECTION, _key(stamp), city.district_name())
	if not fresh.is_empty():
		paper.save(path)


## How often the last clerk was let out before this time, in all cities (LastSeal).
static func count_thanks(path := PATH) -> int:
	var paper := ConfigFile.new()
	paper.load(path)
	var times: int = paper.get_value(CLERK, "thanks", 0)
	paper.set_value(CLERK, "thanks", times + 1)
	paper.save(path)
	return times


func _file() -> void:
	if DisplayServer.get_name() != "headless":   # the checks say where
		file()


static func _key(stamp: Stamp) -> String:
	return (Stamp.find_key(stamp) as String).to_lower()


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"thrown": thrown, "won_at": won_at, "paid": _paid, "two": _two, "last_won": _last_won, "pigeon": _pigeon}


## Back to a saved city. One filed before anybody counted has thrown and paid as it may.
func from_save(saved: Dictionary) -> void:
	thrown = saved.get("thrown", 0)
	won_at = saved.get("won_at", -1.0)
	_paid = saved.get("paid", true)
	_two = saved.get("two", false)
	_last_won = saved.get("last_won", -INF)
	_pigeon = saved.get("pigeon", true)
