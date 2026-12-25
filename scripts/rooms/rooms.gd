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
## `piece` is back in building `index` as it was: what took it out was undone.
signal restored(index: int, piece: BuildingLayout.Piece)
## The player opened `piece` of building `index` again.
signal room_reopened(index: int, piece: BuildingLayout.Piece)

## New kinds of room can be had: another block was settled, the first house came, or the first
## Secret Office was built.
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


## The last thing that can be undone: the rooms taken out, the one that took their place (or
## null), and what it all cost.
class Edit:
	var index := -1
	var taken: Array[BuildingLayout.Piece] = []
	var added: BuildingLayout.Piece
	var money := 0.0
	var paperwork := 0.0
	var age := 0.0


@export var districts: Districts
@export var treasury: Treasury
@export var faith: Faith
@export var decrees: Decrees
@export var seals: Seals

# Loaded at run time: its typed array holds custom resources.
var settings: RoomSettings = load("res://data/rooms.tres")

## The most blocks that were ever settled: what they opened stays open.
var reached := 0
## Kinds that were opened and not looked at yet: "new" in the palette.
var unseen: Array[RoomKind] = []

var _last: Edit
var _homes_asked := true   # `_home_fits` is out of date
var _home_fits := true
var _let_go := {}  # ids of the kinds an office held and holds no more (used as a set)
var _built := {}   # ids of the kinds that were ever fitted in (used as a set)
var _layouts: Dictionary[int, BuildingLayout] = {}   # building index -> its rooms


func _ready() -> void:
	districts.building_changed.connect(_on_building_changed)
	districts.hosts = PackedInt32Array(StageProfile.now().tenants.keys())
	districts.house_asked.connect(func(index: int) -> void:
		_let_tenants_stay(index)
		_count(index))
	districts.building_lost.connect(func(index: int) -> void: changed.emit(index))
	districts.block_changed.connect(_on_block_changed)
	decrees.decree_issued.connect(_on_decree_issued)
	seals.opened.connect(_on_seal_opened)
	districts.gift_came.connect(func(index: int) -> void:
		_let_tenants_stay(index)
		_count(index))
	districts.layout_ready.connect(func() -> void:
		if districts.carried >= 0:
			_count(districts.carried))
	seals.fell.connect(func(index: int, _turn: int) -> void:
		if _layouts.has(index):
			_layouts[index].seal = null)
	changed.connect(func(_i: int) -> void: _homes_asked = true)
	kinds_opened.connect(func() -> void: _homes_asked = true)


func _physics_process(delta: float) -> void:
	if _last:
		_last.age += delta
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
		layout.seal = seals.of(index)
		_layouts[index] = layout
		if districts.is_carried(index):
			layout.from_save(Carried.now().house.layout, settings)
	_layouts[index].cellar = settings.cellar_rows if index == districts.headquarters else 0
	return _layouts[index]


## Is `kind` on offer for building `index`: shops in ordinary buildings, offices and
## training in office buildings, and in the house somebody left you only what it takes.
func offers(index: int, kind: RoomKind) -> bool:
	if districts.is_gift(index) and not kind.sort in StageProfile.now().gift_house.sorts:
		return false
	match kind.where:
		RoomKind.Where.ORDINARY: return not districts.is_office(index)
		RoomKind.Where.OFFICE: return districts.is_office(index)
	return true


## Is `kind` still to be opened, by settling blocks, by the first houses, by building another kind
## or by winning the office that holds it.
func is_locked(kind: RoomKind) -> bool:
	if holder_of(kind) >= 0:
		return true
	return not _is_known(kind) and (kind.after_blocks > reached
			or _houses() < kind.after_houses or kind.after_room != &"" and not _built.has(kind.after_room))


## Is `kind` open from the first minute: this district has it so, or it was open in the one before.
func _is_known(kind: RoomKind) -> bool:
	return kind.id in StageProfile.now().open_rooms or Carried.now() != null and kind.id in Carried.now().rooms


## The office of City Hall's that holds `kind`, or -1; what was let go of once stays yours.
func holder_of(kind: RoomKind) -> int:
	return -1 if _let_go.has(kind.id) else districts.holder_of(kind.id)


## Houses of yours but for the headquarters.
func _houses() -> int:
	return districts.converted_buildings().size() - 1


## Why `kind` can't go at `origin` in building `index`; "" when it can.
func why_not(index: int, kind: RoomKind, origin: Vector2i) -> String:
	var why := why_not_stand(index, kind, origin)
	return why if why != "" else _short_of(kind)


## The same, whatever it costs: may it be pencilled in there.
func why_not_stand(index: int, kind: RoomKind, origin: Vector2i) -> String:
	if not districts.plans(index):
		return "not your building"
	if not offers(index, kind):
		return "only in an office building" if kind.where == RoomKind.Where.OFFICE \
				else "not in an office building"
	var layout := layout_of(index)
	if layout.cellar > 0 and not kind.cellar and BuildingLayout.is_below(kind, origin):
		return settings.cellar_refusal
	if not layout.has_space(kind, origin):
		return settings.sealed_refusal if kind.cells.any(func(c: Vector2i) -> bool:
			return layout.is_sealed(origin.y + c.y)) else "does not fit there"
	if not layout.stands_right(kind, origin):
		return "does not fit there" if BuildingLayout.is_below(kind, origin) \
				else "must be on the ground floor" if kind.ground == RoomKind.Ground.ON \
				else "not on the ground floor"
	return why_not_another(index, kind)


## Why `kind` can't take the place of the rooms at `origin` in building `index`; "" when it can.
func why_not_swap(index: int, kind: RoomKind, origin: Vector2i) -> String:
	var layout := layout_of(index)
	if not layout.could_stand(kind, origin):
		return "does not fit there"
	var leaving := layout.touched(kind, origin)
	for piece in leaving:
		if why_not_leave(index, piece) != "":
			return why_not_leave(index, piece)
		if piece.kind == kind:
			return "there is one already"
	return why_not_have(index, kind, leaving)


## Why another room can't take the place of `piece` in building `index`; "" when it can.
func why_not_leave(index: int, piece: BuildingLayout.Piece) -> String:
	if piece.tenant:
		return tenant_in(index, piece).words
	if not piece.units.is_empty():
		return "its %s is out" % ("Fixer" if piece.kind.fixers > 0 else "Rep")
	return ""


## Why building `index` can't have another `kind` anywhere; "" when it can. The rooms
## `leaving` would make place for it and pay their share.
func why_not_have(index: int, kind: RoomKind, leaving: Array[BuildingLayout.Piece] = []) -> String:
	var why := why_not_another(index, kind, leaving)
	return why if why != "" else _short_of(kind, leaving)


## The same whatever it costs.
func why_not_another(index: int, kind: RoomKind, leaving: Array[BuildingLayout.Piece] = []) -> String:
	if is_locked(kind):
		return kind.locked_words
	var layout := layout_of(index)
	if kind.one_each and (layout.pieces + layout.drawings).any(
			func(p: BuildingLayout.Piece) -> bool: return p.kind == kind and not leaving.has(p)):
		return "one in each building"
	return ""


## Is it only the price that keeps `kind` from taking the place of what stands at `origin`.
func is_swap_too_dear(index: int, kind: RoomKind, origin: Vector2i) -> bool:
	var why := why_not_swap(index, kind, origin)
	return why != "" and why == _short_of(kind, layout_of(index).touched(kind, origin))


## What is missing to pay for `kind`, with what the rooms `leaving` pay back; "" when nothing is.
func _short_of(kind: RoomKind, leaving: Array[BuildingLayout.Piece] = []) -> String:
	var money := money_of(kind) - backs(leaving).x
	var paperwork := paperwork_of(kind) - backs(leaving).y
	if not treasury.can_afford(money):
		return "$%d short" % ceili(money - treasury.money)
	if faith.belief_pool < paperwork:
		return "%d paperwork short" % ceili(paperwork - faith.belief_pool)
	return ""


## Is there too little money or paperwork for `kind` now.
func is_too_dear(kind: RoomKind) -> bool:
	return not treasury.can_afford(money_of(kind)) or faith.belief_pool < paperwork_of(kind)


## What is saved up for a price of `cost` money and `sheets` of paperwork when so much comes
## in a second: whichever of the two takes longer.
func wait_of(cost: float, sheets: float, money_rate: float, paperwork_rate: float) -> Wait:
	var money := Wait.new(treasury.money, cost, money_rate)
	var paper := Wait.new(faith.belief_pool, sheets, paperwork_rate)
	paper.for_paper = true
	return paper if paper.seconds > money.seconds else money


## Is the next room of `kind` the one that is given.
func is_given(kind: RoomKind) -> bool:
	return kind.first_given and not _built.has(kind.id)


## The money `kind` costs now.
func money_of(kind: RoomKind) -> float:
	return 0.0 if is_given(kind) else kind.money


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


## Does one more small home fit in any house you plan, without a swap.
func has_home_place() -> bool:
	if _homes_asked:
		_homes_asked = false
		_home_fits = districts.planned_buildings().any(func(b: Node3D) -> bool:
			var index := districts.index_of(b)
			return settings.kinds.any(func(kind: RoomKind) -> bool:
				return kind.sort == RoomKind.Sort.HOME and kind.level == 1 and offers(index, kind) and not is_locked(kind) \
						and has_place(index, kind)))
	return _home_fits


## The first place `kind` goes in building `index`, from the bottom up, or (-1, -1).
func first_place(index: int, kind: RoomKind) -> Vector2i:
	var layout := layout_of(index)
	for y: int in layout.storeys():
		for x in layout.columns:
			if layout.fits(kind, Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## Is there a place in building `index` where `kind` could take the place of other rooms.
func has_swap(index: int, kind: RoomKind) -> bool:
	return not swaps(index, kind).is_empty()


## The places in building `index` where `kind` could take the place of other rooms.
func swaps(index: int, kind: RoomKind) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var layout := layout_of(index)
	for y: int in layout.storeys():
		for x in layout.columns:
			var origin := Vector2i(x, y)
			if not layout.could_stand(kind, origin):
				continue
			var leaving := layout.touched(kind, origin)
			if not leaving.is_empty() and leaving.all(func(p: BuildingLayout.Piece) -> bool:
					return p.kind != kind and why_not_leave(index, p) == ""):
				out.append(origin)
	return out


## Fit `kind` into building `index` and pay for it. False when it can't be done.
func place(index: int, kind: RoomKind, origin: Vector2i) -> bool:
	if why_not(index, kind, origin) != "":
		return false
	_fit(index, kind, origin)
	return true


## Fit `kind` into building `index` where other rooms stand: they go and pay their share back.
func swap(index: int, kind: RoomKind, origin: Vector2i) -> bool:
	if why_not_swap(index, kind, origin) != "":
		return false
	var edit := Edit.new()
	edit.index = index
	edit.taken = layout_of(index).touched(kind, origin)
	edit.money = money_of(kind) - backs(edit.taken).x
	edit.paperwork = paperwork_of(kind) - backs(edit.taken).y
	for piece in edit.taken:
		_take(index, piece)
	edit.added = _fit(index, kind, origin, edit.taken.reduce(
			func(n: int, p: BuildingLayout.Piece) -> int: return n + p.living, 0))
	_last = edit
	return true


## `living` people were there already: they stay in the home that takes the place of theirs.
func _fit(index: int, kind: RoomKind, origin: Vector2i, living := 0) -> BuildingLayout.Piece:
	var paperwork := paperwork_of(kind)
	var money := money_of(kind)
	treasury.spend_money(money)
	faith.spend(paperwork, &"room")
	return _stand(index, kind, origin, living, Vector2(money, paperwork))


## `kind` stands in building `index` for nothing, and gives nothing back.
func give(index: int, kind: RoomKind, origin: Vector2i) -> void:
	_stand(index, kind, origin, 0, Vector2.ZERO)


## The room is there, and all that comes with it; `paid` is the money and the paperwork it cost.
func _stand(index: int, kind: RoomKind, origin: Vector2i, living: int, paid: Vector2) -> BuildingLayout.Piece:
	var piece := layout_of(index).add(kind, origin)
	piece.paid = paid.x
	piece.paid_paperwork = paid.y
	if kind.residents > 0 and living > 0:
		var most := Economy.housed_by(kind, not layout_of(index).has_all(kind.needs))
		piece.moved_in = minf((living + 0.01) / most, 1.0)
	_count(index)
	districts.furnish(index)
	placed.emit(index, piece)
	if not _built.has(kind.id):
		_built[kind.id] = true
		_announce(settings.kinds.filter(func(k: RoomKind) -> bool: return k.after_room == kind.id))
	return piece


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
	if piece == null or piece.tenant:
		return false
	var edit := Edit.new()
	edit.index = index
	edit.taken = [piece]
	edit.money = -money_back(piece)
	edit.paperwork = -paperwork_back(piece)
	_take(index, piece)
	_last = edit
	return true


func _take(index: int, piece: BuildingLayout.Piece) -> void:
	treasury.add_money(money_back(piece))
	faith.give(paperwork_back(piece))
	layout_of(index).pieces.erase(piece)
	_give_again(piece)
	_count(index)
	removed.emit(index, piece)


## A room that was given is there to be had again if it was only put in the wrong place.
func _give_again(piece: BuildingLayout.Piece) -> void:
	if piece.kind.first_given and piece.paid <= 0.0 and is_fresh(piece):
		_built.erase(piece.kind.id)


## The money (x) and paperwork (y) that taking out all of `leaving` pays back.
func backs(leaving: Array[BuildingLayout.Piece]) -> Vector2:
	var sum := Vector2.ZERO
	for piece in leaving:
		sum += Vector2(money_back(piece), paperwork_back(piece))
	return sum


## Seconds the last swap or taking out in building `index` can still be undone; 0 when it can't.
func undo_left(index: int) -> float:
	if _last == null or _last.index != index or _last.age >= settings.undo_seconds:
		return 0.0
	var layout := layout_of(index)
	if _last.added and not layout.pieces.has(_last.added):
		return 0.0
	for piece in _last.taken:
		for cell in piece.cells():
			var there := layout.piece_at(cell)
			if there and there != _last.added or layout.drawing_at(cell):
				return 0.0
		if piece.kind.one_each and layout.pieces.any(
				func(p: BuildingLayout.Piece) -> bool: return p.kind == piece.kind):
			return 0.0
	return settings.undo_seconds - _last.age


## The rooms that the last swap or taking out in building `index` can still bring back.
func undo_rooms(index: int) -> Array[BuildingLayout.Piece]:
	return _last.taken if undo_left(index) > 0.0 else ([] as Array[BuildingLayout.Piece])


## The room that took their place, or null where they were only taken out.
func undone_by(index: int) -> BuildingLayout.Piece:
	return _last.added if undo_left(index) > 0.0 else null


## The last swap stays as it is.
func end_undo() -> void:
	_last = null


## Put everything back as it was before the last swap or taking out, the money too.
func undo(index: int) -> bool:
	if undo_left(index) <= 0.0 or treasury.money + _last.money < 0.0 \
			or faith.belief_pool + _last.paperwork < 0.0:
		return false
	var edit := _last
	_last = null
	treasury.add_money(edit.money)
	faith.belief_pool += edit.paperwork
	if edit.added:
		layout_of(index).pieces.erase(edit.added)
		_give_again(edit.added)
		removed.emit(index, edit.added)
	for piece in edit.taken:
		layout_of(index).pieces.append(piece)
		_built[piece.kind.id] = true
		restored.emit(index, piece)
	_count(index)
	return true


## `piece` of building `index` closes: there is no `lack` for its upkeep.
func close(index: int, piece: BuildingLayout.Piece, lack: StringName) -> void:
	piece.open = false
	piece.closed_for = lack
	_count(index)
	room_closed.emit(index, piece, lack)


## `piece` of building `index` stands still for so many `seconds` (City Hall's tape), or with 0 no longer.
func hold(index: int, piece: BuildingLayout.Piece, seconds: float) -> void:
	piece.taped = seconds
	_count(index)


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


## A block won brings what its office held, and what waited for so many blocks.
func _on_block_changed(block: int, state: Districts.State) -> void:
	if state == Districts.State.CLOSED:
		return
	var settled := districts.settled_count()
	var held := StageProfile.now().held_by(districts.keys.find(districts.office_of(block)))
	var fresh := settings.kinds.filter(func(k: RoomKind) -> bool:
		return k.id == held and not _let_go.has(held) or k.after_blocks > reached and k.after_blocks <= settled)
	if held != &"":
		_let_go[held] = true
	reached = maxi(reached, settled)
	_announce(fresh)


## The kinds `fresh` can be had from now on: news, unless this district had them from the start.
func _announce(kinds: Array[RoomKind]) -> void:
	var fresh := kinds.filter(func(k: RoomKind) -> bool: return not _is_known(k))
	if not fresh.is_empty():
		unseen.append_array(fresh)
		kinds_opened.emit()


## Who had a room in building `index` before you, or null; the first of them, if there are more.
func tenant_of(index: int) -> HouseTenant:
	return null if _tenants_of(index).is_empty() else _tenants_of(index)[0]


## Whose room `piece` of building `index` is; null when it is yours.
func tenant_in(index: int, piece: BuildingLayout.Piece) -> HouseTenant:
	for who in _tenants_of(index):
		if piece.tenant and piece.origin == who.at:
			return who
	return null


func _tenants_of(index: int) -> Array[HouseTenant]:
	var profile := StageProfile.now()
	if districts.is_gift(index):
		return profile.gift_house.tenants
	var out: Array[HouseTenant] = []
	if districts.is_carried(index):
		if Carried.now().tenant():
			out.append(Carried.now().tenant())
		return out
	if profile.tenants.has(index):
		out.append(profile.tenants[index])
	return out


## The paper is off a floor of building `index`: the room behind it is yours, for nothing more.
func _on_seal_opened(index: int, seal: FloorSeal, _torn: bool) -> void:
	var layout := layout_of(index)
	layout.seal = null
	layout.add(seal.kind, seal.origin).found = true
	_built[seal.kind.id] = true
	districts.furnish(index)
	_count(index)


## A building that signs over or asks you in may have tenants who stay.
func _let_tenants_stay(index: int) -> void:
	if not layout_of(index).pieces.is_empty():
		return
	for who in _tenants_of(index):
		var piece := layout_of(index).add(settings.kind(who.kind), who.at)
		piece.tenant = true
		piece.moved_in = 1.0


func _on_building_changed(index: int, yours: bool) -> void:
	if yours:
		_let_tenants_stay(index)
	if yours and index != districts.headquarters:
		_announce(settings.kinds.filter(func(k: RoomKind) -> bool:
			return k.after_houses > 0 and k.after_houses == _houses()))
	changed.emit(index)


## A building with an open shop has its sign out.
func _count(index: int) -> void:
	decrees.show_shop(districts.buildings[index], layout_of(index).pieces.any(
			func(p: BuildingLayout.Piece) -> bool: return p.open and p.kind.sort == RoomKind.Sort.SHOP))
	changed.emit(index)


## More floors: more rows on top.
func _on_decree_issued(_kind: StringName, building: Node3D) -> void:
	var index := districts.index_of(building)
	layout_of(index).add_floor()
	changed.emit(index)


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	var saved := {}
	for index in _layouts:
		saved[index] = _layouts[index].to_save()
	return {"layouts": saved, "reached": reached, "built": _built.keys(), "let_go": _let_go.keys(),
			"unseen": unseen.map(func(k: RoomKind) -> StringName: return k.id)}


## Back to a saved city: after Districts, which says what is yours, and Decrees.
func from_save(saved: Dictionary) -> void:
	reached = saved.get("reached", districts.settled_count())
	unseen.clear()
	for id: StringName in saved.get("unseen", []):
		unseen.append(settings.kind(id))
	_last = null
	_let_go.clear()
	for id: StringName in saved.get("let_go", []):
		_let_go[id] = true
	_built.clear()
	for id: StringName in saved.get("built", []):
		_built[id] = true
	for index: int in saved.layouts:
		layout_of(index).seal = seals.of(index)
		_layouts[index].from_save(saved.layouts[index], settings)
		for piece in _layouts[index].pieces:   # a city filed before this was kept
			if not piece.tenant and not piece.came:
				_built[piece.kind.id] = true
		_count(index)
