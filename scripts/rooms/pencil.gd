class_name Pencil
extends Node
## Rooms put down before there is money for them: they stand in the building as a drawing
## (BuildingLayout.drawings) and take their places, and are built by themselves, one at a time:
## the next is whichever can be paid soonest, so a dear one never stops the cheap ones, or the
## one the player chose. For a moment after they took a room in the hand, or put one down, nothing is built. One line for all
## your buildings. The player takes a drawing away for nothing. What the Secretary remembers of the last headquarters
## (EarlyRooms) comes after all of that, in the order it was built there. The rooms of a whole house that repeats
## another's plan (HousePlan) wait in the same line, but its builders never spend the last money.

## The line, or what it waits for, changed.
signal changed
## `drawing` of building `index` was paid for and is `piece` now.
signal built(index: int, piece: BuildingLayout.Piece, drawing: BuildingLayout.Piece)

## The builders begin `plan` in building `index`.
signal house_drawn(index: int, plan: HousePlan)
## They were sent away from there.
signal stopped(index: int)

## A room in the line and the building it is drawn in.
class Plan:
	var index: int
	var drawing: BuildingLayout.Piece
	var by_builders := false   # one room of a whole house
	var remembered := false   # as it was in the last headquarters

	func _init(i: int, d: BuildingLayout.Piece, whole := false) -> void:
		index = i
		drawing = d
		by_builders = whole


@export var rooms: Rooms
@export var districts: Districts
@export var economy: Economy
@export var treasury: Treasury
@export var faith: Faith

## Who waits, in the order they were drawn.
var line: Array[Plan] = []
## The one the player chose to be next: all the money is kept for it. Or null.
var saving_for: Plan
## The player knows how: they have put a room down in pencil before.
var has_drawn := false
## The hand holds a room: for a moment the money is for that one.
var hand_full := false:
	set(value):
		hand_full = value
		_held = rooms.settings.pencil_holds if value else 0.0

var _next: Plan    # whose ticket says that it is next
var _houses: Dictionary[int, int] = {}   # building the builders are at -> how many rooms it will have
var _rest := 0.0   # seconds until it looks again
var _held := 0.0   # seconds the room in the hand still holds the line up
var _early := 0.0   # seconds before the first remembered room is built
var _is_building := false


func _ready() -> void:
	districts.building_lost.connect(_on_building_lost)
	rooms.placed.connect(func(_index: int, _piece: BuildingLayout.Piece) -> void:
		if hand_full and not _is_building:   # there may be another one of it
			_held = rooms.settings.pencil_holds)


func _physics_process(delta: float) -> void:
	_rest -= delta
	_held -= delta
	_early -= delta
	if _rest > 0.0 or line.is_empty() or _held > 0.0 or _is_early(next()):
		return
	_rest = rooms.settings.pencil_look
	if is_asking(next()):
		return
	var cost := price()
	if treasury.can_afford(cost.x) and faith.belief_pool >= cost.y:
		_rest = rooms.settings.pencil_gap
		_build(next())


## Why `kind` can't be pencilled in at `origin` of building `index`; "" when it can.
func why_not(index: int, kind: RoomKind, origin: Vector2i) -> String:
	var why := rooms.why_not_stand(index, kind, origin)
	return why_not_wait() if why == "" else why


## Why nothing more can wait in the line; "" when it can.
func why_not_wait() -> String:
	var most := rooms.settings.pencil_most
	return rooms.settings.pencil_full % most if line.filter(func(p: Plan) -> bool:
		return not p.by_builders and not p.remembered).size() >= most else ""


## Pencil `kind` in at the end of the line; null when it can't be done.
func draw(index: int, kind: RoomKind, origin: Vector2i) -> BuildingLayout.Piece:
	if why_not(index, kind, origin) != "":
		return null
	var drawing := rooms.layout_of(index).draw_in(kind, origin)
	line.append(Plan.new(index, drawing))
	next()   # the first one is, whatever is drawn after it
	has_drawn = true
	_tell(index)
	return drawing


## The builders come to building `index`: all of `plan` waits at the end of the line.
func draw_house(index: int, plan: HousePlan) -> bool:
	var layout := rooms.layout_of(index)
	if plan == null or layout.yours() > rooms.settings.plan_begun or not layout.drawings.is_empty():
		return false
	for room in plan.to_build():
		if rooms.why_not_stand(index, room.kind, room.origin) == "":
			line.append(Plan.new(index, layout.draw_in(room.kind, room.origin), true))
			_houses[index] = _houses.get(index, 0) + 1
	if not line.is_empty():
		next()
	if _houses.has(index):
		house_drawn.emit(index, plan)
	_tell(index)
	return _houses.has(index)


## `last` (as BuildingLayout keeps rooms) lies in building `index`, as far as it goes there: the cheapest first, so
## that nothing dear holds up the rest, and what sends people out at the end.
func remember(index: int, last: Array) -> void:
	var rooms_then := last.filter(func(room: Dictionary) -> bool: return rooms.settings.kind(room.kind) != null)
	rooms_then.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _comes_before(a, b))
	for room: Dictionary in rooms_then:
		var kind := rooms.settings.kind(room.kind)
		if rooms.why_not_stand(index, kind, room.origin) == "":
			line.append(Plan.new(index, rooms.layout_of(index).draw_in(kind, room.origin)))
			line[-1].remembered = true
	_early = rooms.settings.remembered_holds
	_tell(index)


func _comes_before(a: Dictionary, b: Dictionary) -> bool:
	var one := rooms.settings.kind(a.kind)
	var two := rooms.settings.kind(b.kind)
	if (one.sort == RoomKind.Sort.TRAINING) != (two.sort == RoomKind.Sort.TRAINING):
		return two.sort == RoomKind.Sort.TRAINING
	return one.money < two.money if one.money != two.money else a.age > b.age


## Is any of what waits in building `index` remembered from the last headquarters.
func is_remembered(index: int) -> bool:
	return line.any(func(p: Plan) -> bool: return p.index == index and p.remembered)


## The player sees what is remembered: soon the first of it is built.
func look_at_remembered() -> void:
	_early = minf(_early, rooms.settings.remembered_look)


## Rub out all that is remembered.
func forget() -> void:
	var all := line.filter(func(p: Plan) -> bool: return p.remembered)
	for plan: Plan in all:
		_drop(plan)
	if not all.is_empty():
		_tell(all[0].index)


## Are there builders at building `index`, or on their way.
func has_builders(index: int) -> bool:
	return _houses.has(index)


## How many rooms the builders have put up in building `index`, and how many it will have.
func built_in(index: int) -> Vector2i:
	var left := line.filter(func(p: Plan) -> bool: return p.index == index and p.by_builders).size()
	return Vector2i(_houses[index] - left, _houses[index]) if has_builders(index) else Vector2i.ZERO


## The builders leave building `index` as it is.
func stop_builders(index: int) -> void:
	for plan: Plan in line.filter(func(p: Plan) -> bool: return p.index == index and p.by_builders):
		_drop(plan)
	stopped.emit(index)
	_tell(index)


## Is the next one a room of building `index` there is no money or paperwork for.
func is_short_for(index: int) -> bool:
	return not line.is_empty() and next().index == index and wait().share < 1.0


## Take `drawing` away: it cost nothing.
func rub_out(drawing: BuildingLayout.Piece) -> void:
	var place := place_of(drawing)
	if place < 0:
		return
	var plan := line[place]
	if plan.by_builders:
		_houses[plan.index] -= 1
	_drop(plan)
	_tell(plan.index)


## `drawing` is the next to be built, and the money is kept for it until then.
func put_next(drawing: BuildingLayout.Piece) -> bool:
	var place := place_of(drawing)
	if place < 0 or next() == line[place] and not is_asking(line[place]):
		return false
	saving_for = line[place]
	_next = saving_for
	_tell(line[place].index)
	return true


## Seconds the room in the hand, or its being only remembered, still keeps `plan` from being built, which is paid for
## already; 0 when it waits for anything else.
func waits_for_hand(plan: Plan) -> int:
	var held := maxf(_held, _early if _is_early(plan) else 0.0)
	if held <= 0.0 or line.is_empty() or plan != next() or is_asking(plan) or wait(plan).share < 1.0:
		return 0
	return ceili(held)


## The one that is built next: what the player chose, or the one whose ticket says so. That is whichever
## can be paid soonest when the one before is up; from then on nothing passes it, unless it can never be paid.
func next() -> Plan:
	if saving_for:
		return saving_for
	if not line.has(_next) or wait(_next).seconds == INF or is_asking(_next) \
			or _next.remembered and line.any(_is_drawn_here):
		_next = _soonest()
	return _next


## Is it too late in the game for `plan` to be built without a word: then it asks, and a click says yes.
func is_asking(plan: Plan) -> bool:
	var to_go := StageProfile.now().blocks_to_win - districts.settled_count()
	return plan != saving_for and plan.drawing.kind.id == rooms.settings.pencil_late and to_go > 0 \
			and to_go <= rooms.settings.pencil_late_blocks


## Does `plan` still wait for the player to see it: it is remembered, and they didn't choose it.
func _is_early(plan: Plan) -> bool:
	return plan.remembered and plan != saving_for and _early > 0.0


func _is_drawn_here(plan: Plan) -> bool:
	return not plan.remembered


func _soonest() -> Plan:
	var drawn := line.filter(_is_drawn_here)
	if drawn.is_empty():   # in the order they were built there
		var sure := line.filter(func(p: Plan) -> bool: return not is_asking(p))
		return line[0] if sure.is_empty() else sure[0]
	var best: Plan = drawn[0]
	var least := INF if is_asking(best) else wait(best).seconds
	for plan: Plan in drawn.slice(1):
		if least <= 0.0:
			break
		var seconds := INF if is_asking(plan) else wait(plan).seconds
		if seconds < least:
			best = plan
			least = seconds
	return best


## Where in the line `drawing` is, from 0; -1 when it isn't.
func place_of(drawing: BuildingLayout.Piece) -> int:
	for k in line.size():
		if line[k].drawing == drawing:
			return k
	return -1


## The money and paperwork there must be for `plan`: its price, and what the builders leave you.
func price(plan := next()) -> Vector2:
	var kind := plan.drawing.kind
	return Vector2(rooms.money_of(kind), rooms.paperwork_of(kind))


## What `plan` still waits for.
func wait(plan := next()) -> Rooms.Wait:
	var cost := price(plan)
	return rooms.wait_of(cost.x, cost.y, economy.money_rate, economy.paperwork_rate)


## How far `plan` is, in words: "$430 of $800".
func sum_so_far(plan: Plan) -> String:
	var cost := price(plan)
	return SavingBar.sum_of(minf(faith.belief_pool, cost.y), cost.y, "{paper}") if wait(plan).for_paper \
			else SavingBar.sum_of(minf(treasury.money, cost.x), cost.x, "$")


## The same on a ticket: "$430/$800".
func sum_on_ticket(plan: Plan) -> String:
	var cost := price(plan)
	return rooms.settings.pencil_paper % [faith.belief_pool, cost.y] if wait(plan).for_paper \
			else rooms.settings.pencil_money % [minf(treasury.money, cost.x), cost.x]


func _build(plan: Plan) -> void:
	var drawing := plan.drawing
	_drop(plan)
	if rooms.place(plan.index, drawing.kind, drawing.origin):
		built.emit(plan.index, rooms.layout_of(plan.index).piece_at(drawing.cells()[0]), drawing)
	_tell(plan.index)


func _drop(plan: Plan) -> void:
	line.erase(plan)
	if saving_for == plan:
		saving_for = null
	rooms.layout_of(plan.index).drawings.erase(plan.drawing)
	if plan.by_builders and not line.any(func(p: Plan) -> bool: return p.index == plan.index and p.by_builders):
		_houses.erase(plan.index)


func _tell(index: int) -> void:
	rooms.changed.emit(index)
	changed.emit()


func _on_building_lost(index: int) -> void:
	for k in range(line.size() - 1, -1, -1):
		if line[k].index == index:
			_drop(line[k])
	changed.emit()


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	var out: Array[Dictionary] = []
	for plan in line:
		out.append({"building": plan.index, "kind": plan.drawing.kind.id, "origin": plan.drawing.origin,
				"of": _houses[plan.index] if plan.by_builders else 0, "remembered": plan.remembered})   # of so many rooms in the house
	return {"line": out, "early": _early, "drawn": has_drawn, "saving": line.find(saving_for), "next": line.find(_next)}


## Back to a saved city, after Rooms.
func from_save(saved: Dictionary) -> void:
	has_drawn = saved.get("drawn", false)
	while not line.is_empty():
		_drop(line[-1])
	for room: Dictionary in saved.get("line", []):
		var kind := rooms.settings.kind(room.kind)
		if kind and rooms.why_not_stand(room.building, kind, room.origin) == "":
			var of: int = room.get("of", 0)
			line.append(Plan.new(room.building, rooms.layout_of(room.building).draw_in(kind, room.origin), of > 0))
			line[-1].remembered = room.get("remembered", false)
			if of > 0:
				_houses[room.building] = of
	_early = saved.get("early", 0.0)
	var kept: int = saved.get("saving", -1)
	saving_for = line[kept] if kept >= 0 and kept < line.size() else null
	var first: int = saved.get("next", -1)
	_next = line[first] if first >= 0 and first < line.size() else null
	changed.emit()
