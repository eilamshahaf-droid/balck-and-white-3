class_name Training
extends Node
## The Rep Centers and the Secret Office. A new one runs a short course, faster under the
## god's hand, and then its Reps (or the Fixer) step out onto the street. They are there
## for as long as the room is open: when it closes or is taken out they go home, even in
## the middle of a job, and an opened one runs its course again.

## `count` people of `rank` came out of building `index`.
signal trained(index: int, rank: Resident.Rank, count: int)

const E: EconomySettings = preload("res://data/economy.tres")
const TICK := 0.25   # how often the course is looked at; what it takes is in E

## A course going on: the room and the building it is in.
class Course:
	var index := -1
	var piece: BuildingLayout.Piece

	func rank() -> Resident.Rank:
		return Resident.Rank.AGENT if piece.kind.fixers > 0 else Resident.Rank.MISSIONARY

	func left() -> float:
		return piece.course_left

	func progress() -> float:
		return 1.0 - piece.course_left / E.course_seconds


@export var rooms: Rooms
@export var districts: Districts
@export var population: Population
@export var hand: GodHand

var courses: Array[Course] = []
var _timer := 0.0


func _ready() -> void:
	rooms.placed.connect(_begin)
	rooms.room_reopened.connect(_begin)
	rooms.removed.connect(_end)
	rooms.restored.connect(_resume)
	districts.building_changed.connect(_on_building_changed)
	rooms.room_closed.connect(
			func(index: int, piece: BuildingLayout.Piece, _lack: StringName) -> void: _end(index, piece))


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or courses.is_empty():
		return
	_timer = TICK
	for course: Course in courses.duplicate():
		var watched := hand.pointed_part == districts.buildings[course.index]
		course.piece.course_left -= TICK * (E.attention if watched else 1.0)
		if course.piece.course_left <= 0.0:
			courses.erase(course)
			_send_out(course)


## How far the furthest course for `rank` is, 0..1; 0 when there is none.
func progress_for(rank: Resident.Rank) -> float:
	var best := 0.0
	for course in courses:
		if course.rank() == rank:
			best = maxf(best, course.progress())
	return best


## Seconds until the first course for `rank` sends its people out; 0 when there is none.
func seconds_for(rank: Resident.Rank) -> float:
	var left := INF
	for course in courses:
		if course.rank() == rank:
			left = minf(left, course.piece.course_left)
	return left if left < INF else 0.0


func _begin(index: int, piece: BuildingLayout.Piece) -> void:
	if piece.kind.sort != RoomKind.Sort.TRAINING:
		return
	piece.course_left = E.course_seconds
	_start_course(index, piece)


func _start_course(index: int, piece: BuildingLayout.Piece) -> Course:
	var course := Course.new()
	course.index = index
	course.piece = piece
	courses.append(course)
	return course


## City Hall took an office back, and everybody trained there is gone; with the office they
## start again.
func _on_building_changed(index: int, yours: bool) -> void:
	if not rooms.layouts().has(index):
		return
	for piece in rooms.layout_of(index).pieces:
		if not yours:
			_end(index, piece)
		elif piece.open and piece.units.is_empty() and not courses.any(
				func(c: Course) -> bool: return c.piece == piece):
			_begin(index, piece)


## A room taken out by mistake is back: its course goes on, and its people with it.
func _resume(index: int, piece: BuildingLayout.Piece) -> void:
	if not piece.open or piece.kind.sort != RoomKind.Sort.TRAINING:
		return
	var course := _start_course(index, piece)
	if piece.course_left <= 0.0:
		courses.erase(course)
		_send_out(course)


func _send_out(course: Course) -> void:
	var building := districts.buildings[course.index]
	for n in course.piece.kind.reps + course.piece.kind.fixers:
		var who := population.recruit(building)
		population.convert_to(who, course.rank())
		population.bring_out(who)
		course.piece.units.append(who)
	trained.emit(course.index, course.rank(), course.piece.units.size())


func _end(_index: int, piece: BuildingLayout.Piece) -> void:
	courses = courses.filter(func(c: Course) -> bool: return c.piece != piece)
	for who in piece.units:
		population.dismiss(who)
	piece.units.clear()


## What a saved city keeps of this (Saving): the people each training room keeps. How far
## a course is stands with its room.
func to_save() -> Array[Dictionary]:
	var saved: Array[Dictionary] = []
	for index in rooms.layouts():
		for piece in rooms.layout_of(index).pieces:
			if not piece.units.is_empty():
				saved.append({"building": index, "origin": piece.origin,
						"units": piece.units.map(func(r: Resident) -> int: return r.id)})
	return saved


## Back to a saved city: after Rooms and Population.
func from_save(saved: Array) -> void:
	for room: Dictionary in saved:
		for piece in rooms.layout_of(room.building).pieces:
			# Another room may have the same origin: a shape needn't cover its own.
			if piece.origin == room.origin and piece.kind.sort == RoomKind.Sort.TRAINING:
				for id: int in room.units:
					piece.units.append(population.residents[id])
	for index in rooms.layouts():
		for piece in rooms.layout_of(index).pieces:
			if piece.open and piece.course_left > 0.0:
				_start_course(index, piece)
