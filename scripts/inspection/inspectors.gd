class_name Inspectors
extends Node3D
## City Hall's answer: a clerk on a timer. The first walks out at first_visit, then one
## every next_visit seconds (StageProfile), more at once the higher the exposure (the Fixer's actions and
## an office taken raise it). Each walks from the nearest office of a closed block to a
## building of yours and takes the paperwork he demands; with too little he takes what
## there is, and either way looks around for inspect_seconds, during which nobody comes
## over to you. The hand can lift him and throw him far away, which buys time (he lies a
## shorter while each throw); the third throw sends him home. City Hall learns from it: the
## more blocks are won, the newer the trick of all who come (Inspector.Look). Paperwork also buries the file, which lowers the exposure. A
## loud action of the Fixer's sends one to his door, and with no papers there the Fixer is
## sent back. When the last office gives up everybody out turns round, and nobody comes any more.

## An inspector left `from` (a key building).
signal sent(inspector: Inspector, from: Node3D)
## Building `building` of yours (or the Fixer at its door) showed papers worth `cost`.
signal papers_shown(building: Node3D, cost: float)
## There was too little paperwork at `building`: he took `taken`.
signal short_taken(building: Node3D, taken: float)
## An inspector began, and finished, looking around at building `building` of yours.
signal look_started(building: Node3D)
signal look_ended(building: Node3D)
## He has seen enough of a house of yours and leaves (Tapes).
signal left_house(inspector: Inspector)
## There was no paperwork: the Fixer was sent back from key building `building`.
signal fixer_caught(building: Node3D)
## The hand threw an inspector (or set him down somewhere).
signal thrown(inspector: Inspector)
## He comes down after that, at so many metres a second.
signal landed(inspector: Inspector, speed: float)
## Thrown once too often he goes back to his office.
signal sent_home(inspector: Inspector)
## He woke from the god's yawn, and that is enough for today.
signal shift_over(inspector: Inspector)
## He came down on a roof and sits there.
signal sat_on_roof(inspector: Inspector)
## A file went into the ground: less exposure.
signal file_buried
## So many files are in the ground now.
signal files_counted(n: int)
## An inspector ran out of patience at `at`.
signal gave_up(at: Vector3)

const I: InspectorSettings = preload("res://data/inspectors.tres")
## What `brings` says when no more of them come, but sooner.
const SOONER := -1
## Whom one who waits in his office is after, besides the Fixer: any house of yours, or an office.
const ANY := -1
const OFFICE := -2

@export var districts: Districts
@export var faith: Faith
@export var breaches: Breaches
@export var sills: Sills

## The inspectors out now.
var out: Array[Inspector] = []
## Seconds until the next inspectors walk out.
var next_in := StageProfile.now().first_visit

## Files buried so far (Graves).
var buried := 0

## Those who wait in their office until one of the others is home, and whom each is after: the
## building where the Fixer stands (its index), ANY, or an OFFICE.
var _waiting: Array[int] = []

var _timer := 0.0
var _learned := Inspector.Look.HAT

@onready var city: City = get_parent()


func _ready() -> void:
	districts.building_changed.connect(_on_building_changed)
	breaches.loud.connect(func(b: Node3D) -> void:
		_waiting.push_front(districts.index_of(b))
		_let_out())
	districts.block_changed.connect(func(_b: int, state: Districts.State) -> void:
		_learn()
		if state == Districts.State.LEFT:
			_call_off())


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or districts.buildings.is_empty():
		return
	_timer = I.tick
	if districts.has_closed():
		next_in -= I.tick
	if next_in <= 0.0:
		next_in = I.hurried_visit if is_hurried() else StageProfile.now().next_visit
		for n in at_once():
			_waiting.append(OFFICE if n == 0 and StageProfile.now().one_to_office else ANY)
	for inspector in out.duplicate():
		if inspector.is_asleep:
			continue
		if inspector.arrived:
			_at_door(inspector)
		elif inspector.lost or inspector.is_walking() and inspector.age > I.patience_seconds:   # never out of the hand
			gave_up.emit(inspector.global_position)
			_remove(inspector)
	_let_out()


## As many of those who wait walk out as there may be on the streets.
func _let_out() -> void:
	while out.size() < I.most_out and not _waiting.is_empty():
		var after: int = _waiting.pop_front()
		if after >= 0:
			if breaches.has_fixer(districts.buildings[after]):
				send_to(districts.buildings[after])
			continue
		var targets := _targets()
		if targets.is_empty():
			_waiting.clear()
			return
		if after == OFFICE:
			var offices := targets.filter(func(b: Node3D) -> bool: return districts.is_office(districts.index_of(b)))
			targets.assign(offices if not offices.is_empty() else targets)
		send_to(targets[randi() % targets.size()])
	if _waiting.size() > I.most_out:
		_waiting.resize(I.most_out)


## How many inspectors walk out together at `exposure`.
func at_once(exposure := faith.exposure) -> int:
	return mini(_called(exposure), I.most_out)


## `exposure` calls for so many; for more than there may be on the streets they come sooner.
func _called(exposure := faith.exposure) -> int:
	return StageProfile.now().at_once + floori(exposure * I.per_exposure)


## Do they come sooner than elsewhere, as no more of them can.
func is_hurried() -> bool:
	return _called() > I.most_out


## What `more` exposure would bring from then on: so many at a time, or SOONER than now; 0 when
## nothing changes.
func brings(more: float) -> int:
	var now := _called()
	var then := _called(minf(faith.exposure + more, 1.0))
	if then == now or now > I.most_out:
		return 0
	return mini(then, I.most_out) if now < I.most_out else SOONER


## Paperwork an inspector asks for: more for every building you hold.
func demand_cost(building: Node3D = null) -> float:
	var whole := StageProfile.now().demand + StageProfile.now().demand_per_building * districts.converted_buildings().size()
	return roundf(whole * (1.0 - sills.share_of(districts.index_of(building), &"cameras")))


## Why the file can't be buried now; "" when it can.
func why_not_bury() -> String:
	if faith.exposure <= 0.01:
		return "nothing to bury"
	return "" if faith.belief_pool >= I.bury_paperwork else "needs %d paperwork" % roundi(I.bury_paperwork)


## Would fewer of them come once it is buried, or not so soon.
func bury_helps() -> bool:
	var then := maxf(faith.exposure - I.bury_exposure, 0.0)
	return at_once(then) < at_once() or is_hurried() and _called(then) <= I.most_out


## Spend paperwork to lower the exposure.
func bury() -> bool:
	if why_not_bury() != "" or not faith.spend(I.bury_paperwork, &"bury"):
		return false
	buried += 1
	files_counted.emit(buried)
	faith.add_exposure(-I.bury_exposure)
	file_buried.emit()
	return true


## Is one of them looking around at a building of yours: nobody signs anything meanwhile.
func is_watching() -> bool:
	for inspector in out:
		if inspector.arrived and not inspector.is_asleep and districts.owns(inspector.building):
			return true
	return false


## Send one inspector to `building` now (a building of yours, or the Fixer at its door),
## from the key building nearest to it other than itself. Null when there is no key
## building left to send one.
func send_to(building: Node3D, look := _learned) -> Inspector:
	var from := _nearest_key(building)
	if from == null:
		return null
	var inspector := Inspector.new()
	inspector.dress(look)
	inspector.building = building
	inspector.thrown.connect(func() -> void: thrown.emit(inspector))
	inspector.landed.connect(func(speed: float) -> void: landed.emit(inspector, speed))
	inspector.sat_on_roof.connect(func() -> void: sat_on_roof.emit(inspector))
	inspector.had_enough.connect(_send_home.bind(inspector))
	add_child(inspector)
	inspector.global_position = BuildingBox.door_of(from)
	_give_place(inspector)
	inspector.head_for(city, BuildingBox.door_of(building))
	out.append(inspector)
	sent.emit(inspector, from)
	return inspector


## What the next one has on his head.
func next_wear() -> Inspector.Wear:
	match _learned:
		Inspector.Look.HELMET: return Inspector.Wear.HELMET
		Inspector.Look.NEIGHBOUR: return Inspector.Wear.NEIGHBOUR
	return Inspector.Wear.HAT


## What City Hall knows it doesn't forget, whatever block it gets back.
func _learn() -> void:
	var won := districts.settled_count()
	if won >= I.disguise_from:
		_learned = Inspector.Look.NEIGHBOUR
	elif won >= I.helmet_from:
		_learned = maxi(_learned, Inspector.Look.HELMET) as Inspector.Look


## Buildings of yours an inspector may walk to: not one another is after, and the
## headquarters only while it is all you have.
func _targets() -> Array[Node3D]:
	var found: Array[Node3D] = []
	for building in districts.converted_buildings():
		if not districts.is_base(building) and not _is_target(building):
			found.append(building)
	if found.is_empty() and not _is_target(districts.start_building()):
		found.append(districts.start_building())
	return found


## He asks for his paperwork once, and at a building of yours he then looks around for a
## while; the hand can lift him off the door, and he comes back for the rest of it.
func _at_door(inspector: Inspector) -> void:
	var b := inspector.building
	if districts.owns(b):
		if not inspector.asked:
			inspector.asked = true
			look_started.emit(b)
			_ask(inspector)
		inspector.inspecting_left -= I.tick
		if inspector.inspecting_left > 0.0:
			return
		look_ended.emit(b)
		left_house.emit(inspector)
	elif breaches.has_fixer(b):
		_ask(inspector)
	_remove(inspector)


func _ask(inspector: Inspector) -> void:
	var b := inspector.building
	var cost := demand_cost(b)
	inspector.took = minf(cost, faith.belief_pool)
	if faith.spend(cost, &"demand"):
		papers_shown.emit(b, cost)
	elif districts.owns(b):
		var taken := faith.belief_pool
		faith.spend(taken, &"demand")
		short_taken.emit(b, taken)
	else:
		breaches.caught(b)
		faith.add_exposure(-I.satisfied_exposure)
		fixer_caught.emit(b)


## He is nobody's business any more: he sits for a moment, and walks back.
func _send_home(inspector: Inspector) -> void:
	_let_go(inspector, _nearest_key(inspector), I.home_sits)
	sent_home.emit(inspector)


## He woke, and goes home (Yawns).
func end_shift(inspector: Inspector) -> void:
	if not out.has(inspector):
		return
	if inspector.arrived and districts.owns(inspector.building):
		look_ended.emit(inspector.building)
	_let_go(inspector, _nearest_key(inspector), 0.0)
	shift_over.emit(inspector)


## He is somebody else's from now on (Surprise).
func lose(inspector: Inspector) -> void:
	out.erase(inspector)
	inspector.remove_from_group("god_grabbable")


## Everybody out turns round and goes to the office that gave up, to hear why.
func _call_off() -> void:
	_waiting.clear()
	for inspector in out.duplicate():
		if inspector.arrived and districts.owns(inspector.building):
			look_ended.emit(inspector.building)
		_let_go(inspector, districts.buildings[districts.left_office()], 0.0)


func _let_go(inspector: Inspector, office: Node3D, sits: float) -> void:
	lose(inspector)
	inspector.go_home(city, BuildingBox.door_of(office) if office else inspector.global_position, sits)


func _remove(inspector: Inspector) -> void:
	out.erase(inspector)
	inspector.queue_free()


func _on_building_changed(index: int, yours: bool) -> void:
	if yours and districts.is_key(index):
		faith.add_exposure(I.take_exposure)


func _is_target(building: Node3D) -> bool:
	for inspector in out:
		if inspector.building == building:
			return true
	return false


## `who` stands at his door beside those who are after the same house, now on one side and now on
## the other, so that the hand can tell them apart.
func _give_place(who: Inspector) -> void:
	who.place = 0
	while out.any(func(i: Inspector) -> bool: return i.building == who.building and i.place == who.place):
		who.place += 1
	var steps := ceili(who.place / 2.0) * (1.0 if who.place % 2 == 1 else -1.0)
	who.aside = who.building.global_basis.x.normalized() * steps * I.stands_beside


## The office of a closed block nearest to `to`, and not `to` itself (the Fixer is at a key
## building's door: someone has to walk over from another).
func _nearest_key(to: Node3D) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for k in districts.keys:
		var b := districts.buildings[k]
		if b == to or not districts.sends_inspectors(k):
			continue
		var d := b.global_position.distance_squared_to(to.global_position)
		if d < best_d:
			best_d = d
			best = b
	return best


## What a saved city keeps of this (Saving): the timer, the file, and every inspector out
## with the building he is after.
func to_save() -> Dictionary:
	return {"next_in": next_in, "buried": buried, "learned": _learned, "waiting": _waiting,
			"out": out.map(func(inspector: Inspector) -> Dictionary:
				return {"building": districts.index_of(inspector.building),
						"walk": inspector.to_save()})}


## Back to a saved city: after Breaches, whose Fixer one of them may be after.
func from_save(saved: Dictionary) -> void:
	next_in = saved.next_in
	_learned = saved.get("learned", _learned)
	buried = saved.get("buried", 0)
	files_counted.emit(buried)
	_waiting.assign(saved.get("waiting", []))
	for one: Dictionary in saved.out:
		var inspector := send_to(districts.buildings[one.building], one.walk.get("look", _learned))
		if inspector:
			inspector.from_save(one.walk)
