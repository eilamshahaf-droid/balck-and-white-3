class_name Rooms
extends Node
## The rooms inside every building of yours. A building is a grid of bays and floors (its
## size is in the stage map); a place with nothing in it is a plain flat. The player fits
## rooms of different shapes into it for money and paperwork. More floors make more rows.
## Who lives and works in them, and what they bring in, is Economy's.

## Building `index`'s rooms changed.
signal changed(index: int)
## `piece` was fitted into building `index` (after it was paid for).
signal placed(index: int, piece: BuildingLayout.Piece)
## `piece` of building `index` was taken out.
signal removed(index: int, piece: BuildingLayout.Piece)
## `piece` of building `index` closed because there is no `lack` (&"money" or
## &"paperwork") for its upkeep.
signal room_closed(index: int, piece: BuildingLayout.Piece, lack: StringName)
## The player opened `piece` of building `index` again.
signal room_reopened(index: int, piece: BuildingLayout.Piece)

## New kinds of room can be had: another block was settled, or the first Secret Office built.
signal kinds_opened

## Something there isn't enough for yet.
class Wait:
	## How much of it is there, 0 to 1, and the seconds the rest takes (INF: it won't come).
	var share := 1.0
	var seconds := 0.0
	var for_paper := false

	func _init(have: float, price: float, rate: float) -> void:
		if have < price:
			share = have / price
			seconds = (price - have) / rate if rate > 0.0 else INF


@export var districts: Districts
@export var treasury: Treasury
@export var faith: Faith
@export var decrees: Decrees

# Loaded at run time: its typed array holds custom resources.
var settings: RoomSettings = load("res://data/rooms.tres")

## The most blocks that were ever settled: what they opened stays open.
var reached := 0
## Kinds that were opened and not looked at yet: "new" in the palette.
var unseen: Array[RoomKind] = []

var _built := {}   # ids of the kinds that were ever fitted in (used as a set)
var _layouts: Dictionary[int, BuildingLayout] = {}   # building index -> its rooms


func _ready() -> void:
	districts.building_changed.connect(func(index: int, _yours: bool) -> void: changed.emit(index))
	districts.block_changed.connect(func(_b: int, _s: Districts.State) -> void: _open_kinds())
	decrees.decree_issued.connect(_on_decree_issued)


func _physics_process(delta: float) -> void:
	for index in _layouts:
		for piece in _layouts[index].pieces:
			piece.age += delta


## The buildings with rooms to look after (every one of yours that was looked at).
func layouts() -> Dictionary[int, BuildingLayout]:
	return _layouts


## The rooms of building `index` (made on first use).
func layout_of(index: int) -> BuildingLayout:
	if not _layouts.has(index):
		var plan := districts.city.plan.buildings[index]
		var layout := BuildingLayout.new()
		layout.columns = plan.columns
		layout.rows = plan.stairs.size()
		layout.stairs = plan.stairs.duplicate()
		_layouts[index] = layout
	return _layouts[index]


## Is `kind` on offer for building `index`: shops in ordinary buildings, offices and
## training in office buildings.
func offers(index: int, kind: RoomKind) -> bool:
	match kind.where:
		RoomKind.Where.ORDINARY: return not districts.is_office(index)
		RoomKind.Where.OFFICE: return districts.is_office(index)
	return true


## Is `kind` still to be opened, by settling blocks or by building another kind.
func is_locked(kind: RoomKind) -> bool:
	return kind.after_blocks > reached or kind.after_room != &"" and not _built.has(kind.after_room)


## Why `kind` can't go at `origin` in building `index`; "" when it can.
func why_not(index: int, kind: RoomKind, origin: Vector2i) -> String:
	if not districts.is_yours(index):
		return "not your building"
	if not offers(index, kind):
		return "only in an office building" if kind.where == RoomKind.Where.OFFICE \
				else "not in an office building"
	var layout := layout_of(index)
	if not layout.has_space(kind, origin):
		return "does not fit there"
	if not layout.stands_right(kind, origin):
		return "must be on the ground floor" if kind.ground == RoomKind.Ground.ON \
				else "not on the ground floor"
	return why_not_have(index, kind)


## Why building `index` can't have another `kind` anywhere; "" when it can.
func why_not_have(index: int, kind: RoomKind) -> String:
	if is_locked(kind):
		return kind.locked_words if kind.after_room != &"" else "after your first block"
	if kind.one_each and layout_of(index).pieces.any(
			func(p: BuildingLayout.Piece) -> bool: return p.kind == kind):
		return "one in each building"
	if not treasury.can_afford(kind.money):
		return "$%d short" % ceili(kind.money - treasury.money)
	if faith.belief_pool < paperwork_of(kind):
		return "%d paperwork short" % ceili(paperwork_of(kind) - faith.belief_pool)
	return ""


## Is there too little money or paperwork for `kind` now.
func is_too_dear(kind: RoomKind) -> bool:
	return not treasury.can_afford(kind.money) or faith.belief_pool < paperwork_of(kind)


## What is saved up for `kind` when so much comes in a second: whichever of its money and its
## paperwork takes longer.
func wait_for(kind: RoomKind, money_rate: float, paperwork_rate: float) -> Wait:
	var money := Wait.new(treasury.money, kind.money, money_rate)
	var paper := Wait.new(faith.belief_pool, paperwork_of(kind), paperwork_rate)
	paper.for_paper = true
	return paper if paper.seconds > money.seconds else money


## The paperwork `kind` costs now: the first office is free, or there would never be any.
func paperwork_of(kind: RoomKind) -> float:
	return 0.0 if kind.first_free and count(kind) == 0 else kind.paperwork


## Rooms of `kind` in all your buildings, closed ones too.
func count(kind: RoomKind) -> int:
	var n := 0
	for index in _layouts:
		for piece in _layouts[index].pieces:
			n += int(piece.kind == kind)
	return n


## Is there a place in building `index` where `kind` would fit now.
func has_place(index: int, kind: RoomKind) -> bool:
	return first_place(index, kind).x >= 0


## The first place `kind` goes in building `index`, from the ground floor up, or (-1, -1).
func first_place(index: int, kind: RoomKind) -> Vector2i:
	var layout := layout_of(index)
	for y in layout.rows:
		for x in layout.columns:
			if layout.fits(kind, Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## Fit `kind` into building `index` and pay for it. False when it can't be done.
func place(index: int, kind: RoomKind, origin: Vector2i) -> bool:
	if why_not(index, kind, origin) != "":
		return false
	var paperwork := paperwork_of(kind)
	treasury.spend_money(kind.money)
	faith.spend(paperwork, &"room")
	var piece := layout_of(index).add(kind, origin)
	piece.paid = kind.money
	piece.paid_paperwork = paperwork
	_count(index)
	placed.emit(index, piece)
	if not _built.has(kind.id):
		_built[kind.id] = true
		_announce(settings.kinds.filter(func(k: RoomKind) -> bool: return k.after_room == kind.id))
	return true


## Fit `kind` into the first place of building `index` it goes and pay for it.
func place_anywhere(index: int, kind: RoomKind) -> bool:
	var spot := first_place(index, kind)
	return spot.x >= 0 and place(index, kind, spot)


## A room taken out soon after it was placed pays all of its price back.
func is_fresh(piece: BuildingLayout.Piece) -> bool:
	return piece.age <= settings.regret_seconds


func money_back(piece: BuildingLayout.Piece) -> float:
	return piece.paid * (1.0 if is_fresh(piece) else settings.refund_share)


func paperwork_back(piece: BuildingLayout.Piece) -> float:
	return piece.paid_paperwork if is_fresh(piece) else 0.0


## Take out the room covering `cell` of building `index`; what it pays back comes back.
func remove(index: int, cell: Vector2i) -> bool:
	var layout := layout_of(index)
	var piece := layout.piece_at(cell)
	if piece == null:
		return false
	layout.pieces.erase(piece)
	treasury.add_money(money_back(piece))
	faith.give(paperwork_back(piece))
	_count(index)
	removed.emit(index, piece)
	return true


## `piece` of building `index` closes: there is no `lack` for its upkeep.
func close(index: int, piece: BuildingLayout.Piece, lack: StringName) -> void:
	piece.open = false
	piece.closed_for = lack
	_count(index)
	room_closed.emit(index, piece, lack)


## Why the closed `piece` can't be opened now; "" when it can.
func why_not_reopen(piece: BuildingLayout.Piece) -> String:
	var money := piece.kind.upkeep * settings.reopen_seconds
	var paperwork := piece.kind.upkeep_paperwork * settings.reopen_seconds
	if treasury.money < money:
		return "needs $%d in hand" % ceili(money)
	if faith.belief_pool < paperwork:
		return "needs %d paperwork in hand" % ceili(paperwork)
	return ""


func reopen(index: int, piece: BuildingLayout.Piece) -> bool:
	if piece.open or why_not_reopen(piece) != "":
		return false
	piece.open = true
	_count(index)
	room_reopened.emit(index, piece)
	return true


func _open_kinds() -> void:
	var settled := districts.settled_count()
	if settled <= reached:
		return
	var fresh := settings.kinds.filter(func(k: RoomKind) -> bool:
		return k.after_blocks > reached and k.after_blocks <= settled)
	reached = settled
	_announce(fresh)


## The kinds `fresh` can be had from now on.
func _announce(fresh: Array[RoomKind]) -> void:
	if not fresh.is_empty():
		unseen.append_array(fresh)
		kinds_opened.emit()


## A building with an open shop has its sign out.
func _count(index: int) -> void:
	decrees.show_shop(districts.buildings[index], layout_of(index).pieces.any(
			func(p: BuildingLayout.Piece) -> bool: return p.open and p.kind.sort == RoomKind.Sort.SHOP))
	changed.emit(index)


## More floors: more rows on top.
func _on_decree_issued(kind: StringName, building: Node3D) -> void:
	if kind != &"floors":
		return
	var index := districts.index_of(building)
	layout_of(index).add_floor()
	changed.emit(index)


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	var saved := {}
	for index in _layouts:
		saved[index] = _layouts[index].to_save()
	return {"layouts": saved, "reached": reached, "built": _built.keys(),
			"unseen": unseen.map(func(k: RoomKind) -> StringName: return k.id)}


## Back to a saved city: after Districts, which says what is yours, and Decrees.
func from_save(saved: Dictionary) -> void:
	reached = saved.get("reached", districts.settled_count())
	unseen.clear()
	for id: StringName in saved.get("unseen", []):
		unseen.append(settings.kind(id))
	_built.clear()
	for id: StringName in saved.get("built", []):
		_built[id] = true
	for index: int in saved.layouts:
		layout_of(index).from_save(saved.layouts[index], settings)
		for piece in _layouts[index].pieces:   # a city filed before this was kept
			_built[piece.kind.id] = true
		_count(index)
