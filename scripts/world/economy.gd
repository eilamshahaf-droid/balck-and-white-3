class_name Economy
extends Node
## Who lives and works in every building of yours, and what it all comes to a second.
## A plain place holds a few people who are only a number. A home fills in a minute, and
## holds half when its building lacks what it needs. People work in the building they
## live in: the room that earns the most for each worker is staffed first, and one short of people gives
## less in proportion. Rooms cost upkeep; when the money or the paperwork runs out, rooms
## that cost it close one by one, training first, then offices, then utilities, and stay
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
		RoomKind.Sort.UTILITY, RoomKind.Sort.SHOP, RoomKind.Sort.HOME]

## The worst thing a building is missing, as the sign on its roof says it.
enum Lack { NONE, MONEY, PAPERWORK, NEEDS, WORKERS, ROOMS }

## What one building comes to.
class Sum:
	## People in places with no room, and people who moved into homes.
	var plain := 0
	var residents := 0
	var working := 0
	var points := 0.0
	var money := 0.0
	var paperwork := 0.0
	var upkeep := 0.0
	var upkeep_paperwork := 0.0
	## Homes whose needs are not met, and workers its rooms could take (plan only).
	var homes_lacking := 0
	var jobs := 0


@export var districts: Districts
@export var rooms: Rooms
@export var treasury: Treasury
@export var faith: Faith

## Money and paperwork a second, net of upkeep; the points of all full homes.
var money_rate := 0.0
var paperwork_rate := 0.0
var points := 0.0
## Seconds until the holiday pay ends; INF while nobody noticed, 0 once it has.
var pay_left := INF

var _sums: Dictionary[int, Sum] = {}
var _timer := 0.0


func _ready() -> void:
	rooms.changed.connect(func(_index: int) -> void: _recount())
	districts.block_changed.connect(_on_block_changed)


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or districts.headquarters < 0:
		return
	_timer = S.tick
	if pay_left < INF and pay_left > 0.0:
		pay_left = maxf(pay_left - S.tick, 0.0)
		if pay_left <= 0.0:
			pay_ended.emit()
	for index in rooms.layouts():
		for piece in rooms.layout_of(index).pieces:
			if piece.kind.residents > 0 and piece.open and piece.moved_in < 1.0:
				piece.moved_in = minf(piece.moved_in + S.tick / S.fill_seconds, 1.0)
	_recount()
	_settle(MONEY)
	_settle(PAPERWORK)


## What building `index` comes to now.
func sum_of(index: int) -> Sum:
	return _sums.get(index, Sum.new())


## Is the headquarters still paying, and its rooms running for free.
func is_paying() -> bool:
	return pay_left > 0.0


## The people `kind` would find free to work in building `index` now, once everybody who
## earns more is at work.
func hands_for(index: int, kind: RoomKind) -> int:
	var free := _residents_to_be(index)
	for piece in rooms.layout_of(index).pieces:
		if piece.open and piece.kind.workers > 0 and piece.kind.earns() >= kind.earns():
			free -= piece.kind.workers
	return clampi(free, 0, kind.workers)


## What to know before `kind` is fitted into building `index`; "" when nothing.
func warning_for(index: int, kind: RoomKind) -> String:
	if kind.needs != &"" and not rooms.layout_of(index).has_open(kind.needs):
		return "Needs a %s: half empty without one" % rooms.settings.kind(kind.needs).title.to_lower()
	var hands := hands_for(index, kind)
	if hands >= kind.workers:
		return ""
	return "Nobody here to work in it" if hands == 0 \
			else "Only %d of %d workers live here" % [hands, kind.workers]


## What building `index` comes to once everybody has moved in, with the room `adding` in
## it and the piece `leaving` out of it (either may be null).
func plan(index: int, adding: RoomKind = null, leaving: BuildingLayout.Piece = null) -> Sum:
	var kinds: Array[RoomKind] = []
	for piece in rooms.layout_of(index).pieces:
		if piece.open and piece != leaving:
			kinds.append(piece.kind)
	if adding:
		kinds.append(adding)
	var sum := Sum.new()
	for kind in kinds:
		var lacking := kind.needs != &"" \
				and not kinds.any(func(k: RoomKind) -> bool: return k.id == kind.needs)
		sum.homes_lacking += int(lacking)
		sum.residents += housed_by(kind, lacking)
		sum.points += kind.points * (S.lacking_share if lacking else 1.0)
		sum.jobs += kind.workers
	sum.working = mini(sum.residents, sum.jobs)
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
	var hands := float(hands_for(index, kind)) / maxi(kind.workers, 1)
	return money_rate - upkeep_of(index, kind) + kind.makes_money * hands


## Paperwork a second there would be with `kind` in building `index` too.
func paperwork_after(index: int, kind: RoomKind) -> float:
	var hands := float(hands_for(index, kind)) / maxi(kind.workers, 1)
	return paperwork_rate - kind.upkeep_paperwork + kind.makes_paperwork * hands


## Homes in building `index` that wait for a room of kind `id`.
func homes_asking_for(index: int, id: StringName) -> int:
	return rooms.layout_of(index).pieces.filter(func(p: BuildingLayout.Piece) -> bool:
		return p.open and p.lacking and p.kind.needs == id).size()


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
	if layout.pieces.is_empty():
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


## The empty building to plan next, the nearest to the headquarters, while a mail room and a
## small apartment for it can be paid; -1 when there is none.
func next_to_plan() -> int:
	var mail := rooms.settings.kind(&"mail")
	if treasury.money < mail.money + rooms.settings.kind(&"small_apartment").money \
			or faith.belief_pool < mail.paperwork:
		return -1
	var from := districts.start_building().global_position
	var best := -1
	var best_d := INF
	for building in districts.converted_buildings():
		var index := districts.index_of(building)
		var d := building.global_position.distance_squared_to(from)
		if d < best_d and rooms.layout_of(index).pieces.is_empty():
			best_d = d
			best = index
	return best


## What building `index` is missing, in words, the worst first; empty when all is well.
func missing_in(index: int) -> PackedStringArray:
	var out := PackedStringArray()
	var layout := rooms.layout_of(index)
	var needs := {}
	var short := 0
	for piece in layout.pieces:
		if not piece.open:
			out.append("%s closed: open it again" % piece.kind.title)
		elif piece.lacking:
			needs[piece.kind.needs] = true
		short += _short_of(index, piece)
	for id: StringName in needs:
		out.append("Homes need a %s" % rooms.settings.kind(id).title.to_lower())
	if short > 0:
		out.append("%d worker%s missing: build homes here" % [short, "" if short == 1 else "s"])
	if layout.pieces.is_empty():
		out.append("Nothing built here yet")
	return out


## Workers an open room lacks that nobody moving in now will bring.
func _short_of(index: int, piece: BuildingLayout.Piece) -> int:
	if not piece.open or piece.kind.workers == 0 or piece.working >= piece.kind.workers:
		return 0
	var coming := _residents_to_be(index) - sum_of(index).residents
	return maxi(piece.kind.workers - piece.working - coming, 0)


## The people building `index` will house once every home is full.
func _residents_to_be(index: int) -> int:
	var n := 0
	for piece in rooms.layout_of(index).pieces:
		if piece.open:
			n += _room_in(piece)
	return n


## How many a home holds now: half when its needs are not met.
func _room_in(piece: BuildingLayout.Piece) -> int:
	return housed_by(piece.kind, piece.lacking)


## How many `kind` holds: half when its needs are not met, but never nobody.
func housed_by(kind: RoomKind, lacking: bool) -> int:
	if kind.residents == 0 or not lacking:
		return kind.residents
	return maxi(floori(kind.residents * S.lacking_share), 1)


func _on_block_changed(_block: int, _state: Districts.State) -> void:
	if pay_left < INF or districts.settled_count() == 0:
		return
	pay_left = S.notice_seconds
	if pay_left > 0.0:
		pay_noticed.emit(pay_left)
	else:
		pay_ended.emit()


## Count everybody again and find them work.
func _recount() -> void:
	points = 0.0
	money_rate = S.holiday_pay if is_paying() else 0.0
	paperwork_rate = 0.0
	for index in rooms.layouts():
		if not districts.is_yours(index):
			continue
		var sum := _count(index)
		_sums[index] = sum
		points += sum.points
		money_rate += sum.money - sum.upkeep
		paperwork_rate += sum.paperwork - sum.upkeep_paperwork
	changed.emit()


func _count(index: int) -> Sum:
	var sum := Sum.new()
	var layout := rooms.layout_of(index)
	sum.plain = layout.free_cells() * S.plain_per_place
	var jobs: Array[BuildingLayout.Piece] = []
	for piece in layout.pieces:
		piece.working = 0
		piece.living = 0
		if not piece.open:
			continue
		piece.lacking = piece.kind.needs != &"" and not layout.has_open(piece.kind.needs)
		if piece.kind.residents > 0:
			piece.living = floori(_room_in(piece) * piece.moved_in)
			sum.residents += piece.living
			if piece.is_full():
				sum.points += piece.kind.points * (S.lacking_share if piece.lacking else 1.0)
		if piece.kind.workers > 0:
			jobs.append(piece)
		sum.upkeep += upkeep_of(index, piece.kind)
		sum.upkeep_paperwork += piece.kind.upkeep_paperwork
	jobs.sort_custom(func(a: BuildingLayout.Piece, b: BuildingLayout.Piece) -> bool:
		return _first(a.kind) > _first(b.kind))
	var free := sum.residents
	for piece in jobs:
		piece.working = mini(piece.kind.workers, free)
		free -= piece.working
		var share := float(piece.working) / piece.kind.workers
		sum.money += piece.kind.makes_money * share
		sum.paperwork += piece.kind.makes_paperwork * share
	sum.working = sum.residents - free
	return sum


## Who gets workers first: utilities, then whatever earns the most for each worker.
func _first(kind: RoomKind) -> float:
	return INF if kind.sort == RoomKind.Sort.UTILITY else kind.earns()


## Money a second a room of `kind` in building `index` costs: nothing in the headquarters while the
## holiday pay runs.
func upkeep_of(index: int, kind: RoomKind) -> float:
	return 0.0 if is_paying() and index == districts.headquarters else kind.upkeep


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
		for piece in rooms.layout_of(index).pieces:
			var cost := upkeep_of(index, piece.kind) if what == MONEY else piece.kind.upkeep_paperwork
			if not piece.open or cost <= 0.0:
				continue
			if worst == null or _closes_before(piece.kind, worst.kind, what):
				worst = piece
				where = index
	if worst:
		rooms.close(where, worst, what)


## Training closes before offices and offices before utilities; of one sort, the dearest.
func _closes_before(a: RoomKind, b: RoomKind, what: StringName) -> bool:
	if a.sort != b.sort:
		return CLOSING.find(a.sort) < CLOSING.find(b.sort)
	return a.upkeep > b.upkeep if what == MONEY else a.upkeep_paperwork > b.upkeep_paperwork


## What a saved city keeps of this (Saving): the rest is counted again.
func to_save() -> Dictionary:
	return {"pay_left": pay_left}


## Back to a saved city: after Districts and Rooms.
func from_save(saved: Dictionary) -> void:
	pay_left = saved.pay_left
	_recount()
