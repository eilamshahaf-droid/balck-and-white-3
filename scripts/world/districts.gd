class_name Districts
extends Node
## Knows the stage map's blocks (CityPlan units) and keeps who holds every building
## (index = CityPlan building index). Every block has an office building that controls it.
## Yours is open from the start, and its office is the headquarters; the others are closed
## and send inspectors. A closed block ends up taken (your Fixer opens its office and Reps
## take it: a second office, and its buildings sign over one by one) or free (its buildings
## come over by themselves to the pull of your homes: an ally, nothing to run). Campaigns
## and Pull do that work and tell it here. When enough of them are won the last one gives up by
## itself: nobody runs it any more, and the district is won.

signal layout_ready
## Building `index` is yours now.
signal building_changed(index: int, yours: bool)
## Building `index` came over to a block that is being freed.
signal building_joined(index: int)
## Building `index` is City Hall's again: its office took it back, or it left your free block.
signal building_lost(index: int)
## Building `index` of a block just freed asks you to plan its rooms. It stays theirs.
signal house_asked(index: int)
## You furnished house `index`, which had asked you in: it has a number now.
signal house_numbered(index: int)
## The house somebody left you (GiftHouse) stands there now.
signal gift_came(index: int)
## House `index` is being carried, or was set down again (Carriers): whatever hangs on it goes along.
signal house_moved(index: int)
## Block `block` has another state now.
signal block_changed(block: int, state: State)

enum State { CLOSED, OPEN, TAKEN, FREE, LEFT }

const S: DistrictSettings = preload("res://data/districts.tres")
## What an office holds that is no kind of room: the Fixer's fourth action (Breaches).
const ENVELOPE := &"envelope"

## Every building, by index.
var buildings: Array[Node3D] = []
## Each building's box (width, height, depth).
var sizes := PackedVector3Array()
## The office building of your own block.
var headquarters := -1
## The office buildings of the blocks that start closed: inspectors come out of them.
var keys := PackedInt32Array()
## The houses with somebody to ask you in, once their block is free (Rooms knows them).
var hosts := PackedInt32Array()
## The building a clerk of City Hall's is after (Appeals), or -1.
var appealed := -1
## The house that isn't on the map (GiftHouse), there or not yet; -1 in a district without one.
var gift := -1
## The house that came along from the district before (Carried), or -1.
var carried := -1
## The house next door that heard about you and asked you in before its block was won, or -1.
var heard := -1

var _gift_here := false
var _index := {}                   # building -> index
var _yours := PackedByteArray()
var _joined := PackedByteArray()   # per building: came over to a free block
var _asks := PackedByteArray()     # per building: theirs, and yours to plan
var _key_open := PackedByteArray() # per building: 1 once the Fixer opened it
var _state: Array[State] = []      # per block
var _was_won := PackedByteArray()  # per block: it was won once, what its office held is yours
var _number := PackedInt32Array()  # per building: which of your houses it was, 0 for none

@onready var city: City = get_parent()


func _ready() -> void:
	await city.ready  # the city builds its blocks in its own _ready, after ours
	_collect()
	layout_ready.emit()
	take(headquarters)
	if carried >= 0:
		_count_in(carried)
		house_numbered.emit(carried)


# --- The place ---

## The kind of district (DistrictSettings.kinds) at `p`: who lives there. Off the map, the
## start district's (the outskirts are its edge).
func kind_at(p: Vector3) -> String:
	return city.plan.districts[_district_at(p)].kind


## How well off the place `p` is (1 = average; the Slums are poor).
func wealth_at(p: Vector3) -> float:
	return S.wealth_of_kind(kind_at(p))


func index_of(building: Node3D) -> int:
	return _index.get(building, -1)


func block_count() -> int:
	return _state.size()


## The block building `index` stands in.
func block_of(index: int) -> int:
	return city.plan.buildings[index].unit


## The buildings of `block`, its office included.
func block_members(block: int) -> PackedInt32Array:
	return city.plan.units[block].buildings


## The office building of `block`.
func office_of(block: int) -> int:
	return city.plan.units[block].office


func is_office(index: int) -> bool:
	return office_of(block_of(index)) == index


## Is there an empty plot in `block` (Plots).
func has_plot(block: int) -> bool:
	return city.plan.units[block].plot_size != Vector2.ZERO


## Places in the grid of building `index`, stairs included.
func places_of(index: int) -> int:
	var b := city.plan.buildings[index]
	return b.columns * b.stairs.size()


# --- Who holds what ---

## The headquarters, or null before the map is there.
func start_building() -> Node3D:
	return buildings[headquarters] if headquarters >= 0 else null


func is_base(building: Node3D) -> bool:
	return headquarters >= 0 and buildings[headquarters] == building


func is_yours(index: int) -> bool:
	return _yours[index] == 1


func owns(building: Node3D) -> bool:
	var i := index_of(building)
	return i >= 0 and _yours[i] == 1


## Did the people of building `index` ask you to plan it: their block is free, or they heard of you (`hear`).
func asks(index: int) -> bool:
	return _asks[index] == 1 and (_joined[index] == 1 or index == heard and _yours[index] == 0)


## The ordinary house nearest to yours in a closed block next door has heard about you, and asks you in from the
## start. Its block counts it only once it signs, the last of all.
func hear() -> void:
	var from := buildings[headquarters].global_position
	var best := INF
	for i in buildings.size():
		var block := block_of(i)
		var away := buildings[i].global_position.distance_squared_to(from)
		if away < best and state_of(block) == State.CLOSED and borders_open(block) and not has_plot(block) \
				and not is_office(i) and not is_guest(i):
			best = away
			heard = i
	if heard >= 0:
		_asks[heard] = 1
		house_asked.emit(heard)


## Does building `index` wear your colours: gold leaf on the roof, banner and flag.
func wears_yours(index: int) -> bool:
	return index >= 0 and (_yours[index] == 1 or index == carried)


## Can you plan the rooms of building `index`: it is yours, it asked you, or somebody left it to you.
func plans(index: int) -> bool:
	return index >= 0 and (_yours[index] == 1 or asks(index) or index == gift and _gift_here or index == carried)


## Is building `index` the house that isn't on the map. City Hall doesn't know that you have it.
func is_gift(index: int) -> bool:
	return index >= 0 and index == gift


## Is building `index` the house that came along.
func is_carried(index: int) -> bool:
	return index >= 0 and index == carried


## Is building `index` one of the two that aren't on the map: it belongs to no block, City Hall never comes there,
## and it gets no more floors.
func is_guest(index: int) -> bool:
	return is_gift(index) or is_carried(index)


## Building `index` came along, and its licence isn't valid here before the first block is won: nothing is sold or
## pulls there. Once it was won it stays so.
func is_unlicensed(index: int) -> bool:
	return is_carried(index) and not has_won()


## House `index` stands at `to` now, with all that hangs on it (Carriers).
func move_house(index: int, to: Transform3D) -> void:
	buildings[index].global_transform = to
	house_moved.emit(index)


## That house stands in its yard from now on, for the hand and the camera too.
func bring_gift() -> void:
	if gift < 0 or _gift_here:
		return
	_gift_here = true
	var house := buildings[gift]
	house.visible = true
	house.add_to_group("buildings")
	for child in house.get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).disabled = false
	gift_came.emit(gift)


## Which of your houses building `index` is, in the order they came: the headquarters is 1.
## A house that asked you in gets one with the first room you put there. It keeps its number, even
## if it is lost and comes back; 0 before it was ever yours.
func number_of(index: int) -> int:
	return _number[index]


## What building `index` is called: by its office's name, by its number once it is yours, or by its address.
func name_of(index: int) -> String:
	var title := title_of(index)
	return title if title != "" else S.house_name % _number[index]


## The same, "" for a house of yours that has only its number.
func title_of(index: int) -> String:
	if index == headquarters:
		return S.headquarters_name
	if is_gift(index):
		return StageProfile.now().gift_house.title
	if is_key(index):
		return key_name(index)
	return "" if _number[index] > 0 and plans(index) else city.address_of(index)


## Its name with its number in front, if it has both.
func numbered_name(index: int) -> String:
	var title := title_of(index)
	return "%d   %s" % [_number[index], title] if title != "" and _number[index] > 0 and plans(index) else name_of(index)


func converted_buildings() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for i in buildings.size():
		if _yours[i] == 1:
			out.append(buildings[i])
	return out


## The buildings whose rooms you plan: yours, and those that asked.
func planned_buildings() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for i in buildings.size():
		if plans(i):
			out.append(buildings[i])
	return out


func state_of(block: int) -> State:
	return _state[block]


## Buildings of `block` sign over to you: it is your own or taken.
func is_open(block: int) -> bool:
	return _state[block] == State.OPEN or _state[block] == State.TAKEN


## Offices of City Hall's you hold.
func taken_count() -> int:
	return _state.count(State.TAKEN)


## Blocks that started closed and are taken or free now.
func settled_count() -> int:
	var n := 0
	for state in _state:
		n += int(state == State.TAKEN or state == State.FREE)
	return n


## Enough blocks are won, and the last one has given up.
func is_won() -> bool:
	return _state.has(State.LEFT)


## The office that gave up, or -1.
func left_office() -> int:
	var block := _state.find(State.LEFT)
	return office_of(block) if block >= 0 else -1


## Is somebody still sitting in an office of City Hall's.
func has_closed() -> bool:
	return Array(keys).any(sends_inspectors)


## Does somebody sit in the office `index` who could walk over to you.
func sends_inspectors(index: int) -> bool:
	return _state[block_of(index)] == State.CLOSED and _joined[index] == 0


func freed_count() -> int:
	return _state.count(State.FREE)


## Does `block` border one of yours or a free one: the way in for the pull and the Fixer.
func borders_open(block: int) -> bool:
	for other in city.plan.units[block].next:
		if _state[other] != State.CLOSED:
			return true
	return false


## Can somebody of yours, or an inspector on your hand, be brought to office `index` for its neighbours to
## hear of: a shut one beside a block that counts, where you hold nothing yet.
func can_be_visited(index: int) -> bool:
	var block := block_of(index)
	return is_key(index) and not is_key_open(index) and state_of(block) == State.CLOSED \
			and borders_open(block) and not is_partly_yours(block)


## Why the neighbours of `block` can't hear of you yet: which block comes before it. "" when they can.
func why_not_yet(block: int) -> String:
	var before := first_before(block)
	return "" if before < 0 else S.not_yet % key_name(before)


## The office of the block to be won before `block`, the nearest of them; -1 when it can be won now.
func first_before(block: int) -> int:
	var best := -1
	var least := INF
	for other in blocks_before(block):
		var there := office_of(other)
		var far := buildings[there].global_position.distance_squared_to(buildings[office_of(block)].global_position)
		if far < least:
			best = there
			least = far
	return best


## The closed blocks that can be won now and lie on the shortest way to closed `block`, which can't.
func blocks_before(block: int) -> Array[int]:
	var found: Array[int] = []
	if block < 0 or _state[block] != State.CLOSED or borders_open(block):
		return found
	var seen: Array[int] = [block]
	var ring: Array[int] = [block]
	while found.is_empty() and not ring.is_empty():
		var next_ring: Array[int] = []
		for from in ring:
			for other: int in city.plan.units[from].next:
				if seen.has(other) or _state[other] != State.CLOSED:
					continue
				seen.append(other)
				next_ring.append(other)
				if borders_open(other):
					found.append(other)
		ring = next_ring
	return found


## The buildings of `block` that are yours or came over.
func block_held(block: int) -> int:
	var n := 0
	for i in block_members(block):
		n += maxi(_yours[i], _joined[i])
	return n


func is_joined(index: int) -> bool:
	return _joined[index] == 1


## Buildings that came over to `block`.
func joined_in(block: int) -> int:
	var n := 0
	for i in block_members(block):
		n += _joined[i]
	return n


# --- Changing hands ---

## Building `index` is yours from now on. The office of a closed block opens the block.
func take(index: int) -> void:
	if _yours[index] == 1:
		return
	_yours[index] = 1
	_count_in(index)
	building_changed.emit(index, true)
	var block := block_of(index)
	if _state[block] == State.CLOSED and is_office(index):
		for i in block_members(block):   # who had come over by himself signs over like the rest
			_joined[i] = 0
		_set_state(block, State.TAKEN)


## A room of yours stands in house `index`, which asked for it: from now on it can be found again.
func furnish(index: int) -> void:
	if asks(index) and _number[index] == 0:
		_count_in(index)
		house_numbered.emit(index)


func _count_in(index: int) -> void:
	if _number[index] == 0:
		_number[index] = Array(_number).max() + 1


## City Hall gets building `index` of a block you won back. The office of a taken block closes
## it: who signed over there stays with you. A free block lacks that one building.
func lose(index: int) -> void:
	var block := block_of(index)
	var taken := _state[block] == State.TAKEN
	if taken:
		_yours[index] = 0
		_key_open[index] = 0
	else:
		_joined[index] = 0
	_state[block] = State.CLOSED
	building_lost.emit(index)
	if taken:
		building_changed.emit(index, false)
	block_changed.emit(block, State.CLOSED)


## Was `block` ever won: City Hall may have it back since.
func was_won(block: int) -> bool:
	return _was_won[block] == 1


## Was any block ever won.
func has_won() -> bool:
	return _was_won.has(1)


## How many blocks counted for you once, also those City Hall took back.
func won_count() -> int:
	return _was_won.count(1)


## Are there buildings of yours in `block`.
func is_partly_yours(block: int) -> bool:
	return Array(block_members(block)).any(is_yours)


## Building `index` comes over; the last of its block frees it.
func join(index: int) -> void:
	if _joined[index] == 1:
		return
	_joined[index] = 1
	building_joined.emit(index)
	var block := block_of(index)
	if joined_in(block) == block_members(block).size():
		_set_state(block, State.FREE)
		_let_ask(block)


## The house of the freed `block` with somebody to ask you in asks for you, or else the
## ordinary one nearest to the headquarters.
func _let_ask(block: int) -> void:
	if has_plot(block):   # there the plot is what you may build
		return
	for i in block_members(block):
		if _asks[i] == 1:
			return
	var from := buildings[headquarters].global_position
	var first := -1
	for i in block_members(block):
		if hosts.has(i):
			first = i
			break
		if not is_office(i) and (first < 0 or buildings[i].global_position.distance_squared_to(from)
				< buildings[first].global_position.distance_squared_to(from)):
			first = i
	if first >= 0:
		_asks[first] = 1
		house_asked.emit(first)


# --- Key buildings: the offices of closed blocks ---

func is_key(index: int) -> bool:
	return keys.has(index)


## The Fixer has opened key building `index`: Reps can take it.
func is_key_open(index: int) -> bool:
	return _key_open[index] == 1


func open_key(index: int) -> void:
	_key_open[index] = 1


## The name on key building `index`'s sign.
func key_name(index: int) -> String:
	return StageProfile.now().key_name(keys.find(index))


## The office that holds the kind of room `id`, or the ENVELOPE, until its block is won, or -1.
func holder_of(id: StringName) -> int:
	for k in keys.size():
		if StageProfile.now().held_by(k) == id and held_at(keys[k]) != &"":
			return keys[k]
	return -1


## The kind of room the office `index` still holds, or the ENVELOPE; empty for none.
func held_at(index: int) -> StringName:
	var held := StageProfile.now().held_by(keys.find(index))
	return held if _was_won[block_of(index)] == 0 else &""


## What `block` is called: its office's name, or "Your block".
func block_name(block: int) -> String:
	return S.own_block if _state[block] == State.OPEN else key_name(office_of(block))


func _set_state(block: int, state: State) -> void:
	_state[block] = state
	_was_won[block] = 1
	block_changed.emit(block, state)
	if state != State.LEFT and settled_count() >= StageProfile.now().blocks_to_win:
		for other in _state.size():
			if _state[other] == State.CLOSED:
				_set_state(other, State.LEFT)


func _district_at(p: Vector3) -> int:
	var d := city.plan.district_at(Vector2(p.x, p.z))
	return d if d >= 0 else city.plan.start_district


func _collect() -> void:
	var n := city.building_nodes.size()
	for i in n:
		var b: Node3D = city.building_nodes[i]
		_index[b] = i
		buildings.append(b)
		sizes.append(BuildingBox.size_of(b))
		if city.plan.buildings[i].gift:
			gift = i
		if city.plan.buildings[i].carried:
			carried = i
	_yours.resize(n)
	_number.resize(n)
	_joined.resize(n)
	_asks.resize(n)
	_key_open.resize(n)
	_was_won.resize(city.plan.units.size())
	for unit in city.plan.units:
		_state.append(State.OPEN if unit.start else State.CLOSED)
		if unit.start:
			headquarters = unit.office
		else:
			keys.append(unit.office)


## What a saved city keeps of this (Saving): who holds every building and block.
func to_save() -> Dictionary:
	return {"yours": _yours, "joined": _joined, "key_open": _key_open, "state": _state,
			"number": _number, "asks": _asks, "was_won": _was_won, "heard": heard, "gift": _gift_here}


## Back to a saved city, from a new one: everything is set first, then told.
func from_save(saved: Dictionary) -> void:
	var before := _yours
	_yours = saved.yours
	_joined = saved.joined
	_key_open = saved.key_open
	_state.assign(saved.state)
	_number = saved.get("number", _number)   # a city filed before they had any counts them now
	_asks = saved.get("asks", _asks)
	heard = saved.get("heard", -1)
	for block in _state.size():
		_was_won[block] = int(_state[block] != State.CLOSED and _state[block] != State.OPEN)
	_was_won = saved.get("was_won", _was_won)
	for list: PackedByteArray in [_yours, _joined, _key_open, _asks]:
		list.resize(buildings.size())   # a city filed before it had the house that isn't on the map
	_number.resize(buildings.size())
	for i in buildings.size():
		if _yours[i] == 1:
			_count_in(i)
	for i in buildings.size():
		if _yours[i] != before[i]:
			building_changed.emit(i, true)
		if _joined[i] == 1:
			building_joined.emit(i)
		if asks(i):
			house_asked.emit(i)
	if saved.get("gift", false):
		bring_gift()
	for block in _state.size():
		if _state[block] in [State.TAKEN, State.FREE, State.LEFT]:
			block_changed.emit(block, _state[block])
		if _state[block] == State.FREE:   # in a city filed before they asked they do now
			_let_ask(block)
