class_name HousePlan
extends RefCounted
## A house you planned, as it would be in an empty one (or one just begun), whatever its size (PlanPhotos): the rooms that fit
## there, if need be in another place, those there is none for, what it all
## costs and what it would come to with everybody moved in. Nothing is built by it: Pencil does
## that.

## What it is the best of your houses at.
enum Why { EARNS, PULLS, LAST }

## The house whose plan it is; -1 for one of the district before (Carried).
var source := -1
var why := Why.EARNS
## The other house with those rooms pencilled in, in the order they would go up: what the homes
## need first, then homes, then the rest.
var layout: BuildingLayout
## What doesn't fit there.
var blocked: Array[BuildingLayout.Piece] = []
## What hangs under its windows and would find one there; paid last, and not part of the price.
var hung: Dictionary[Vector2i, SillKind] = {}
var money := 0.0       # the price
var paperwork := 0.0
var sum: Economy.Sum
var stood := 0.0       # seconds since its first room was built


func to_build() -> Array[BuildingLayout.Piece]:
	return layout.drawings


## Money a second, after the upkeep.
func earns() -> float:
	return sum.money - sum.upkeep


## The plans that could be repeated in the empty building `index`: the best earner, the one with
## the most points (first while money is nearly full) and the last one you planned, each house only once. One that loses money never lies first while there
## is one that doesn't.
static func all_for(index: int, rooms: Rooms, economy: Economy) -> Array[HousePlan]:
	var found: Array[HousePlan] = []
	for building in rooms.districts.planned_buildings():
		var from := rooms.districts.index_of(building)
		if from != index and not rooms.districts.is_gift(from) and _is_like(rooms.layout_of(from), rooms.districts.is_office(from), index, rooms):
			found.append(_repeat(rooms.layout_of(from), from, index, rooms, economy))
	for before: Dictionary in Carried.now().plans if Carried.now() else ([] as Array[Dictionary]):
		var there := BuildingLayout.new()
		there.from_save(before, rooms.settings)
		if _is_like(there, before.office, index, rooms):
			found.append(_repeat(there, -1, index, rooms, economy))
	found = found.filter(func(plan: HousePlan) -> bool: return not plan.to_build().is_empty())
	var out: Array[HousePlan] = []
	var is_rich := economy.treasury.money >= Economy.S.money_cap * rooms.settings.plan_pulls_from
	for best_at: Why in [Why.PULLS, Why.EARNS, Why.LAST] if is_rich else [Why.EARNS, Why.PULLS, Why.LAST]:
		var best: HousePlan = null   # no plan is the best earner here when none earns
		for plan in out + found:   # one that is there already wins a draw
			if best == null or plan._worth(best_at) > best._worth(best_at):
				best = plan
		if best and not out.has(best) and (best_at == Why.LAST or best._worth(best_at) > 0.0):
			best.why = best_at
			out.append(best)
	if out.is_empty():
		return out
	var last: HousePlan = out.reduce(func(a: HousePlan, b: HousePlan) -> HousePlan: return b if b.stood < a.stood else a)
	out = out.filter(func(plan: HousePlan) -> bool:   # one that brings just the same as the last says nothing
		return plan == last or not is_equal_approx(plan.earns(), last.earns()) \
				or not is_equal_approx(plan.sum.points, last.sum.points))
	return out.filter(func(plan: HousePlan) -> bool: return plan.earns() >= 0.0) \
			+ out.filter(func(plan: HousePlan) -> bool: return plan.earns() < 0.0)


func _worth(at: Why) -> float:
	match at:
		Why.EARNS: return earns()
		Why.PULLS: return sum.points
	return -stood


## How many of its rooms could be built at once with so much money and paperwork.
func built_now(has_money: float, has_paperwork: float, rooms_of: Rooms) -> int:
	var n := 0
	for room in to_build():
		has_money -= rooms_of.money_of(room.kind)
		has_paperwork -= rooms_of.paperwork_of(room.kind)
		if has_money < 0.0 or has_paperwork < 0.0:
			break
		n += 1
	return n


## The places crossed out (a sealed floor says so itself): the stairs or the tenant's room where a room should stand, or all of a
## room that can't stand there for another reason.
func crossed() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for piece in blocked:
		if piece.cells().any(func(c: Vector2i) -> bool: return c.x >= layout.columns or c.y >= layout.rows):
			continue   # that house was larger
		var taken := piece.cells().filter(func(c: Vector2i) -> bool:
			return not layout.is_place(c) or layout.piece_at(c) != null)
		if taken.any(func(c: Vector2i) -> bool: return layout.is_sealed(c.y)):
			continue
		for cell: Vector2i in piece.cells() if taken.is_empty() else taken:
			if not out.has(cell):
				out.append(cell)
	return out


## Has the house `a` rooms of yours that building `index` may have. A house with hardly anything in it is no plan.
static func _is_like(a: BuildingLayout, is_office: bool, index: int, rooms: Rooms) -> bool:
	return not rooms.districts.is_gift(index) and not a.is_untouched() \
			and is_office == rooms.districts.is_office(index) and a.filled() >= rooms.settings.plan_least


## The rooms of `like`, the house `from`, in building `index`.
static func _repeat(like: BuildingLayout, from: int, index: int, rooms: Rooms, economy: Economy) -> HousePlan:
	var plan := HousePlan.new()
	plan.source = from
	var there := rooms.layout_of(index)
	plan.layout = BuildingLayout.new()
	plan.layout.columns = there.columns
	plan.layout.rows = there.rows
	plan.layout.stairs = there.stairs
	plan.layout.seal = there.seal
	plan.layout.pieces = there.pieces.duplicate()
	var wanted := (like.pieces + like.drawings).filter(func(p: BuildingLayout.Piece) -> bool: return not p.tenant and p.origin.y >= 0)   # only one house has a cellar
	wanted.sort_custom(_goes_up_before)
	var has := there.pieces.filter(func(p: BuildingLayout.Piece) -> bool: return not p.tenant and not p.found).map(
			func(p: BuildingLayout.Piece) -> RoomKind: return p.kind)   # what the player put there is of the plan already
	for piece: BuildingLayout.Piece in wanted:
		plan.stood = maxf(plan.stood, piece.age)
		var kind := piece.kind
		if has.has(kind):
			has.erase(kind)
			continue
		if kind.sort == RoomKind.Sort.UTILITY and there.has_open(kind.id):   # a tenant's will do
			continue
		if rooms.why_not_stand(index, kind, piece.origin) != "":
			plan.blocked.append(piece)
			continue
		plan._take_in(kind, piece.origin, rooms)
	for piece: BuildingLayout.Piece in plan.blocked.duplicate():   # as good elsewhere
		var place := plan._place_for(piece.kind, index, rooms)
		if place.x >= 0:
			plan.blocked.erase(piece)
			plan._take_in(piece.kind, place, rooms)
	plan._add_needed(index, rooms)
	plan.layout.drawings.sort_custom(_goes_up_before)
	if from >= 0:
		plan.hung = economy.sills.fitting(index, from)
	var kinds: Array[RoomKind] = []
	kinds.assign((plan.layout.pieces + plan.layout.drawings).map(func(p: BuildingLayout.Piece) -> RoomKind: return p.kind))
	plan.sum = economy.sum_with(index, kinds)
	return plan


func _take_in(kind: RoomKind, origin: Vector2i, rooms: Rooms) -> void:
	layout.draw_in(kind, origin)
	money += rooms.money_of(kind)
	paperwork += rooms.paperwork_of(kind)


## What its homes need and that house had from its tenants, or not at all, goes where there is a place left.
func _add_needed(index: int, rooms: Rooms) -> void:
	var there := {}
	for piece in layout.pieces + layout.drawings:
		there[piece.kind.id] = true
	for piece: BuildingLayout.Piece in layout.pieces + layout.drawings:
		for need in piece.kind.needs:
			var kind := rooms.settings.kind(need)
			if there.has(need) or rooms.is_locked(kind):
				continue
			var place := _place_for(kind, index, rooms)
			if place.x >= 0:
				there[need] = true
				_take_in(kind, place, rooms)


## The first place in building `index` where nothing of this plan stands, from the top down: (-1, -1) for none.
func _place_for(kind: RoomKind, index: int, rooms: Rooms) -> Vector2i:
	for y in range(layout.rows - 1, -1, -1):
		for x in layout.columns:
			var origin := Vector2i(x, y)
			if layout.fits(kind, origin) and rooms.why_not_stand(index, kind, origin) == "":
				return origin
	return Vector2i(-1, -1)


static func _goes_up_before(a: BuildingLayout.Piece, b: BuildingLayout.Piece) -> bool:
	if _turn(a.kind) != _turn(b.kind):
		return _turn(a.kind) < _turn(b.kind)
	return a.origin.y < b.origin.y or a.origin.y == b.origin.y and a.origin.x < b.origin.x


static func _turn(kind: RoomKind) -> int:
	return 0 if kind.sort == RoomKind.Sort.UTILITY else (1 if kind.sort == RoomKind.Sort.HOME else 2)
