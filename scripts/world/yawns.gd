class_name Yawns
extends Node3D
## The god's first miracle. For twenty candles (Shrine) a yawn hangs from the hand, and wherever it is let
## go it is night over that place for a minute: the inspectors there, and the clerk, sit down with their hats
## over their eyes, and their clocks stop. The hand can carry them, and they sleep on. An inspector who wakes
## goes home; the clerk goes on. One night at a time. YawnShow shows it, YawnSpread has it catch, YawnPapers
## says what it will do.

## The hand would have let it go over nobody.
signal missed
signal changed
## The moon is gone, and everybody woke.
signal woke

enum State { NONE, HELD, FALLING, NIGHT }

const S: ShrineSettings = preload("res://data/shrine.tres")
const Sfx := preload("res://scripts/sfx.gd")

@export var shrine: Shrine
@export var inspectors: Inspectors
@export var appeals: Appeals
@export var favour: Favour
@export var hand: GodHand
@export var pause: Pause

var state := State.NONE
## Where it was let go, or where the hand would: on the street or a roof.
var at := Vector3.ZERO
## The hand is on the tag of one: `at` is where most of them would sleep, if anybody would.
var is_offered := false
## Seconds since it was let go.
var clock := 0.0
## So many were let go in this city.
var count := 0
## Seconds the slip still asks who that was.
var asks_left := 0.0
## Whoever sleeps now.
var sleepers: Array[Inspector] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hand.carried_to.connect(func(_building: Node3D) -> void:
		if state != State.HELD:
			return
		if reached().is_empty():   # twenty candles for nothing: it stays on the finger
			missed.emit()
		else:
			cast())


func _process(delta: float) -> void:
	if state == State.HELD:
		at = hand.over()
		var house := BuildingBox.building_of(hand.pointed_part)
		at.y = house.global_position.y + BuildingBox.size_of(house).y / 2.0 if house else 0.0
	elif is_offered and state == State.NONE:
		at = _best_place()
	if not is_running():
		return
	asks_left -= delta
	if state in [State.FALLING, State.NIGHT]:
		clock += delta
		if state == State.FALLING and clock >= S.night_at:
			_begin_night()
		elif state == State.NIGHT and seconds_left() <= 0.0:
			_end()


## Does its time pass: also while it holds every other clock.
func is_running() -> bool:
	return not get_tree().paused or pause.is_only_still()


## Seconds until everybody wakes.
func seconds_left() -> float:
	return S.night_at + S.sleeps - clock if state in [State.FALLING, State.NIGHT] else 0.0


## The hand is on its tag, or off it again.
func offer(on: bool) -> void:
	is_offered = on
	if on and state == State.NONE:
		at = _best_place()
	changed.emit()


## The hand takes one of the Shrine's. False when it can't now.
func take() -> bool:
	if state != State.NONE or shrine.yawns() < 1 or get_tree().paused or hand.held or hand.carried or favour.is_out():
		return false
	hand.carried = self
	hand.visible = false
	_set_state(State.HELD)
	return true


## Never mind: it lies in the Shrine's hand again.
func put_back() -> void:
	if state == State.HELD:
		_leave_hand()
		_set_state(State.NONE)


## Let it go here.
func cast() -> void:
	_leave_hand()
	if not shrine.pay():
		_set_state(State.NONE)
		return
	clock = 0.0
	count += 1
	BackgroundSound.hush()
	get_tree().create_timer(Sfx.settings().hush_yawn_after).timeout.connect(func() -> void: Sfx.ui(get_tree(), &"yawn_god"))
	pause.still(true)
	_set_state(State.FALLING)


## Whom it would put to sleep here.
func reached() -> Array[Inspector]:
	var men := _everybody()
	var near := men.filter(reaches)
	return men.filter(func(who: Inspector) -> bool:   # those at one door are in one place
		return near.has(who) or who.arrived and near.any(func(other: Inspector) -> bool:
			return other.arrived and other.building == who.building))


func _everybody() -> Array[Inspector]:
	var men: Array[Inspector] = []
	men.assign(inspectors.out.filter(func(who: Inspector) -> bool: return not who.is_riding()))
	if appeals.clerk:
		men.append(appeals.clerk)
	return men


## At the feet of the one with the most others round him.
func _best_place() -> Vector3:
	var was := at
	var best := at
	var most := 0
	for who in _everybody():
		at = who.global_position
		var count_here := reached().size()
		if count_here > most:
			most = count_here
			best = at
	at = was
	return best


func reaches_anybody() -> bool:
	return not reached().is_empty()


func reaches(who: Node3D) -> bool:
	return Vector2(who.global_position.x - at.x, who.global_position.z - at.z).length() <= S.reach


## Is he behind the open mouth: then his sign would lie on it.
func hides(who: Node3D) -> bool:
	return state == State.FALLING and Vector2(who.global_position.x - at.x, who.global_position.z - at.z).length() < S.ball_wide


func _leave_hand() -> void:
	hand.carried = null
	hand.visible = true


func _begin_night() -> void:
	sleepers = reached()
	for who in sleepers:
		who.fall_asleep()
	pause.still(false)
	_set_state(State.NIGHT)


func _end() -> void:
	for who: Variant in sleepers:   # untyped: one of them may be gone
		if not is_instance_valid(who):
			continue
		(who as Inspector).wake_up()
		if S.wakes_home:
			inspectors.end_shift(who as Inspector)
	sleepers.clear()
	if count == 1:
		asks_left = S.asks_seconds
	_set_state(State.NONE)
	woke.emit()


func _set_state(to: State) -> void:
	state = to
	changed.emit()


## What a saved city keeps of this (Saving). One in the hand is back in the Shrine's, and one that falls
## has landed.
func to_save() -> Dictionary:
	var saved := {"count": count}
	if state in [State.FALLING, State.NIGHT]:
		saved.night = {"at": at, "clock": maxf(clock, S.night_at)}
	return saved


## Back to a saved city: after Inspectors and Appeals, whose men may be asleep.
func from_save(saved: Dictionary) -> void:
	count = saved.get("count", 0)
	if not saved.has("night"):
		return
	at = saved.night.at
	clock = saved.night.clock
	if clock <= S.night_at:
		_begin_night()
		return
	for who in inspectors.out + ([appeals.clerk] if appeals.clerk else []):
		if who.is_asleep:
			sleepers.append(who)
	_set_state(State.NIGHT)
