class_name Favour
extends Node
## The Fixer's first job is on the house. Once a couple of blocks are won by somebody who has no
## Fixer and no room for one, a man waits in the headquarters' cellar (CellarMan is the hatch he looks
## out of, CellarGuest the man at its wall, FavourPapers what he says in the city). The hand takes him along, to any office
## beside a block that counts, and there one house signs at once (Breaches.do_favour). It costs nothing and
## City Hall doesn't hear of it. Then he writes his price on the wall and is gone.

signal changed
## He looks out of the hatch for the first time.
signal came
## He has done it at `office`.
signal done(office: Node3D)

enum State { NONE, WAITING, CARRIED, WORKING, LEAVING, GONE }

const S: FavourSettings = preload("res://data/favour.tres")

@export var districts: Districts
@export var population: Population
@export var breaches: Breaches
@export var economy: Economy

var state := State.NONE
## The office he was at, or is; null before.
var office: Node3D
## Seconds the slip still speaks of him.
var urged_left := 0.0

var _wait := S.after_seconds
var _left := 0.0    # seconds until he has done it
var _timer := 0.0


func _physics_process(delta: float) -> void:
	if state == State.GONE:
		return
	if urged_left > 0.0 and economy.in_city:
		urged_left -= delta
	if state == State.WORKING:
		_left -= delta
		if _left <= 0.0:
			_finish()
		return
	_timer -= delta
	if _timer > 0.0:
		return
	var passed := S.tick - _timer
	_timer = S.tick
	if state == State.LEAVING:
		if _has_fixer():
			gone()
	elif not _is_wanted():
		if state != State.NONE:
			_set_state(State.NONE)
	elif state == State.NONE:
		_wait -= passed
		if _wait <= 0.0:
			urged_left = S.urged_seconds
			_set_state(State.WAITING)
			came.emit()


## Is he in the cellar, for whoever wants him.
func is_waiting() -> bool:
	return state == State.WAITING


## Is he out in the city: on the hand, or at the office it chose.
func is_out() -> bool:
	return state in [State.CARRIED, State.WORKING]


## The hand takes him along. False when he isn't there.
func take() -> bool:
	if state != State.WAITING:
		return false
	urged_left = 0.0
	_set_state(State.CARRIED)
	return true


## Never mind: he waits in the cellar again, as long as it takes.
func put_back() -> void:
	if state == State.CARRIED:
		_set_state(State.WAITING)


## Send him to `building`, a house of a block he can go to. False when he can't.
func do_at(building: Node3D) -> bool:
	var at := office_for(building)
	if state != State.CARRIED or at == null:
		return false
	office = at
	_left = S.deed_seconds
	_set_state(State.WORKING)
	return true


## He is still on his way there for so many seconds.
func wait_for(seconds: float) -> void:
	_left += seconds


## He climbed out, or there is a Fixer now.
func gone() -> void:
	urged_left = 0.0
	_set_state(State.GONE)


## The offices he can go to.
func offices() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for index in districts.keys:
		if districts.can_be_visited(index):
			out.append(districts.buildings[index])
	return out


## The office he would go to for `building` of the same block, or null.
func office_for(building: Node3D) -> Node3D:
	var index := districts.index_of(building) if building else -1
	if index < 0:
		return null
	var key := districts.office_of(districts.block_of(index))
	return districts.buildings[key] if districts.can_be_visited(key) else null


## Did he do his favour in `block`.
func was_in(block: int) -> bool:
	return office != null and state in [State.LEAVING, State.GONE] and districts.block_of(districts.index_of(office)) == block


## Did the player ever have somebody who does a Fixer's work: nobody waits in the cellar of the next district then.
func had_fixer() -> bool:
	return _has_fixer() or state in [State.LEAVING, State.GONE]


func _is_wanted() -> bool:
	return districts.settled_count() >= S.from_blocks and not _has_fixer() and not offices().is_empty()


## Is there a Fixer, or a room where one is made.
func _has_fixer() -> bool:
	return Carried.now() != null and Carried.now().had_fixer or population.agent_count > 0 or districts.planned_buildings().any(func(b: Node3D) -> bool:
		return economy.has_kinds(districts.index_of(b), [&"secret"])[0])


func _finish() -> void:
	urged_left = S.said_seconds
	_set_state(State.LEAVING)
	breaches.do_favour(office, S.share)
	done.emit(office)


func _set_state(to: State) -> void:
	state = to
	changed.emit()


## What a saved city keeps of this (Saving). From the hand he goes back to the cellar.
func to_save() -> Dictionary:
	return {"state": State.WAITING if state == State.CARRIED else state, "wait": _wait, "left": _left,
			"urged_left": urged_left, "office": districts.index_of(office) if office else -1}


## Back to a saved city: after Districts and Rooms.
func from_save(saved: Dictionary) -> void:
	_wait = saved.get("wait", S.after_seconds)
	_left = saved.get("left", 0.0)
	urged_left = saved.get("urged_left", 0.0)
	var at: int = saved.get("office", -1)
	office = districts.buildings[at] if at >= 0 else null
	_set_state(saved.get("state", State.NONE))
