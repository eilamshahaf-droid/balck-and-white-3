class_name Population
extends Node
## The city's people. Once the city is built, every building gets its residents (Census),
## each a `Resident` record with a name and an archetype; about one in residents_per_body
## walks the street as a `Citizen` body (Street), the rest are indoors. They are the crowd:
## who lives in your homes is a number (Economy).
##
## The people who matter one by one are the units the hand lifts: Reps (`Rank.MISSIONARY`)
## and the Fixer (`Rank.AGENT`). Training turns someone who lives in the building into one
## (`recruit`, `convert_to`) and sends them home again (`dismiss`). Set down by the hand at a
## building's door they go to work there (`canvasser_set_down`, which Campaigns answers, and
## `fixer_set_down`, which Breaches does). The Secretary (`priest`) stays at the
## headquarters. A change of rank is announced with `rank_changed`.

## `resident`'s rank changed (trained, sent home).
signal rank_changed(resident: Resident, old: Resident.Rank, new: Resident.Rank)
## The hand touched the Secretary, or set them down.
signal secretary_asked
## The game is set up: the Secretary is at the main Office, `building`.
signal cult_founded(building: Node3D)
## The hand set a Rep down at `building`, which is not yours.
signal canvasser_set_down(resident: Resident, building: Node3D)
## The hand set the Fixer down at `building`, which is not yours.
signal fixer_set_down(resident: Resident, building: Node3D)
## The hand set the Fixer down on the headquarters: he is to go nowhere.
signal fixer_kept(resident: Resident)

const U: UnitSettings = preload("res://data/units.tres")

@export var districts: Districts

## Every person, by id.
var residents: Array[Resident] = []
## The Secretary.
var priest: Resident
## Reps in all, and Fixers.
var missionary_count := 0
var agent_count := 0

var _by_home: Dictionary = {}     # building -> Array[Resident]
var _movable: Array[Resident] = []   # the Reps and Fixers
var _census: Census
var _street := Street.new()
var _rng := RandomNumberGenerator.new()
# Loaded at run time: a parse-time preload would load the element scripts before
# their class_name is registered and break the typed arrays.
var _people: PeopleSettings = load("res://data/people.tres")
var _archetypes: ArchetypeSettings = load("res://data/archetypes.tres")

@onready var city: City = get_parent()


func _ready() -> void:
	_rng.seed = 7
	add_child(Crowd.new())
	_street.set_down.connect(_on_set_down)
	_street.tapped.connect(func(c: Citizen) -> void:
		if c.resident == priest:
			secretary_asked.emit())
	add_child(_street)
	districts.building_changed.connect(_on_building_changed)
	# The city builds its blocks in its own _ready, which runs after ours.
	city.ready.connect(_populate, CONNECT_ONE_SHOT)


## The people of a building that is yours are with you (the crowd shows it).
func _on_building_changed(index: int, _yours: bool) -> void:
	for resident: Resident in _by_home.get(districts.buildings[index], []):
		if resident.rank == Resident.Rank.RESIDENT:
			convert_to(resident, Resident.Rank.BELIEVER)


func _populate() -> void:
	_census = Census.new(_people, _archetypes, _rng, districts.kind_at)
	_census.take(get_tree().get_nodes_in_group("buildings"))
	for block in city.plan.units.size():
		var houses: Array[Node3D] = []
		for i in districts.block_members(block):
			houses.append(city.building_nodes[i])
		_census.tell_apart(houses)
	residents = _census.residents
	_by_home = _census.by_home
	_street.fill(city, _by_home, residents)
	found_cult.call_deferred()


## The hand let go of someone. A Rep walks to the nearest house he can work on, the Fixer to the office he
## is set down at, the one he was sent to, or else the nearest he can go to (WayAhead shows which), unless it is
## on the headquarters; nobody else takes orders.
func _on_set_down(c: Citizen) -> void:
	var r := c.resident
	if r == priest:
		secretary_asked.emit()
	if not r.preaches() and r.rank != Resident.Rank.AGENT:
		return
	var p := c.global_position
	if nearest_of(p, [districts.start_building()], _people.set_down_reach):
		if r.rank == Resident.Rank.AGENT:
			fixer_kept.emit(r)
		return
	var building := bound_for(r, p, work_of(r))
	if building == null:   # nothing anywhere for him: say so about the house he stands at
		building = nearest_of(p, districts.buildings, _people.set_down_reach)
	if building == null or districts.owns(building) and districts.index_of(building) != districts.appealed:
		return
	if r.rank == Resident.Rank.AGENT:
		fixer_set_down.emit(r, building)
	else:
		canvasser_set_down.emit(r, building)


## Who speaks for the people in `building`; null when nobody lives there.
func head_of(building: Node3D) -> Resident:
	var people: Array = _by_home.get(building, [])
	return people[0] if not people.is_empty() else null


## Everybody of the family that speaks for `building`.
func family_of(building: Node3D) -> Array[Resident]:
	var out: Array[Resident] = []
	out.assign(_by_home.get(building, []))
	return out


## The resident whose body stands nearest `p` on the ground, within `radius`; null if none.
func resident_near(p: Vector3, radius: float) -> Resident:
	return _street.resident_near(p, radius)


## Set `r`'s rank (trained, lost) and announce it.
func convert_to(r: Resident, rank: Resident.Rank) -> void:
	var old := r.rank
	if old == rank:
		return
	r.rank = rank
	_count_ranks()
	rank_changed.emit(r, old, rank)


## Someone who lives in `building` and has nothing else to do, to be the next Rep or Fixer;
## when there is nobody, a new household moves in.
func recruit(building: Node3D) -> Resident:
	for r: Resident in _by_home.get(building, []):
		if r.rank <= Resident.Rank.BELIEVER:
			return r
	var before := residents.size()
	_census.add_household(building)
	residents = _census.residents
	return residents[before]


## `r` is a Rep or a Fixer no longer, whatever they were doing.
func dismiss(r: Resident) -> void:
	if _has_body(r):
		r.body.end_errand()
	convert_to(r, Resident.Rank.BELIEVER)


## Reps out on the street, at work or not.
func free_reps() -> Array[Resident]:
	return residents.filter(func(r: Resident) -> bool:
		return r.rank == Resident.Rank.MISSIONARY and _has_body(r))


## The bodies of Reps and Fixers out on the street.
func liftable() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for r in _movable:
		if _has_body(r):
			out.append(r.body)
	return out


## The Fixers: one for every open Secret Office.
func fixers() -> Array[Resident]:
	return residents.filter(func(r: Resident) -> bool: return r.rank == Resident.Rank.AGENT)


## The game starts here: one of the headquarters' residents is the Secretary.
func found_cult() -> void:
	var start := districts.start_building()
	if start == null:
		return
	var people: Array = _by_home.get(start, [])
	if people.is_empty():
		return
	priest = people[0]
	priest.color = U.color(Resident.Rank.HIGH_PRIEST)
	convert_to(priest, Resident.Rank.HIGH_PRIEST)
	priest.post = start
	bring_out(priest)
	cult_founded.emit(start)


## `r` comes out onto the street (if indoors) and heads for their post or home.
func bring_out(r: Resident) -> void:
	if r.body == null:
		_street.bring_out(r)
	if _has_body(r):
		r.body.move_out()


## A body walking the city; bodies leave the tree before the buildings when the game quits.
func _has_body(r: Resident) -> bool:
	return is_instance_valid(r.body) and r.body.is_inside_tree()


## The houses `r` can be sent to work at: every house for a Rep that signs over, or an office the Fixer
## opened; the offices still to be opened for the Fixer.
func work_of(r: Resident) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for i in districts.buildings.size():
		if _has_work(r, i):
			out.append(districts.buildings[i])
	return out


func _has_work(r: Resident, index: int) -> bool:
	if index == districts.appealed:
		return r.preaches()
	if districts.is_yours(index) or districts.is_guest(index):
		return false
	var block := districts.block_of(index)
	if r.preaches() and districts.is_open(block):
		return true
	return districts.state_of(block) == Districts.State.CLOSED and districts.is_key(index) \
			and districts.is_key_open(index) == r.preaches()


## Which house of `among` `r` walks to when he is let go at `p`, or null.
func bound_for(r: Resident, p: Vector3, among: Array[Node3D]) -> Node3D:
	var at := nearest_of(p, among, _people.set_down_reach if r.sent_to else INF)
	return at if at else r.sent_to


## The one of `among` that `p` is in or nearest to, no farther than `reach` from its walls;
## null if none.
static func nearest_of(p: Vector3, among: Array[Node3D], reach := INF) -> Node3D:
	var best: Node3D = null
	var best_d := reach
	for b in among:
		if b == null:
			continue
		# In the building's own frame, as it is turned to its street.
		var local := b.global_transform.affine_inverse() * p
		var at := Vector2(local.x, local.z)
		var size := BuildingBox.size_of(b)
		var half := Vector2(size.x, size.z) / 2.0
		var d := at.distance_to(at.clamp(-half, half))
		if d < best_d:
			best_d = d
			best = b
	return best


func _count_ranks() -> void:
	missionary_count = 0
	agent_count = 0
	_movable.assign(residents.filter(func(r: Resident) -> bool:
		return r.rank == Resident.Rank.MISSIONARY or r.rank == Resident.Rank.AGENT))
	for r in residents:
		missionary_count += int(r.rank == Resident.Rank.MISSIONARY)
		agent_count += int(r.rank == Resident.Rank.AGENT)


## What a saved city keeps of this (Saving): the Secretary, the Reps and the Fixers. The
## crowd is the same in every city, as it is counted from the same seed.
func to_save() -> Array[Dictionary]:
	var saved: Array[Dictionary] = []
	for r in residents:
		if r.rank <= Resident.Rank.BELIEVER:
			continue
		var one := {"id": r.id, "home": districts.index_of(r.home), "first": r.first_name,
				"last": r.last_name, "rank": r.rank}
		if _has_body(r):
			one.at = Vector2(r.body.global_position.x, r.body.global_position.z)
		saved.append(one)
	return saved


## Back to a saved city, from a new one: after Districts, which says what is yours.
func from_save(saved: Array) -> void:
	for one: Dictionary in saved:
		while residents.size() <= one.id:   # households that moved in for want of a recruit
			_census.add_household(districts.buildings[one.home])
			residents = _census.residents
		var r := residents[one.id]
		r.first_name = one.first
		r.last_name = one.last
		r.rank = one.rank
		bring_out(r)
		if one.has("at") and _has_body(r):
			r.body.global_position = Vector3(one.at.x, 0.0, one.at.y)
			r.body.resume_walking()
	_count_ranks()
