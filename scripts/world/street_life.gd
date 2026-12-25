class_name StreetLife
extends Node
## What the neighbours of a free block do to their street by themselves, a little after the party for it: the
## first one paints its doors, the next has a cafe, the third chalks on the road; then come washing and flags across the
## street, a band on a roof, and a door painted on the pavement. Nobody asks the player and no
## number changes; the Secretary says a line, and a click on it flies there. What was done stays, whoever gets
## the block later. StreetDoors, StreetCafe, StreetChalk, StreetLines,
## RoofBand and PaintedDoor show it.

## The people of `block` begin with `thing`; `at_once` in a city that comes out of a file.
signal began(block: int, thing: Thing, at_once: bool)

enum Thing { DOORS, CAFE, CHALK, LINES, BAND, DOOR }

const TICK := 0.5

@export var districts: Districts
@export var economy: Economy
@export var population: Population
@export var party: BlockParty
@export var frame: DeskFrame
@export var said: SaidLine

var settings: StreetLifeSettings = load("res://data/street_life.tres")

var _done: Dictionary[int, int] = {}      # block -> what it did
var _waiting: Array[int] = []             # blocks whose party isn't over yet
var _sights: Dictionary[int, Sight] = {}
var _quiet := 0.0                         # seconds the desk has been free
var _tick := 0.0


func _ready() -> void:
	districts.block_changed.connect(_on_block_changed)
	set_process(false)


## What `block` did to its street, or -1.
func thing_of(block: int) -> int:
	return _done.get(block, -1)


## Whoever shows what `block` did says where it is to be seen.
func set_sight(block: int, sight: Sight) -> void:
	sight.caption = settings.caption(thing_of(block))
	_sights[block] = sight
	add_child(sight)


## Every place where something was done.
func sights() -> Array[Sight]:
	return _sights.values()


func _on_block_changed(block: int, state: Districts.State) -> void:
	if state != Districts.State.FREE or FloatingNote.quiet or _done.has(block) or _waiting.has(block):
		return
	_waiting.append(block)
	_quiet = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	if districts.is_won():   # the last word is the certificate's
		while not _waiting.is_empty():
			_begin(_waiting.pop_front(), false)
	_quiet = 0.0 if party.is_on() or not economy.in_city or frame.is_open() or not said.is_free() else _quiet + TICK
	if not _waiting.is_empty() and _quiet >= settings.after:
		_quiet = 0.0
		var block: int = _waiting.pop_front()
		if _begin(block, false):
			create_tween().tween_callback(_say.bind(block)).set_delay(settings.says_after(_done[block]))
	set_process(not _waiting.is_empty())


func _say(block: int) -> void:
	Voice.say_about(population.priest.body, settings.line(_done[block]), _sights[block])


## The next thing nobody did yet, in `block`; false when there is none left.
func _begin(block: int, at_once: bool) -> bool:
	if _done.size() >= settings.count():
		return false
	_done[block] = _done.size()
	_show(block, at_once)
	return true


func _show(block: int, at_once: bool) -> void:
	population.priest.strays = settings.strays * _done.size()
	began.emit(block, _done[block] as Thing, at_once)


## What a saved city keeps of this (Saving): which block did what, and what those will do who are about to.
func to_save() -> Dictionary:
	var done := _done.duplicate()
	for block in _waiting:
		if done.size() < settings.count():
			done[block] = done.size()
	return {"done": done}


## Back in a saved city. In one filed before they did anything they have done it now.
func from_save(saved: Dictionary) -> void:
	for block: int in saved.get("done", {}):
		_done[block] = saved.done[block]
		_show(block, true)
	for block in districts.block_count():
		if districts.state_of(block) == Districts.State.FREE and not _done.has(block):
			_begin(block, true)
