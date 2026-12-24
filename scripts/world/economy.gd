class_name Economy
extends Node
## Who lives and works in every building of yours, and what it all comes to a second.
## A plain place holds a few people who are only a number. A home fills in a minute, its
## points with it, and holds half when its building lacks what it needs. People work in the building they
## live in: the room that earns the most for each worker is staffed first, each job by the
## lowest level that can do it, and a room short of people gives less in proportion. Rooms cost upkeep; when the money or the paperwork runs out, rooms
## that cost it close one by one, training first, then offices, homes and utilities, and stay
## closed until the player opens them. At the start the headquarters pays a little by
## itself (the Secretary's holiday pay) and runs its own rooms for free, until City Hall
## notices that a block is missing.

## The people or the takings changed.
signal changed
## City Hall noticed: the holiday pay ends in `seconds`.
signal pay_noticed(seconds: float)
signal pay_ended

const S: EconomySettings = preload("res://data/economy.tres")
const MONEY := &"money"
const PAPERWORK := &"paperwork"
## The order rooms close in when their upkeep can't be paid.
const CLOSING: Array[RoomKind.Sort] = [RoomKind.Sort.TRAINING, RoomKind.Sort.OFFICE,
		RoomKind.Sort.HOME, RoomKind.Sort.UTILITY, RoomKind.Sort.SHOP]

## The worst thing a building is missing, as the sign on its roof says it.
enum Lack { NONE, MONEY, PAPERWORK, NEEDS, WORKERS, ROOMS }

## What one building comes to.
class Sum:
	## People in places with no room, and people who moved into homes.
	var plain := 0
	var residents := 0
	var working := 0
	var points := 0.0
	## The points once everybody has moved in.
	var points_to_be := 0.0
	var money := 0.0
	var paperwork := 0.0
	var upkeep := 0.0
	var upkeep_paperwork := 0.0
	## Of the residents, those who can do the level-2 jobs.
	var skilled := 0
	## Homes whose needs are not met, and workers its rooms could take (plan only).
	var homes_lacking := 0
	var jobs := 0


## People looking for work, or put to work: of level 1 (jobs for anybody) and of level 2.
class Hands:
	var plain := 0
	var skilled := 0

	func all() -> int:
		return plain + skilled

	## Put people to work in a room of `kind`: they are gone from here and come back as who
	## fills its jobs for anybody (`plain`) and its level-2 ones (`skilled`).
	func staff(kind: RoomKind) -> Hands:
		var jobs := Hands.new()
		jobs.skilled = mini(kind.skilled_workers, skilled)
		skilled -= jobs.skilled
		jobs.plain = mini(kind.workers, all())
		var low := mini(jobs.plain, plain)
		plain -= low
		skilled -= jobs.plain - low
		return jobs


@export var districts: Districts
@export var rooms: Rooms
@export var treasury: Treasury
@export var faith: Faith
@export var plots: Plots
@export var sills: Sills

## Money and paperwork a second, net of upkeep; the points of all homes, now and once
## everybody has moved in.
var money_rate := 0.0
var paperwork_rate := 0.0
var points := 0.0
var points_to_be := 0.0
## Seconds until the holiday pay ends; INF while nobody noticed, 0 once it has.
var pay_left := INF
## The player is in the city, not in the planner: City Hall's bill waits for that.
var in_city := true
## The headquarters has had its first rooms.
var fitted := false

var _notice_in := INF   # seconds in the city until City Hall notices; INF: too few blocks won yet
var _sums: Dictionary[int, Sum] = {}
var _timer := 0.0


func _ready() -> void:
	rooms.changed.connect(func(_index: int) -> void: recount())
	districts.block_changed.connect(_on_block_changed)


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or districts.headquarters < 0:
		return
	_timer = S.tick
	if _notice_in < INF and pay_left == INF and in_city:
		_notice_in -= S.tick
		if _notice_in <= 0.0:
			_notice()
	elif pay_left < INF and pay_left > 0.0:
		pay_left = maxf(pay_left - S.tick, 0.0)
		if pay_left <= 0.0:
			pay_ended.emit()
	for index in rooms.layouts():
		if not districts.plans(index):
			continue   # City Hall has it back: everything stands still
		for piece in rooms.layout_of(index).pieces:
			if piece.kind.residents > 0 and piece.runs() and piece.moved_in < 1.0:
				piece.moved_in = minf(piece.moved_in + S.tick / S.fill_seconds, 1.0)
	recount()
	_settle(MONEY)
	_settle(PAPERWORK)


## What building `index` comes to now.
func sum_of(index: int) -> Sum:
	return _sums.get(index, Sum.new())


## Everybody who lives in building `index`, planned by you or not.
func living_in(index: int) -> int:
	var sum := sum_of(index)
	if _sums.has(index):
		return sum.plain + sum.residents
	var layout := rooms.layout_of(index)
	return (layout.columns - 1) * layout.rows * S.plain_per_place


## Your shops that are open.
func open_shops() -> int:
	var n := 0
	for index in _sums:
		if districts.is_unlicensed(index):
			continue
		for piece in rooms.layout_of(index).pieces:
			n += int(piece.runs() and piece.kind.sort == RoomKind.Sort.SHOP)
	return n


## Is the headquarters still paying, and its rooms running for free.
func is_paying() -> bool:
	return pay_left > 0.0


## The people `kind` would find free to work in building `index` now, once everybody who
## earns more is at work, with the rooms `leaving` gone; with `idle_only` those nobody would miss.
func hands_for(index: int, kind: RoomKind, leaving: Array[BuildingLayout.Piece] = [], idle_only := false) -> Hands:
	var free := _hands_to_be(index, leaving)
	for other in _by_need(rooms.layout_of(index).pieces.filter(
			func(p: BuildingLayout.Piece) -> bool: return p.open and not leaving.has(p)).map(
			func(p: BuildingLayout.Piece) -> RoomKind: return p.kind)):
		if idle_only or _first(other) >= _first(kind):
			free.staff(other)
	return free.staff(kind)


## What to know before `kind` is fitted into building `index` in the place of `leaving`; ""
## when nothing.
func warning_for(index: int, kind: RoomKind, leaving: Array[BuildingLayout.Piece] = []) -> String:
	var missing := needs_of(index, kind)
	if missing != "":
		return "Needs %s: half empty without" % missing
	if not leaving.is_empty() and plan(index, kind, leaving).homes_lacking > plan(index).homes_lacking:
		return "Homes here need it"
	return ""


## What `kind` in building `index` in the place of `leaving` would make with the people who
## live there, and with all the workers it wants, in pictures: "+$0.6 now, $4.2 with 3{skilled}".
func makes_line(index: int, kind: RoomKind, leaving: Array[BuildingLayout.Piece] = []) -> String:
	if kind.seats() == 0 or kind.makes_money + kind.makes_paperwork <= 0.0:
		return ""
	var hands := hands_for(index, kind, leaving).all()
	if hands >= kind.seats():
		return RoomSigns.made(kind)
	return S.makes_words % [RoomSigns.made(kind, float(hands) / kind.seats()).replace("/s", ""),
			RoomSigns.made(kind).trim_prefix("+"), RoomSigns.wanted(kind)]


## The rooms `kind` needs that building `index` doesn't have open, in words; "" for none.
func needs_of(index: int, kind: RoomKind) -> String:
	var out := PackedStringArray()
	for id in kind.needs:
		if not rooms.layout_of(index).has_open(id):
			var room := rooms.settings.kind(id)
			out.append("a " + (room.called if room.called != "" else room.title.to_lower()))
	return " and ".join(out)


## Who comes in and what they pull once the utility `kind` stands in building `index` ("+2{person}  +40{pull}");
## "" while no home there waits for just this.
func gain_line(index: int, kind: RoomKind) -> String:
	if kind.sort != RoomKind.Sort.UTILITY or homes_asking_for(index, kind.id) == 0:
		return ""
	var now := plan(index)
	var then := plan(index, kind)
	var pull := roundi(then.points - now.points)
	return S.gain_words % [then.residents - now.residents, pull] if pull > 0 else ""


## What `piece` of building `index` earns with those who work in it now, its upkeep taken off (IconText):
## "$2.2/s"; with nobody there "$0, needs 7". "" for a room where nothing is earned.
func earns_line(index: int, piece: BuildingLayout.Piece) -> String:
	if districts.is_unlicensed(index) and piece.kind.seats() > 0:
		return S.shut_words
	if piece.working == 0 and piece.kind.seats() > 0:
		return S.needs_words % piece.kind.seats() if earns_with(index, piece, 1) == "" else S.nobody_words % piece.kind.seats()
	return earns_with(index, piece, piece.working)


## What the missing ones would make of it: "3 more: $3.8/s"; "" when nobody is missing.
func more_line(index: int, piece: BuildingLayout.Piece) -> String:
	if districts.is_unlicensed(index):
		return ""
	var missing := piece.kind.seats() - piece.working
	var then := earns_with(index, piece, piece.kind.seats())
	if missing <= 0:
		return ""
	var who := "%d{missing_skilled}" % missing if piece.skilled < piece.kind.skilled_workers else str(missing)
	return S.more_words % [who, then] if then != "" else S.needs_words % missing


## The same with `working` people in it.
func earns_with(index: int, piece: BuildingLayout.Piece, working: int) -> String:
	var share := float(working) / maxi(piece.kind.seats(), 1)
	if piece.kind.makes_money > 0.0:
		return "$%.1f/s" % maxf(piece.kind.makes_money * (1.0 + sills.share_of(index, &"air")) * share - bill_of(index, piece), 0.0)
	return "%.1f{paper}/s" % (piece.kind.makes_paperwork * share) if piece.kind.makes_paperwork > 0.0 else ""


## What building `index` comes to once everybody has moved in, with the room `adding` in
## it (it may be null) and the pieces `leaving` out of it.
func plan(index: int, adding: RoomKind = null, leaving: Array[BuildingLayout.Piece] = []) -> Sum:
	var kinds: Array[RoomKind] = []
	var costs := adding != null   # rooms from before you cost nothing until there is one of yours
	for piece in rooms.layout_of(index).pieces:
		if piece.open and not leaving.has(piece):
			kinds.append(piece.kind)
			costs = costs or not piece.tenant
	if adding:
		kinds.append(adding)
	var sum := sum_with(index, kinds, costs)
	if costs:
		for piece in rooms.layout_of(index).pieces:
			if piece.came and piece.open and not leaving.has(piece):
				sum.upkeep -= upkeep_of(index, piece.kind)
				sum.upkeep_paperwork -= piece.kind.upkeep_paperwork
	_add_sills(index, sum)
	return sum


## What rooms of `kinds` in building `index` come to together once everybody has moved in;
## without `costs` for no upkeep.
func sum_with(index: int, kinds: Array[RoomKind], costs := true) -> Sum:
	var sum := Sum.new()
	var there := {}
	for kind in kinds:
		there[kind.id] = true
	var free := Hands.new()
	for kind in kinds:
		var lacking := not there.has_all(kind.needs)
		sum.homes_lacking += int(lacking)
		_house(free, kind, housed_by(kind, lacking), lacking)
		sum.points += kind.points * (S.lacking_share if lacking else 1.0)
		sum.jobs += kind.seats()
		if costs:
			sum.upkeep += upkeep_of(index, kind)
			sum.upkeep_paperwork += kind.upkeep_paperwork
	sum.residents = free.all()
	sum.skilled = free.skilled
	for kind in _by_need(kinds):
		var staff := free.staff(kind).all()
		sum.working += staff
		sum.money += kind.makes_money * staff / kind.seats()
		sum.paperwork += kind.makes_paperwork * staff / kind.seats()
	return sum


## Would `kind` in building `index` leave hardly any money coming in.
func leaves_little(index: int, kind: RoomKind) -> bool:
	var after := money_after(index, kind)
	return after < money_rate and after < S.low_income


## Would `kind` in building `index` cost more a second than there is.
func runs_dry(index: int, kind: RoomKind) -> bool:
	return money_after(index, kind) < minf(money_rate, 0.0) \
			or kind.upkeep_paperwork > 0.0 and paperwork_after(index, kind) < 0.0


## Money a second there would be with `kind` in building `index` too.
func money_after(index: int, kind: RoomKind) -> float:
	var hands := float(hands_for(index, kind).all()) / maxi(kind.seats(), 1)
	return money_rate - upkeep_of(index, kind) - _bills_to_begin(index) + kind.makes_money * hands


## Paperwork a second there would be with `kind` in building `index` too.
func paperwork_after(index: int, kind: RoomKind) -> float:
	var hands := float(hands_for(index, kind).all()) / maxi(kind.seats(), 1)
	return paperwork_rate - kind.upkeep_paperwork + kind.makes_paperwork * hands


## Homes in building `index` that wait for a room of kind `id`.
func homes_asking_for(index: int, id: StringName) -> int:
	return rooms.layout_of(index).pieces.filter(func(p: BuildingLayout.Piece) -> bool:
		return p.open and p.lacking and p.kind.needs.has(id)).size()


## The headquarters' own upkeep, which it pays once the holiday pay ends.
func headquarters_bills() -> float:
	var bills := 0.0
	for piece in rooms.layout_of(districts.headquarters).pieces:
		if piece.open:
			bills += piece.kind.upkeep
	return bills


## The worst thing building `index` is missing.
func lack_of(index: int) -> Lack:
	var layout := rooms.layout_of(index)
	if layout.is_untouched():
		return Lack.ROOMS
	var worst := Lack.NONE
	for piece in layout.pieces:
		if not piece.open:
			return Lack.MONEY if piece.closed_for == MONEY else Lack.PAPERWORK
		if piece.lacking:
			worst = Lack.NEEDS
		elif worst == Lack.NONE and _short_of(index, piece) > 0:
			worst = Lack.WORKERS
	return worst


## Does building `index` have, one for one, rooms of the kinds `wanted`; any home will do for
## &"small_apartment".
func has_kinds(index: int, wanted: Array[StringName]) -> Array:
	var there := {}
	for piece in rooms.layout_of(index).pieces:
		there[&"small_apartment" if piece.kind.sort == RoomKind.Sort.HOME else piece.kind.id] = true
	return wanted.map(func(id: StringName) -> bool: return there.has(id))


## The headquarters until its first rooms are there; then the empty building to plan next, the
## nearest to it, while a mail room and a small apartment for it can be paid, or anything is drawn in pencil
## already: whoever draws needs no money for the next. -1 when there is none.
func next_to_plan() -> int:
	if not fitted:
		return districts.headquarters
	var mail := rooms.settings.kind(&"mail")
	var is_paid := treasury.money >= mail.money + rooms.settings.kind(&"small_apartment").money \
			and faith.belief_pool >= mail.paperwork
	if not is_paid and not districts.planned_buildings().any(func(b: Node3D) -> bool:
		return not rooms.layout_of(districts.index_of(b)).drawings.is_empty()):
		return -1
	var from := districts.start_building().global_position
	var best := -1
	var best_d := INF
	for building in districts.converted_buildings():
		var index := districts.index_of(building)
		var d := building.global_position.distance_squared_to(from)
		if d < best_d and rooms.layout_of(index).is_untouched() and rooms.layout_of(index).drawings.is_empty():
			best_d = d
			best = index
	return best


## What building `index` is missing but for its homes' needs, in words, the worst first; empty
## when all is well. City Hall's tape has a scrap of its own (TapeScraps).
func missing_in(index: int) -> PackedStringArray:
	var out := PackedStringArray()
	if districts.is_unlicensed(index):
		out.append(S.unlicensed_words)
	var layout := rooms.layout_of(index)
	var short := 0
	var short_skilled := 0
	for piece in layout.pieces:
		if not piece.open:
			out.append("%s closed: open it again" % piece.kind.title)
		var missing := _short_of(index, piece)
		short += missing
		short_skilled += mini(missing, piece.kind.skilled_workers - piece.skilled)
	if short_skilled > 0:
		out.append("%d{missing_skilled}missing: build better homes here" % short_skilled)
	elif short > 0:
		out.append("%d worker%s missing: build homes here" % [short, "" if short == 1 else "s"])
	if layout.is_untouched() and not districts.is_gift(index):
		out.append("You built nothing here yet")
	return out


## What the homes of building `index` lack, as pictures.
func missing_pictures(index: int) -> Array[UiIcon.Kind]:
	var needs: Array[StringName] = []
	for piece in rooms.layout_of(index).pieces:
		if piece.open:
			for id in piece.kind.needs:
				if not needs.has(id):
					needs.append(id)
	return RoomSigns.missing(needs, rooms.layout_of(index))


## How many don't live in building `index` because of that.
func staying_away(index: int) -> int:
	var n := 0
	for piece in rooms.layout_of(index).pieces:
		if piece.runs() and piece.lacking:
			n += piece.kind.residents - housed_by(piece.kind, true)
	return n


## The first room of building `index` with too few workers, or null.
func short_room(index: int) -> BuildingLayout.Piece:
	for piece in rooms.layout_of(index).pieces:
		if _short_of(index, piece) > 0:
			return piece
	return null


## How many workers building `index` lacks.
func short_count(index: int) -> int:
	var n := 0
	for piece in rooms.layout_of(index).pieces:
		n += _short_of(index, piece)
	return n


## Workers an open room lacks that nobody moving in now will bring.
func _short_of(index: int, piece: BuildingLayout.Piece) -> int:
	if not piece.runs() or piece.working >= piece.kind.seats():
		return 0
	var to_be := _hands_to_be(index)
	var sum := sum_of(index)
	var skilled := maxi(piece.kind.skilled_workers - piece.skilled - (to_be.skilled - sum.skilled), 0)
	return maxi(piece.kind.seats() - piece.working - (to_be.all() - sum.residents), skilled)


## The people building `index` will house once every home is full, with the rooms `leaving` gone.
func _hands_to_be(index: int, leaving: Array[BuildingLayout.Piece] = []) -> Hands:
	var hands := Hands.new()
	for piece in rooms.layout_of(index).pieces:
		if piece.open and not leaving.has(piece):
			_house(hands, piece.kind, _room_in(piece), piece.lacking)
	return hands


## `n` people of a home of `kind` look for work too.
func _house(hands: Hands, kind: RoomKind, n: int, lacking: bool) -> void:
	if kind.level > 1 and not (lacking and S.lacking_work_as_first):
		hands.skilled += n
	else:
		hands.plain += n


## The rooms of `kinds` people work in, those that get them first in front.
func _by_need(kinds: Array) -> Array[RoomKind]:
	var out: Array[RoomKind] = []
	for kind: RoomKind in kinds:
		if kind.seats() > 0:
			out.append(kind)
	out.sort_custom(func(a: RoomKind, b: RoomKind) -> bool: return _first(a) > _first(b))
	return out


## The points home `piece` gives once it is full: half when its needs are not met, and less when it came along.
func points_of(piece: BuildingLayout.Piece) -> float:
	return piece.kind.points * (S.lacking_share if piece.lacking else 1.0) * (S.came_pull if piece.came else 1.0)


## How many a home holds now: half when its needs are not met.
func _room_in(piece: BuildingLayout.Piece) -> int:
	return housed_by(piece.kind, piece.lacking)


## How many `kind` holds: half when its needs are not met, but never nobody.
static func housed_by(kind: RoomKind, lacking: bool) -> int:
	if kind.residents == 0 or not lacking:
		return kind.residents
	return maxi(floori(kind.residents * S.lacking_share), 1)


func _on_block_changed(_block: int, _state: Districts.State) -> void:
	if _notice_in == INF and districts.settled_count() >= S.notice_block:
		_notice_in = S.notice_after


## City Hall noticed that a block is missing.
func _notice() -> void:
	pay_left = S.notice_seconds
	if pay_left > 0.0:
		pay_noticed.emit(pay_left)
	else:
		pay_ended.emit()


## Count everybody again and find them work.
func recount() -> void:
	fitted = fitted or not has_kinds(districts.headquarters, S.first_rooms).has(false)
	points = 0.0
	points_to_be = 0.0
	money_rate = S.holiday_pay if is_paying() else 0.0
	paperwork_rate = 0.0
	for index in rooms.layouts():
		if not districts.plans(index):
			_sums.erase(index)
			continue
		var sum := _count(index)
		_sums[index] = sum
		points += sum.points
		points_to_be += sum.points_to_be
		money_rate += sum.money - sum.upkeep
		paperwork_rate += sum.paperwork - sum.upkeep_paperwork
	var visited := plots.recount()
	points += visited
	points_to_be += visited
	changed.emit()


func _count(index: int) -> Sum:
	var sum := Sum.new()
	var layout := rooms.layout_of(index)
	var shut := districts.is_unlicensed(index)   # they live there, and that is all
	sum.plain = layout.free_cells() * S.plain_per_place
	var jobs: Array[BuildingLayout.Piece] = []
	var free := Hands.new()
	for piece in layout.pieces:
		piece.working = 0
		piece.skilled = 0
		piece.living = 0
		if not piece.runs():
			continue
		piece.lacking = not layout.has_all(piece.kind.needs)
		if piece.kind.residents > 0:
			piece.living = floori(_room_in(piece) * piece.moved_in)
			_house(free, piece.kind, piece.living, piece.lacking)
			var whole := 0.0 if shut else points_of(piece)
			sum.points += whole * piece.living / _room_in(piece)
			sum.points_to_be += whole
		if piece.kind.seats() > 0:
			jobs.append(piece)
		sum.upkeep += bill_of(index, piece)
		sum.upkeep_paperwork += paper_bill_of(piece)
	jobs.sort_custom(func(a: BuildingLayout.Piece, b: BuildingLayout.Piece) -> bool:
		return _first(a.kind) > _first(b.kind))
	sum.residents = free.all()
	sum.skilled = free.skilled
	for piece in jobs:
		var staff := free.staff(piece.kind)
		piece.working = staff.all()
		piece.skilled = staff.skilled
		sum.working += piece.working
		var share := 0.0 if shut else float(piece.working) / piece.kind.seats()
		sum.money += piece.kind.makes_money * share
		sum.paperwork += piece.kind.makes_paperwork * share
	_add_sills(index, sum)
	return sum


## What hangs under its windows adds a little to a house.
func _add_sills(index: int, sum: Sum) -> void:
	var flowers := 1.0 + sills.share_of(index, &"flowers")
	sum.points *= flowers
	sum.points_to_be *= flowers
	sum.money *= 1.0 + sills.share_of(index, &"air")


## Who gets workers first: utilities, then whatever earns the most for each worker.
func _first(kind: RoomKind) -> float:
	return INF if kind.sort == RoomKind.Sort.UTILITY else kind.earns()


## Money a second a room of `kind` in building `index` costs: nothing in the headquarters while the
## holiday pay runs.
func upkeep_of(index: int, kind: RoomKind) -> float:
	return 0.0 if is_paying() and index == districts.headquarters else kind.upkeep


## Money a second `piece` of building `index` costs: the rooms that were there before you cost
## nothing until your first room stands beside them, and those that came along never do.
func bill_of(index: int, piece: BuildingLayout.Piece) -> float:
	return 0.0 if piece.came or rooms.layout_of(index).is_untouched() else upkeep_of(index, piece.kind)


## Paperwork a second `piece` costs.
func paper_bill_of(piece: BuildingLayout.Piece) -> float:
	return 0.0 if piece.came else piece.kind.upkeep_paperwork


## What the rooms from before you in building `index` begin to cost with your first room there.
func _bills_to_begin(index: int) -> float:
	var sum := 0.0
	var layout := rooms.layout_of(index)
	if layout.is_untouched():
		for piece in layout.pieces:
			sum += upkeep_of(index, piece.kind)
	return sum


## The takings of a round go into the pool of `what`; when it is empty and still owes, one
## room that costs it closes.
func _settle(what: StringName) -> void:
	var change := (money_rate if what == MONEY else paperwork_rate) * S.tick
	var pool := treasury.money if what == MONEY else faith.belief_pool
	if what == MONEY:
		treasury.settle(change, S.money_cap)
	else:
		faith.settle(change, S.paperwork_cap)
	if change < 0.0 and pool + change < 0.0:
		_close_one(what)


func _close_one(what: StringName) -> void:
	var worst: BuildingLayout.Piece = null
	var where := -1
	for index in rooms.layouts():
		if not districts.plans(index):
			continue
		for piece in rooms.layout_of(index).pieces:
			var cost := bill_of(index, piece) if what == MONEY else paper_bill_of(piece)
			if not piece.runs() or cost <= 0.0:
				continue
			if worst == null or _closes_before(piece.kind, worst.kind, what):
				worst = piece
				where = index
	if worst:
		rooms.close(where, worst, what)


## Training closes before offices, then homes, then utilities; of one sort, the dearest.
func _closes_before(a: RoomKind, b: RoomKind, what: StringName) -> bool:
	if a.sort != b.sort:
		return CLOSING.find(a.sort) < CLOSING.find(b.sort)
	return a.upkeep > b.upkeep if what == MONEY else a.upkeep_paperwork > b.upkeep_paperwork


## What a saved city keeps of this (Saving): the rest is counted again.
func to_save() -> Dictionary:
	return {"pay_left": pay_left, "notice_in": _notice_in, "fitted": fitted}


## Back to a saved city: after Districts and Rooms.
func from_save(saved: Dictionary) -> void:
	pay_left = saved.pay_left
	_notice_in = saved.get("notice_in", INF)
	fitted = saved.get("fitted", true)
	recount()
