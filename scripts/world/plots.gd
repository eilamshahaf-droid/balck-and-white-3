class_name Plots
extends Node
## The empty plots of the big blocks (Eilam's own design). Once its block is won, either way, the
## player picks what goes there with the first piece: a park, a mall, a health centre or a
## school, each once in a district. A plot has four places. A piece costs money once and gives
## as much as its visitors fill it: in a free block everybody without work in all the free blocks,
## who fill the older pieces first; in a taken one everybody who lives in that block. While City
## Hall has the block back the plot stands still. Economy counts it with everything else
## (`recount`), Pull, Campaigns and Breaches ask how much faster things go (`haste`, `taking`).

## Plot `k` looks different: a piece more or less, or its block was won or lost.
signal changed(k: int)
signal built(k: int, place: int)
signal taken_out(k: int, place: int)

const PLACES := 4

## One piece on a plot.
class Piece:
	var order := 0      # the older ones fill first
	var age := 0.0      # seconds it has stood
	var visitors := 0
	var paid := 0.0


class Plot:
	var block := -1
	var middle := Vector2.ZERO
	var size := Vector2.ONE
	var angle := 0.0
	var kind: PlotKind
	var pieces: Array[Piece] = [null, null, null, null]

	func count() -> int:
		return PLACES - pieces.count(null)


## What was just taken out: it can go back for what was paid for it.
class Undo:
	var plot := -1
	var place := -1
	var kind: PlotKind
	var money := 0.0
	var left := 0.0


@export var districts: Districts
@export var economy: Economy
@export var rooms: Rooms
@export var treasury: Treasury

var settings: PlotSettings = load("res://data/plots.tres")
var all: Array[Plot] = []

var _undo := Undo.new()
var _built := 0   # pieces ever


func _ready() -> void:
	districts.layout_ready.connect(_find)
	districts.block_changed.connect(_on_block_changed)


func _physics_process(delta: float) -> void:
	_undo.left -= delta
	for plot in all:
		for piece in plot.pieces:
			if piece:
				piece.age += delta


# --- What is there ---

## The plot of `block`, or -1.
func of_block(block: int) -> int:
	for k in all.size():
		if all[k].block == block:
			return k
	return -1


## Can the player build on plot `k`, and does what stands there work.
func is_open(k: int) -> bool:
	return districts.state_of(all[k].block) in [Districts.State.TAKEN, Districts.State.FREE]


## Nothing stands on plot `k`, and the player may choose.
func asks(k: int) -> bool:
	return is_open(k) and all[k].kind == null


## The plot `kind` stands on, or -1.
func where_is(kind: PlotKind) -> int:
	for k in all.size():
		if all[k].kind == kind:
			return k
	return -1


## The first free place of plot `k`, or -1.
func free_place(k: int) -> int:
	return all[k].pieces.find(null)


# --- Building ---

## What a piece of `kind` costs at `place` of plot `k`, more for each that stands there; or what you got for it, if you have just taken it out.
func price_of(k: int, place: int, kind: PlotKind) -> float:
	return _undo.money if is_undo(k, place, kind) else settings.prices[mini(all[k].count(), PLACES - 1)]


func is_undo(k: int, place: int, kind: PlotKind) -> bool:
	return _undo.left > 0.0 and _undo.plot == k and _undo.place == place and _undo.kind == kind


## Why a piece of `kind` can't go to `place` of plot `k`; "" when it can.
func why_not(k: int, place: int, kind: PlotKind) -> String:
	if not is_open(k):
		return settings.stands_still
	if place < 0 or all[k].pieces[place]:
		return "Something stands there"
	if all[k].kind != kind and (all[k].kind or where_is(kind) >= 0):
		return settings.have_one
	return settings.too_dear if treasury.money < price_of(k, place, kind) else ""


func build(k: int, place: int, kind: PlotKind) -> bool:
	var price := price_of(k, place, kind)
	if why_not(k, place, kind) != "" or not treasury.spend_money(price):
		return false
	var piece := Piece.new()
	piece.paid = price
	if is_undo(k, place, kind):
		_undo.left = 0.0
	_built += 1
	piece.order = _built
	all[k].kind = kind
	all[k].pieces[place] = piece
	economy.recount()
	changed.emit(k)
	built.emit(k, place)
	return true


## What taking the piece at `place` of plot `k` out pays back: all of it at first, then half.
func refund_of(k: int, place: int) -> float:
	var piece := all[k].pieces[place]
	return piece.paid * (1.0 if piece.age <= rooms.settings.regret_seconds else 0.5)


func take_out(k: int, place: int) -> bool:
	var plot := all[k]
	if not is_open(k) or plot.pieces[place] == null:
		return false
	_undo.plot = k
	_undo.place = place
	_undo.kind = plot.kind
	_undo.money = refund_of(k, place)
	_undo.left = rooms.settings.regret_seconds
	treasury.add_money(_undo.money)
	plot.pieces[place] = null
	if plot.count() == 0:
		plot.kind = null
	economy.recount()
	changed.emit(k)
	taken_out.emit(k, place)
	return true


## Seconds the piece taken out of plot `k` last can still go back where it was, for what it paid.
func undo_left(k: int) -> float:
	return _undo.left if _undo.plot == k and is_open(k) and all[k].kind in [null, _undo.kind] \
			and where_is(_undo.kind) in [-1, k] and all[k].pieces[_undo.place] == null else 0.0


## The place that piece stood at, and its kind.
func undo_place() -> int:
	return _undo.place


func undo_kind() -> PlotKind:
	return _undo.kind


func undo() -> bool:
	return undo_left(_undo.plot) > 0.0 and build(_undo.plot, _undo.place, _undo.kind)


# --- What it gives ---

## Who goes where now, and the pull that comes to (Economy asks, whenever it counts people).
func recount() -> float:
	var free: Array[Piece] = []
	for k in all.size():
		var here := all[k].pieces.filter(func(p: Piece) -> bool: return p != null)
		match districts.state_of(all[k].block):
			Districts.State.FREE: free.append_array(here)
			Districts.State.TAKEN: _fill(here, _people_in(all[k].block))
			_: _fill(here, 0)
	if not free.is_empty():
		_fill(free, _idle_in_free())
	var sum := 0.0
	for k in all.size():
		if all[k].kind and all[k].kind.is_pull():
			sum += gain_of(k)
	return sum


## The oldest of `pieces` first.
func _fill(pieces: Array, people: int) -> void:
	pieces.sort_custom(func(a: Piece, b: Piece) -> bool: return a.order < b.order)
	for piece: Piece in pieces:
		piece.visitors = mini(people, settings.visitors)
		people -= piece.visitors


## Everybody who lives in `block`.
func _people_in(block: int) -> int:
	var n := 0
	for i in districts.block_members(block):
		n += economy.living_in(i)
	return n


## Everybody in the free blocks who has no work.
func _idle_in_free() -> int:
	var n := 0
	for block in districts.block_count():
		if districts.state_of(block) == Districts.State.FREE:
			for i in districts.block_members(block):
				n += economy.living_in(i) - economy.sum_of(i).working
	return n


## What `kind` gives for a piece with all its visitors now: points, or a share.
func step_of(kind: PlotKind) -> float:
	return kind.step * (economy.open_shops() if kind.gives == PlotKind.Gives.SHOP_PULL else 1)


## What the piece at `place` of plot `k` gives with the visitors it has.
func gain_at(k: int, place: int) -> float:
	var piece := all[k].pieces[place]
	return step_of(all[k].kind) * piece.visitors / settings.visitors if piece else 0.0


## What all of plot `k` gives.
func gain_of(k: int) -> float:
	var sum := 0.0
	for place in PLACES:
		sum += gain_at(k, place)
	return sum


## The visitors left for one piece more on plot `k`.
func left_for(k: int) -> int:
	var free := districts.state_of(all[k].block) == Districts.State.FREE
	var people := _idle_in_free() if free else _people_in(all[k].block)
	for other in all:
		if other == all[k] or free and districts.state_of(other.block) == Districts.State.FREE:
			for piece in other.pieces:
				people -= piece.visitors if piece else 0
	return clampi(people, 0, settings.visitors)


## What one piece more of `kind` on plot `k` would give with who is left for it.
func gain_to_be(k: int, kind: PlotKind) -> float:
	return step_of(kind) * left_for(k) / settings.visitors


## `gain` of `kind` in words.
func words(kind: PlotKind, gain: float) -> String:
	return kind.sum % roundi(gain if kind.is_pull() else gain * 100.0)


## How many times as fast houses join, and Reps and Fixers work.
func haste() -> float:
	return 1.0 + _share(PlotKind.Gives.HASTE)


## How many times as fast Reps take an office.
func taking() -> float:
	return 1.0 + _share(PlotKind.Gives.TAKING)


func _share(gives: PlotKind.Gives) -> float:
	var sum := 0.0
	for k in all.size():
		if all[k].kind and all[k].kind.gives == gives:
			sum += gain_of(k)
	return sum


# --- Blocks ---

func _find() -> void:
	var units := districts.city.plan.units
	for block in units.size():
		if units[block].plot_size == Vector2.ZERO:
			continue
		var plot := Plot.new()
		plot.block = block
		plot.middle = units[block].plot
		plot.size = units[block].plot_size
		plot.angle = units[block].plot_angle
		all.append(plot)


func _on_block_changed(block: int, _state: Districts.State) -> void:
	var k := of_block(block)
	if k >= 0:
		changed.emit(k)


## What a saved city keeps of this (Saving).
func to_save() -> Dictionary:
	return {"built": _built, "plots": all.map(func(plot: Plot) -> Dictionary: return {
		"kind": plot.kind.id if plot.kind else &"",
		"pieces": plot.pieces.map(func(p: Piece) -> Array: return [p.order, p.age, p.paid] if p else []),
	})}


## Back to a saved city: after Districts.
func from_save(saved: Dictionary) -> void:
	var plots: Array = saved.get("plots", [])
	_built = saved.get("built", 0)
	for k in mini(plots.size(), all.size()):
		all[k].kind = settings.kind(plots[k].kind)
		for place in PLACES:
			var was: Array = plots[k].pieces[place]
			if was.is_empty() or all[k].kind == null:
				continue
			all[k].pieces[place] = Piece.new()
			all[k].pieces[place].order = was[0]
			all[k].pieces[place].age = was[1]
			all[k].pieces[place].paid = was[2] if was.size() > 2 else settings.prices[0]
		changed.emit(k)
