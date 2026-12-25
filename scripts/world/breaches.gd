class_name Breaches
extends Node
## The Fixers at the office buildings of closed blocks, one at each. A Rep can't take an
## office until a Fixer has filled its bar. The hand sets him down at its door (or the tag sends him), and there
## holding on the building opens its own actions (FixerCards; data/fixer.tres): each costs
## paperwork, money and exposure, takes a while, and fills part of the bar. Quiet ones are
## small; loud ones are big and send an inspector to his door. Past a certain exposure he
## starts nothing. The homes may pull at the same block meanwhile, and every full part of his bar
## has one more house of it sign at once (Pull); when all of it has come over he goes home. It goes the other
## way too: once an order the player paid for was done there, every house that has signed fills a little of his bar.

## The Fixer started `action` at `building`.
signal action_started(building: Node3D, action: FixerAction)
## `paperwork` and `money` were paid for an action at `building`.
signal paid(building: Node3D, paperwork: float, money: float)
## A loud action at `building`: City Hall sends someone to the door.
signal loud(building: Node3D)
## The Fixer did what he was told at `building`.
signal finished(building: Node3D)
## Another part of the bar of `building` is full, the `part`-th: somebody there heard of it.
signal part_filled(building: Node3D, part: int)
## The block of `building` came over by itself while `who` was at its office.
signal left_alone(building: Node3D, who: Resident)
## An order at `building` came too late and was not charged: so much money and paperwork came back.
signal given_back(building: Node3D, money: float, paperwork: float)
## The Fixer has opened `building`: Reps can take it now.
signal opened(building: Node3D)
## What the Fixer is at changed (he arrived, left, finished an action, the bar moved).
signal changed(building: Node3D)
## The hand set the Fixer down at `building`, where he can't work, and `why`.
signal refused(building: Node3D, why: String)

const E: EconomySettings = preload("res://data/economy.tres")
const NO_FIXER := "needs a Secret Office"

## A Fixer at a key building, or on his way to it.
class Job:
	var fixer: Resident
	var doing: FixerAction   # null while he waits for the next order
	var left := 0.0          # seconds left of it


@export var districts: Districts
@export var population: Population
@export var faith: Faith
@export var hand: GodHand
@export var treasury: Treasury
@export var plots: Plots
@export var wishes: Wishes

var settings: FixerSettings = load("res://data/fixer.tres")

var _jobs: Dictionary[Node3D, Job] = {}   # key building -> who is at it
var _bar := {}         # building -> share of its bar filled, 0..1
var _told := {}        # building -> parts of its bar somebody has signed for
var _worked: Dictionary[Node3D, bool] = {}   # offices where an order the player paid for was done (a set)
var _let_in: Dictionary[Node3D, int] = {}    # such offices -> houses whose names have filled their share
var _kept := {}        # offices lost to City Hall whose bar waits for a Fixer (a set)
var _timer := 0.0


## The player knows that the hand carries a Fixer faster than he walks (PeopleMarks).
var knows_carrying := false


func _ready() -> void:
	population.fixer_set_down.connect(_on_fixer_set_down)
	population.fixer_kept.connect(func(r: Resident) -> void:
		if r.sent_to:
			_leave(r.sent_to))
	districts.block_changed.connect(_on_block_changed)
	districts.building_joined.connect(func(index: int) -> void:
		_count_names(districts.buildings[districts.office_of(districts.block_of(index))]))


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = settings.tick
	_fade()
	for building: Node3D in _jobs.keys():
		_work(building, _jobs[building])


func _work(building: Node3D, job: Job) -> void:
	var who := job.fixer.body
	if not is_instance_valid(who) or job.fixer.rank != Resident.Rank.AGENT:
		_leave(building)
		return
	if who.can_answer():
		_walk_to(job.fixer, building)   # the hand had him: on with it
	if not who.errand_arrived:
		return
	if job.doing:
		job.left -= settings.tick * plots.haste() * (E.attention if hand.pointed_part == building else 1.0)
		if job.left <= 0.0:
			_finish(building, job)
	if bar_of(building) >= 1.0 and has_fixer(building):   # the last house may just have signed
		_pay_back(building)   # a name was the last of it
		districts.open_key(districts.index_of(building))
		who.end_errand()
		_leave(building)
		opened.emit(building)


func _finish(building: Node3D, job: Job) -> void:
	var more := progress(job.doing)
	job.doing = null
	if not _was_for_wish(building):
		_worked[building] = true
	finished.emit(building)
	_fill(building, more)
	_count_names(building)


## Each house of its block that has signed fills its share of the bar of `building`, once, also those that
## signed before his first order there.
func _count_names(building: Node3D) -> void:
	var block := districts.block_of(districts.index_of(building))
	if not _worked.has(building) or districts.state_of(block) != Districts.State.CLOSED \
			or districts.is_partly_yours(block):
		return
	var signed := districts.joined_in(block)
	var fresh: int = signed - _let_in.get(building, 0)
	_let_in[building] = signed   # first: a part that is full now has one more house sign
	if fresh > 0:
		_fill(building, fresh * settings.names_fill / districts.block_members(block).size())


## How much of the bar of `building` the names of its neighbours have filled.
func let_in(building: Node3D) -> float:
	var houses := districts.block_members(districts.block_of(districts.index_of(building))).size()
	return _let_in.get(building, 0) * settings.names_fill / houses


## Is the one word with them that the block of `building` wants all he did there.
func _was_for_wish(building: Node3D) -> bool:
	var wish := wishes.of(districts.block_of(districts.index_of(building)))
	return wish != null and wish.kind.sort == WishKind.Sort.WORD and not wish.is_true


## Is what the player paid a Fixer for at `building` still worth something: part of its bar is full, and
## not for a wish or a favour alone.
func has_worked(building: Node3D) -> bool:
	return _worked.has(building) and bar_of(building) > 0.0


## Share of an office's bar `action` fills: more for every office you hold, for they have heard of him.
func progress(action: FixerAction) -> float:
	var share := settings.progress(action)
	return share if action == settings.envelope else share * (1.0 + settings.heard_share * districts.taken_count())


## `share` more of the bar of `building`; each part it fills has somebody there hear of it.
func _fill(building: Node3D, share: float) -> void:
	_bar[building] = minf(bar_of(building) + share, 1.0)
	while _told.get(building, 0) < parts_full(building):   # who signs for a part may fill the next one
		_told[building] = _told.get(building, 0) + 1
		part_filled.emit(building, _told[building])
	changed.emit(building)


## Somebody who is no Fixer yet did a favour at `building` (Favour): `share` of its bar, which waits there for
## one. It was no word with them (Wishes): nothing is `finished`.
func do_favour(building: Node3D, share: float) -> void:
	_kept[building] = true
	_fill(building, share)


## The key buildings with a Fixer at them or on his way.
func targets() -> Array[Node3D]:
	return _jobs.keys()


## Is a Fixer at `building`, or on his way there.
func has_fixer(building: Node3D) -> bool:
	return _jobs.has(building)


## The Fixer at `building`, or null.
func fixer_at(building: Node3D) -> Resident:
	return _jobs[building].fixer if has_fixer(building) else null


## What the Fixer at `building` is doing; null when nothing, or when there is none.
func doing_at(building: Node3D) -> FixerAction:
	return _jobs[building].doing if has_fixer(building) else null


## How much of key building `building`'s bar the Fixer has filled, 0..1.
func bar_of(building: Node3D) -> float:
	return _bar.get(building, 0.0)


## How many parts of its bar are full.
func parts_full(building: Node3D) -> int:
	return floori(bar_of(building) * wishes.settings.bar_parts + 0.001)


## How far the action in hand at `building` is, 0..1.
func action_progress(building: Node3D) -> float:
	var doing := doing_at(building)
	return 1.0 - _jobs[building].left / settings.seconds(doing) if doing else 0.0


## How much of the action in hand at `building` is done, 0..1.
func share_done(building: Node3D) -> float:
	return 1.0 - seconds_left(building) / settings.seconds(doing_at(building)) if doing_at(building) else 0.0


## Seconds left of the action in hand at `building`, with nobody's hand on it.
func seconds_left(building: Node3D) -> float:
	return maxf(_jobs[building].left, 0.0) if doing_at(building) else 0.0


## A Fixer stands at `building`'s door, ready for orders.
func is_at(building: Node3D) -> bool:
	var who := fixer_at(building)
	return who != null and is_instance_valid(who.body) and who.body.errand_arrived


## `who` stands at the door of the key building he was sent to.
func is_at_work(who: Resident) -> bool:
	var building := who.sent_to
	return building != null and is_at(building)


## Is `who` in the middle of something at an office.
func is_busy(who: Resident) -> bool:
	var at := who.sent_to
	return at != null and doing_at(at) != null


## The Fixer's actions at key building `building`; the envelope is the last, once it is yours.
func actions_at(building: Node3D) -> Array[FixerAction]:
	var out := settings.actions_for(districts.key_name(districts.index_of(building))).duplicate()
	if has_envelope():
		out.append(settings.envelope)
	return out


## The block whose office held the envelope is won.
func has_envelope() -> bool:
	return districts.holder_of(Districts.ENVELOPE) < 0


## Why the Fixer can't be sent to `building` now; "" when he can.
func why_not(building: Node3D) -> String:
	var i := districts.index_of(building)
	if i < 0 or not districts.is_key(i):
		return "not an office building"
	if districts.is_key_open(i):
		return "open already: send a Rep"
	var block := districts.block_of(i)
	if districts.state_of(block) != Districts.State.CLOSED:
		return "not a closed block"
	if not districts.borders_open(block):
		return districts.why_not_yet(block)
	return "" if population.agent_count > 0 else NO_FIXER


## The other office nearest to `building` he can be sent to and nobody is at, or null.
func other_than(building: Node3D) -> Node3D:
	var best: Node3D = null
	var least := INF
	for i in districts.keys:
		var other := districts.buildings[i]
		var far := other.global_position.distance_squared_to(building.global_position)
		if other != building and far < least and not has_fixer(other) and why_not(other) == "":
			least = far
			best = other
	return best


## Past the exposure where he starts nothing, the words for it; "" below it.
func lying_low() -> String:
	return settings.too_exposed if faith.exposure >= settings.gate_exposure else ""


## Why the Fixer can't do `action` at `building` now; "" when he can.
func why_not_act(building: Node3D, action: FixerAction) -> String:
	if not has_fixer(building):
		return "the Fixer isn't here"
	if not is_at(building):
		return "on the way"
	if doing_at(building):
		return "busy: %s" % doing_at(building).title
	if lying_low() != "":
		return lying_low()
	if faith.belief_pool < settings.paperwork(action):
		return "needs %d paperwork" % roundi(settings.paperwork(action))
	if not treasury.can_afford(settings.money(action)):
		return "needs $%d" % roundi(settings.money(action))
	return ""


## The Fixer carries out `action` at `building`. True when he started it.
func act(building: Node3D, action: FixerAction) -> bool:
	if why_not_act(building, action) != "" \
			or not faith.spend(settings.paperwork(action), &"fixer_action"):
		return false
	treasury.spend_money(settings.money(action))
	faith.add_exposure(settings.exposure(action))
	_jobs[building].doing = action
	_jobs[building].left = settings.seconds(action)
	action_started.emit(building, action)
	paid.emit(building, settings.paperwork(action), settings.money(action))
	changed.emit(building)
	if action.loud:
		loud.emit(building)
	return true


## Send a Fixer to `building`, one with nothing to do if there is one; the same again calls
## him back.
func send(building: Node3D) -> bool:
	if has_fixer(building):
		call_back(building)
		return true
	if why_not(building) != "":
		return false
	var who := _who_goes()
	population.bring_out(who)
	if not is_instance_valid(who.body):
		return false
	_assign(who, building)
	return true


## The Fixer leaves key building `building` and goes home.
func call_back(building: Node3D) -> void:
	var who := fixer_at(building)
	if who and is_instance_valid(who.body):
		who.body.end_errand()
	_leave(building)


## City Hall has the office `building` back: `share` of its bar stays, until a Fixer comes.
func leave_bar(building: Node3D, share: float) -> void:
	_bar[building] = share
	_told[building] = parts_full(building)
	_kept[building] = true
	changed.emit(building)


## An inspector at the door found no paperwork: the Fixer is sent back and part of the
## bar is lost.
func caught(building: Node3D) -> void:
	if not is_at(building):
		return
	_bar[building] = maxf(bar_of(building) - settings.caught_loss, 0.0)
	call_back(building)


## The block was won: nothing left for him to do at its office.
func _on_block_changed(block: int, state: Districts.State) -> void:
	var office := districts.buildings[districts.office_of(block)]
	_worked.erase(office)
	_let_in.erase(office)
	if has_fixer(office):
		_pay_back(office)
		if state == Districts.State.FREE:
			left_alone.emit(office, fixer_at(office))
		call_back(office)


## The names of its houses were quicker than the order he is at there: City Hall's price comes back, all of it.
func _pay_back(building: Node3D) -> void:
	var order := doing_at(building)
	if order == null:
		return
	treasury.add_money(settings.money(order))
	faith.give(settings.paperwork(order))
	given_back.emit(building, settings.money(order), settings.paperwork(order))


## The hand set the Fixer down at `building`: he goes to work on it, or says why not. What he was sent for
## before that he still does, if it was there or if he can't work here.
func _on_fixer_set_down(r: Resident, building: Node3D) -> void:
	var why := why_not(building)
	if why != "":
		refused.emit(building, why)
	elif is_instance_valid(r.body):
		knows_carrying = true
		if r.sent_to == building:
			_walk_to(r, building)
		else:
			_assign(r, building)


func _assign(who: Resident, building: Node3D) -> void:
	if who.sent_to:
		_leave(who.sent_to)
	if has_fixer(building):
		call_back(building)   # the hand brought another one
	_kept.erase(building)
	var job := Job.new()
	job.fixer = who
	_jobs[building] = job
	who.sent_to = building
	_walk_to(who, building)
	changed.emit(building)


func _walk_to(who: Resident, building: Node3D) -> void:
	who.body.send_on_errand(BuildingBox.door_of(building), building.global_position, INF, settings.line)


## A Fixer with nothing to do, or else one who waits for orders somewhere, or any.
func _who_goes() -> Resident:
	var best: Resident = null
	var least := INF
	for who in population.fixers():
		var at := who.sent_to
		var busy := 0.0 if at == null else 1.0 if doing_at(at) == null else 2.0
		if busy < least:
			least = busy
			best = who
	return best


## Nobody is at `building` any more, or on his way there. An action he walked away from is lost, and so is what
## it cost.
func _leave(building: Node3D) -> void:
	if has_fixer(building):
		_jobs[building].fixer.sent_to = null
	_jobs.erase(building)
	changed.emit(building)


## The bars of key buildings with no Fixer fall back slowly, so parking him far away
## for a while pays nothing.
func _fade() -> void:
	var step := settings.left_fade_per_minute * settings.tick / 60.0
	for building: Node3D in _bar:
		var before: float = _bar[building]
		if has_fixer(building) or _kept.has(building) or before <= 0.0 or before >= 1.0:
			continue
		_bar[building] = maxf(before - step, 0.0)
		if roundi(before * 100.0) != roundi(_bar[building] * 100.0):
			changed.emit(building)


## What a saved city keeps of this (Saving): the bars, and where every Fixer is and at what.
func to_save() -> Dictionary:
	var bars := {}
	for building: Node3D in _bar:
		bars[districts.index_of(building)] = _bar[building]
	var jobs := {}
	for building in _jobs:
		var job := _jobs[building]
		jobs[districts.index_of(building)] = {"fixer": job.fixer.id,
				"action": actions_at(building).find(job.doing), "left": job.left}   # -1: waiting
	var told := {}
	for building: Node3D in _told:
		told[districts.index_of(building)] = _told[building]
	return {"bars": bars, "jobs": jobs, "kept": _kept.keys().map(districts.index_of), "told": told,
			"worked": _worked.keys().map(districts.index_of), "let_in": _let_in.values(),
			"let_in_at": _let_in.keys().map(districts.index_of), "knows_carrying": knows_carrying}


## Back to a saved city: after Population, whose Fixers stand where they stood.
func from_save(saved: Dictionary) -> void:
	knows_carrying = saved.get("knows_carrying", false)
	for i: int in saved.bars:
		_bar[districts.buildings[i]] = saved.bars[i]
	var told: Dictionary = saved.get("told", {})
	for i: int in told:
		_told[districts.buildings[i]] = told[i]
	for i: int in saved.get("kept", []):
		_kept[districts.buildings[i]] = true
	for i: int in saved.get("worked", []):
		_worked[districts.buildings[i]] = true
	var let_in_at: Array = saved.get("let_in_at", [])
	for k in let_in_at.size():
		_let_in[districts.buildings[let_in_at[k]]] = saved.let_in[k]
	for i: int in saved.jobs:
		var was: Dictionary = saved.jobs[i]
		var building := districts.buildings[i]
		var who := population.residents[was.fixer]
		if not is_instance_valid(who.body):
			continue
		_assign(who, building)
		var actions := actions_at(building)
		if was.action >= 0 and was.action < actions.size():
			_jobs[building].doing = actions[was.action]
			_jobs[building].left = was.left
