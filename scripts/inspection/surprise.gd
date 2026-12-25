class_name Surprise
extends Node
## The other thing to do with an inspector in the hand: set him down (not throw him) at the door of a
## closed office beside a block that counts for you. He looks at his list, shrugs and inspects his own
## people. Those are busy with him from then on, and one house of that block signs at once, whatever it
## wants or the pull is. Once for each office, and not before
## the first block is won, as the first inspectors are there to be thrown. The clerk of an appeal knows better.

## The hand lifted somebody who could be set down at one of the `offices()`, or let go of him.
signal changed
## He goes in at the door of `office`,
signal goes_in(office: Node3D)
## and is inside.
signal went_in(office: Node3D)
## He was set down at the door of `office`, which can't take him (`why_not`).
signal turned_away(office: Node3D)
## He was set down at another house of the block of `office`, which would have him.
signal pointed_out(office: Node3D)

const S: SurpriseSettings = preload("res://data/surprise.tres")

@export var districts: Districts
@export var inspectors: Inspectors
@export var pull: Pull
@export var hand: GodHand

## The offices where one is.
var used: Array[int] = []

var _going: Dictionary[int, float] = {}   # an office he is walking into -> seconds until he is in
var _doors: Array[Node3D] = []             # those that can be had, while one is on the hand
var _shut: Array[Node3D] = []              # and those that can't, and say why
var _timer := 0.0
var _has_led := false   # one has walked past such a door, so that it is seen early


func _ready() -> void:
	hand.lifted.connect(_on_lifted)
	hand.released.connect(_on_released)
	hand.emptied.connect(_close_doors, CONNECT_DEFERRED)   # the city may be on its way out too
	inspectors.sent.connect(_lead_past)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = S.tick
	for key: int in _going.keys():
		_going[key] -= S.tick
		if _going[key] <= 0.0:
			_going.erase(key)
			_get_in(key)
	set_physics_process(not _going.is_empty())


## The offices where the one on the hand can be set down; empty while there is none.
func offices() -> Array[Node3D]:
	return _doors


## Is somebody on the hand of whom the doors know what to say.
func is_on() -> bool:
	return not _doors.is_empty() or not _shut.is_empty()


## The one of them he would go into now, or null.
func near() -> Node3D:
	var at := _nearest()
	return at if _doors.has(at) else null


## The one he is held at that can't take him, or null.
func near_shut() -> Node3D:
	var at := _nearest()
	return at if _shut.has(at) else null


## Why `office` can't take him; "" when it can, or when there is nothing to say.
func why_not(office: Node3D) -> String:
	var key := districts.index_of(office)
	var block := districts.block_of(key)
	if districts.settled_count() < S.from_blocks or districts.state_of(block) != Districts.State.CLOSED or _can_go(key):
		return ""
	return S.had_theirs if used.has(key) else S.not_yet if not districts.borders_open(block) else ""


## The one of `offices()` nearest to the hand; there must be one.
func nearest() -> Node3D:
	return _doors.reduce(func(a: Node3D, b: Node3D) -> Node3D:
		return b if b.global_position.distance_squared_to(hand.over()) < a.global_position.distance_squared_to(hand.over()) else a)


func _nearest() -> Node3D:
	var all := _doors + _shut
	if all.has(hand.pointed_part):
		return hand.pointed_part
	var best: Node3D = null
	var least := S.reach
	for office in all:
		var far := BuildingBox.door_of(office).distance_to(hand.over())
		if far < least:
			least = far
			best = office
	return best


func is_used(key: int) -> bool:
	return used.has(key)


## Is he still on his way in there.
func is_going(key: int) -> bool:
	return _going.has(key)


## Has the player an inspector to spend and an office for him: worth a line on the slip.
func can_be_told() -> bool:
	return not inspectors.out.is_empty() and used.is_empty() and Array(districts.keys).any(_can_go)


## Send `inspector` into `office`.
func let_in(inspector: Inspector, office: Node3D) -> void:
	var key := districts.index_of(office)
	used.append(key)
	_going[key] = S.goes_in
	var voice := Voice.of(inspector)
	inspectors.lose(inspector)
	inspector.go_in(BuildingBox.door_of(office), office.global_basis.z.normalized(), S)
	Voice.say_as(self, voice, Voice.one_of(S.neighbour_lines) if voice == &"neighbour" and used.size() > 1 else S.line, Voice.When.NOW)
	set_physics_process(true)
	goes_in.emit(office)


func _on_lifted(body: Node3D) -> void:
	if not body is Inspector or not inspectors.out.has(body):
		return
	_doors.clear()
	_shut.clear()
	for key in districts.keys:
		var office := districts.buildings[key]
		if _can_go(key):
			_doors.append(office)
		elif why_not(office) != "":
			_shut.append(office)
	if not _doors.is_empty() or not _shut.is_empty():
		changed.emit()


func _on_released(body: Node3D, speed: float) -> void:
	if speed <= 0.0 and body is Inspector and inspectors.out.has(body) and _is_too_early():
		_say_no.call_deferred()   # the last word, after his own
	if _doors.is_empty() and _shut.is_empty():
		return
	var office := near() if speed <= 0.0 else null
	var shut := near_shut() if speed <= 0.0 else null
	var meant := _office_near_by() if speed <= 0.0 else null
	_close_doors()
	if office and body is Inspector:
		let_in(body as Inspector, office)
	elif shut:
		turned_away.emit(shut)
	elif meant:
		_say_not_mine.call_deferred(body)
		pointed_out.emit(meant)


## The office that would take him, when he hangs over another house of its block; else null.
func _office_near_by() -> Node3D:
	var index := districts.index_of(hand.pointed_part) if hand.pointed_part else -1
	if index < 0:
		return null
	var office := districts.buildings[districts.office_of(districts.block_of(index))]
	return office if _doors.has(office) else null


func _say_not_mine(who: Node3D) -> void:
	Voice.say(who, S.not_mine, Voice.When.NOW)


func _close_doors() -> void:
	if not _doors.is_empty() or not _shut.is_empty():
		_doors.clear()
		_shut.clear()
		changed.emit()


## Before the first block is won: was he set down at the door of an office of theirs all the same.
func _is_too_early() -> bool:
	return districts.settled_count() < S.from_blocks and Array(districts.keys).any(func(key: int) -> bool:
		return districts.state_of(districts.block_of(key)) == Districts.State.CLOSED \
				and BuildingBox.door_of(districts.buildings[key]).distance_to(hand.over()) < S.reach)


## The first one after a block is won goes by the door of an office that would take him, when that is hardly
## longer than his own way.
func _lead_past(inspector: Inspector, from: Node3D) -> void:
	if _has_led or not used.is_empty() or districts.settled_count() < S.from_blocks:
		return
	var city := districts.city
	var start := city.nearest_node(inspector.global_position)
	var goal := BuildingBox.door_of(inspector.building)
	var least := city.way_length(start, goal) * S.longer_way
	var by := Vector3.INF
	for key in districts.keys:
		if not _can_go(key) or districts.buildings[key] == from:
			continue
		var door := BuildingBox.door_of(districts.buildings[key])
		var metres := city.way_length(start, door) + city.way_length(city.nearest_node(door), goal)
		if metres <= least:
			least = metres
			by = door
	if by.is_finite():
		_has_led = true
		inspector.head_for(city, goal, by)


func _say_no() -> void:
	Voice.say_as(self, &"city_hall", S.too_early, Voice.When.NOW)


func _can_go(key: int) -> bool:
	return districts.settled_count() >= S.from_blocks and not used.has(key) and districts.can_be_visited(key)


## He is in, and next door they take heart.
func _get_in(key: int) -> void:
	var office := districts.buildings[key]
	went_in.emit(office)
	if districts.state_of(districts.block_of(key)) == Districts.State.CLOSED:
		pull.sign_another(office)


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"used": used, "going": _going}


## Back to a saved city: after Pull.
func from_save(saved: Dictionary) -> void:
	used.assign(saved.get("used", []))
	_going.assign(saved.get("going", {}))
	set_physics_process(not _going.is_empty())
	changed.emit()
