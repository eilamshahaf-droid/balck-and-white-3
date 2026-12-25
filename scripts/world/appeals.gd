class_name Appeals
extends Node3D
## City Hall appeals. When the third, fourth and fifth block is settled for the first time a
## clerk with a suitcase steps out of a closed office a little later and walks to the settled
## block nearest to it, to get one building back: a taken block's office, or the nearest
## building of a free one. He is at its door two minutes later, waits a while, and is in. The
## hand can carry him off until his office closes for the day; a hundred papers at the door, a
## Rep who talks to him there send him home. So do the homes of a free block, wherever he is, once
## they pull a hundred more than when he set out: "They said no."
## If he gets in the block doesn't count any more, until it is won again.

## A clerk left the office `from` for `building`.
signal started(clerk: Clerk, from: Node3D, building: Node3D)
## He knocks, the first time.
signal knocked(building: Node3D)
## He turned round because of `how`.
signal answered(building: Node3D, how: How)
## He is in: `building` is City Hall's again. `office`: that closed a block you had taken.
signal lost(building: Node3D, office: bool)
## The hand threw him, or set him down.
signal thrown(clerk: Clerk)
signal landed(clerk: Clerk, speed: float)
## Thrown, he lies at `at` and is `seconds` later than before.
signal set_back(at: Vector3, seconds: float)
## City Hall itself gave up while he was out.
signal gave_up(clerk: Clerk)

enum How { PAID, REP, HOMES, LATE }

const S: AppealSettings = preload("res://data/appeals.tres")

@export var districts: Districts
@export var economy: Economy
@export var pull: Pull
@export var campaigns: Campaigns
@export var breaches: Breaches
@export var faith: Faith

## The clerk out now, or null.
var clerk: Clerk
## The building whose neighbours have just said no, or -1.
var said_no := -1

var _most := 0          # blocks that were ever settled at once
## The clerk who is told that there is no office any more, and for how long he still stands there.
var parting: Clerk
var _parting_left := 0.0
var _waiting := 0       # appeals still to come
var _next_in := 0.0     # seconds to the next one, while nobody is out
var _newest := -1       # the block settled last
var _told := false      # he said his line
var _knocked := false
var _door_left := 0.0
var _talk_left := 0.0
var _timer := 0.0
var _due := INF   # seconds that were left when he was thrown
var _said_left := 0.0
var _pulled := 0.0      # what the homes pulled when he set out
var _resting := -1      # the block that said no,
var _rests_for := 0.0   # and how much longer it is left alone

@onready var city: City = get_parent()


func _ready() -> void:
	districts.block_changed.connect(_on_block_changed)


## Has `said_no` been silent long enough to be heard.
func is_said() -> bool:
	return said_no >= 0 and _said_left <= S.said_seconds - S.breath_seconds


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = S.tick
	_said_left -= S.tick
	if _said_left <= 0.0:
		said_no = -1
	_rests_for = maxf(_rests_for - S.tick, 0.0)
	if _rests_for <= 0.0:
		_resting = -1
	if parting:
		_parting_left -= S.tick if economy.in_city else 0.0
		if _parting_left <= 0.0:
			_send_home(parting, districts.left_office())
			parting = null
	elif clerk:
		_go_on()
	elif _waiting > 0:
		_next_in -= S.tick
		if _next_in > 0.0:
			return
		if _resting >= 0 and _settled().is_empty():   # there is nowhere else to go
			_next_in = _rests_for
			return
		_waiting -= 1
		_next_in = S.after_seconds
		_send()


## The building he is after, or null.
func building() -> Node3D:
	return districts.buildings[districts.appealed] if districts.appealed >= 0 else null


## Is it a block that came over by itself: its homes can answer.
func is_free() -> bool:
	return districts.appealed >= 0 \
			and districts.state_of(districts.block_of(districts.appealed)) == Districts.State.FREE


## The pull his answer takes: more than when he set out, and at least what that whole block would ask today.
func points_needed() -> float:
	return maxf(pull.whole_price(districts.block_of(districts.appealed)), _pulled + S.more_pull)


## How far your homes are since he set out, 0..1, with `more` pull than now.
func race_share(more := 0.0) -> float:
	return clampf((economy.points + more - _pulled) / maxf(points_needed() - _pulled, 1.0), 0.0, 1.0)


## Points still to build for, with `more` than there is: whoever is moving in counts already.
func points_missing(more := 0.0) -> int:
	return maxi(ceili(points_needed() - maxf(economy.points_to_be, economy.points) - more), 0)


## Your homes pull enough: he turns round by himself.
func homes_answer() -> bool:
	return is_free() and economy.points >= points_needed()


## A Rep stands at the door.
func has_rep() -> bool:
	return districts.appealed >= 0 and campaigns.crew_at(districts.appealed) > 0


func is_at_door() -> bool:
	return clerk != null and clerk.arrived


## Seconds until he is in, if nobody does anything, or until his office closes, whichever comes first.
func seconds_left() -> float:
	return minf(_seconds_to_in(), _seconds_to_close())


## His office closes before he can be in: he will go home.
func is_too_late() -> bool:
	return _seconds_to_close() < _seconds_to_in()


func _seconds_to_in() -> float:
	if clerk == null:
		return INF
	return _door_left if clerk.arrived else clerk.seconds_to_door() + S.door_seconds


func _seconds_to_close() -> float:
	return maxf(S.day_seconds - clerk.age, 0.0) if clerk else INF


## Why he can't be paid now; "" when he can.
func why_not_pay() -> String:
	if not is_at_door():
		return "he isn't at the door yet"
	if clerk.is_asleep:
		return "he is asleep"
	return "" if faith.belief_pool >= S.paperwork else "needs %d paperwork" % roundi(S.paperwork)


## Pay him at the door: he goes home.
func pay() -> bool:
	if why_not_pay() != "" or not faith.spend(S.paperwork, &"appeal"):
		return false
	_turn_back(How.PAID)
	return true


func _on_block_changed(block: int, state: Districts.State) -> void:
	if state == Districts.State.LEFT:   # nobody is left to appeal to
		_waiting = 0
		if clerk and not clerk.lost:
			_part()
		elif clerk:
			_dismiss()
		return
	if not state in [Districts.State.TAKEN, Districts.State.FREE]:
		return
	_newest = block
	if districts.settled_count() <= _most:
		return
	_most = districts.settled_count()
	if S.comes_after(_most):
		if _waiting == 0:
			_next_in = S.after_seconds
		_waiting += 1


## He steps out of the closed office nearest to the block settled last.
func _send() -> void:
	var from := _nearest(districts.office_of(_newest), Array(districts.keys).filter(districts.sends_inspectors))
	if from < 0:
		return
	var office := _nearest(from, _settled().map(districts.office_of))
	if office < 0:
		return
	var block := districts.block_of(office)
	var after := office
	if districts.state_of(block) == Districts.State.FREE:
		after = _nearest(from, Array(districts.block_members(block)))
	_let_out(from, after)
	started.emit(clerk, districts.buildings[from], building())
	if not _told:
		_told = true
		Voice.say(clerk, S.line)


## The blocks he may be sent to.
func _settled() -> Array:
	return range(districts.block_count()).filter(func(b: int) -> bool:
		return b != _resting and districts.state_of(b) in [Districts.State.TAKEN, Districts.State.FREE])


func _let_out(from: int, after: int) -> void:
	districts.appealed = after
	_pulled = economy.points
	_knocked = false
	_door_left = S.door_seconds
	_talk_left = S.talk_seconds
	clerk = Clerk.dressed()
	clerk.building = districts.buildings[after]
	clerk.walk_for = S.walk_seconds
	add_child(clerk)
	clerk.thrown.connect(_on_thrown.bind(clerk))
	var who := clerk
	who.landed.connect(func(speed: float) -> void:
		landed.emit(who, speed)
		if who == clerk and _due < INF and seconds_left() - _due >= S.set_back_least:
			set_back.emit(who.global_position, seconds_left() - _due)
		_due = INF)
	clerk.global_position = BuildingBox.door_of(districts.buildings[from])
	clerk.head_for(city, BuildingBox.door_of(clerk.building))


## The building of `among` nearest to building `to`, or -1.
func _nearest(to: int, among: Array) -> int:
	var at := districts.buildings[to].global_position
	var best := -1
	var best_d := INF
	for i: int in among:
		var d := districts.buildings[i].global_position.distance_squared_to(at)
		if i != to and d < best_d:
			best_d = d
			best = i
	return best


func _go_on() -> void:
	if homes_answer():
		said_no = districts.appealed
		_said_left = S.said_seconds
		_resting = districts.block_of(districts.appealed)
		_rests_for = S.rest_seconds
		_turn_back(How.HOMES)
	elif clerk.is_asleep:
		return
	elif clerk.lost or clerk.age >= S.day_seconds:
		_turn_back(How.LATE)
	elif not clerk.arrived:
		_door_left = S.door_seconds
		_talk_left = S.talk_seconds
	else:
		if not _knocked:
			_knocked = true
			knocked.emit(building())
		if has_rep():
			_talk_left -= S.tick
			if _talk_left <= 0.0:
				_turn_back(How.REP)
			return
		_door_left -= S.tick
		if _door_left <= 0.0:
			_get_in()


func _on_thrown(who: Clerk) -> void:
	_due = seconds_left() if who == clerk else INF
	thrown.emit(who)
	if who.throws() == S.tired_after:   # an inspector would go home now
		Voice.say(who, S.tired_line, Voice.When.NOW)


func _turn_back(how: How) -> void:
	var where := building()
	_dismiss()
	answered.emit(where, how)


## He walks back to the nearest office that is still open, and the building is nobody's concern.
func _dismiss() -> void:
	campaigns.release(districts.appealed)
	var office := _nearest(districts.appealed, Array(districts.keys).filter(districts.sends_inspectors))
	districts.appealed = -1
	var who := clerk
	clerk = null
	_send_home(who, office)


## The last office gave up while he was on his way: he hears it, packs his hat and goes.
func _part() -> void:
	campaigns.release(districts.appealed)
	districts.appealed = -1
	parting = clerk
	clerk = null
	_parting_left = S.never_seconds
	parting.pack(S.never_packs)
	Voice.say(parting, S.never_mind, Voice.When.NOW)
	gave_up.emit(parting)


func _send_home(who: Clerk, office: int) -> void:
	if who.lost or office < 0:
		who.queue_free()
		return
	who.remove_from_group("god_grabbable")
	who.go_home(city, BuildingBox.door_of(districts.buildings[office]), 0.0)


func _get_in() -> void:
	var index := districts.appealed
	var office := not is_free()
	var where := building()
	_dismiss()
	districts.lose(index)
	if office:
		breaches.leave_bar(where, S.bar_left)
	lost.emit(where, office)


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	var saved := {"most": _most, "waiting": _waiting, "next_in": _next_in, "newest": _newest,
			"told": _told, "resting": _resting, "rests_for": _rests_for}
	if clerk:
		saved.out = {"building": districts.appealed, "walk": clerk.to_save(), "knocked": _knocked,
				"door": _door_left, "talk": _talk_left, "pulled": _pulled}
	return saved


## Back to a saved city: before Campaigns, whose Rep may be at his door.
func from_save(saved: Dictionary) -> void:
	_most = saved.get("most", districts.settled_count())
	_waiting = saved.get("waiting", 0)
	_next_in = saved.get("next_in", 0.0)
	_newest = saved.get("newest", -1)
	_told = saved.get("told", false)
	_resting = saved.get("resting", -1)
	_rests_for = saved.get("rests_for", 0.0)
	if not saved.has("out"):
		return
	var out: Dictionary = saved.out
	_let_out(out.building, out.building)
	clerk.from_save(out.walk)
	_knocked = out.knocked
	_pulled = out.get("pulled", 0.0)
	_door_left = out.door
	_talk_left = out.talk
	started.emit(clerk, building(), building())
