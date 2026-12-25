class_name Census
extends RefCounted
## Builds the city's residents once, when the city is ready: families with
## unique names in every home (at least min_residents_per_home each), an
## archetype by the kind of district they live in, and jobs.
## Population takes the result and runs the city with it.

var residents: Array[Resident] = []
var by_home: Dictionary = {}   # building -> Array[Resident]
var homes: Array[Node3D] = []
var offices: Array[Node3D] = []

var _people: PeopleSettings
var _archetypes: ArchetypeSettings
var _rng: RandomNumberGenerator
var _kind_at: Callable   # Vector3 -> the kind of district there (String)
var _used_names: Dictionary = {}   # full name -> true, so nobody shares a name
var _staff: Dictionary = {}        # office -> number of people working there


func _init(people: PeopleSettings, archetypes: ArchetypeSettings,
		rng: RandomNumberGenerator, kind_at: Callable) -> void:
	_people = people
	_archetypes = archetypes
	_rng = rng
	_kind_at = kind_at


## Sort `buildings` into homes and office towers, then fill them with people.
func take(buildings: Array[Node]) -> void:
	for b: Node3D in buildings:
		if _height(b) > _people.office_height:
			offices.append(b)
		else:
			homes.append(b)
	for home in homes:
		while (by_home.get(home, []) as Array).size() < _people.min_residents_per_home:
			_add_family(home, _people.family_size_max)
	while residents.size() < _people.resident_count:
		_add_family(homes[_rng.randi() % homes.size()], _people.resident_count - residents.size())


## Whoever signs for one of `houses` (the first who moved in) has a first name of his own among them, while there are
## names enough.
func tell_apart(houses: Array[Node3D]) -> void:
	var names := {}
	for house in houses:
		if not by_home.has(house):
			continue
		var who: Resident = by_home[house][0]
		var n := _people.first_names.find(who.first_name)
		while names.has(who.first_name) and names.size() < _people.first_names.size():
			n += 1
			who.first_name = _people.first_name(n)
		names[who.first_name] = true
		_used_names[who.full_name()] = true


func _set_home(r: Resident, building: Node3D) -> void:
	r.home = building
	if not by_home.has(building):
		by_home[building] = []
	(by_home[building] as Array).append(r)


## One more household moves into `home` (the Office's first followers).
func add_household(home: Node3D) -> void:
	_add_family(home, _people.family_size_max)


## A family of at most `max_size` moves into `home`.
func _add_family(home: Node3D, max_size: int) -> void:
	var last: String = _people.last_names[_rng.randi() % _people.last_names.size()]
	var size := mini(_rng.randi_range(_people.family_size_min, _people.family_size_max), max_size)
	var ids: Array[int] = []
	var kind: String = _kind_at.call(home.global_position)
	for n in size:
		var r := Resident.new()
		r.id = residents.size()
		r.last_name = last
		r.first_name = _unused_first_name(last)
		_give_archetype(r, kind)
		r.work = pick_work(r.archetype)
		r.color = Color.from_hsv(_rng.randf(), 0.45, 0.85)
		residents.append(r)
		_set_home(r, home)
		ids.append(r.id)
	for id in ids:
		var others := ids.duplicate()
		others.erase(id)
		residents[id].family = others


func _unused_first_name(last: String) -> String:
	var first := ""
	for _attempt in 20:
		first = _people.first_names[_rng.randi() % _people.first_names.size()]
		if not _used_names.has(first + " " + last):
			break
	_used_names[first + " " + last] = true
	return first


func _give_archetype(r: Resident, kind: String) -> void:
	var t := _archetypes.pick(kind, _rng)
	if t == null:
		t = _archetypes.archetypes[_rng.randi() % _archetypes.archetypes.size()]
	r.archetype = t


## Where someone of archetype `t` works: an office tower (the least staffed one,
## so every tower gets its people), a low building on the street, or nowhere.
func pick_work(t: ResidentArchetype) -> Node3D:
	match t.workplace:
		ResidentArchetype.Workplace.OFFICE:
			if offices.is_empty():
				return homes[_rng.randi() % homes.size()]
			var best := offices[0]
			for o in offices:
				if _staff.get(o, 0) < _staff.get(best, 0):
					best = o
			_staff[best] = _staff.get(best, 0) + 1
			return best
		ResidentArchetype.Workplace.STREET:
			return homes[_rng.randi() % homes.size()]
	return null


func _height(building: Node3D) -> float:
	for child in building.get_children():
		if child is CollisionShape3D and child.shape is BoxShape3D:
			return (child.shape as BoxShape3D).size.y
	return 0.0
