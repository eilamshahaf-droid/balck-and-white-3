class_name Shortages
extends RefCounted
## What the buildings of yours are missing (Economy): people for their rooms, needs of their homes, rooms at all.

var _economy: Economy


func _init(economy: Economy) -> void:
	_economy = economy


## The worst thing building `index` is missing.
func lack_of(index: int) -> Economy.Lack:
	var layout := _economy.rooms.layout_of(index)
	if layout.is_untouched():
		return Economy.Lack.ROOMS
	var worst := Economy.Lack.NONE
	for piece in layout.pieces:
		if not piece.open:
			return Economy.Lack.MONEY if piece.closed_for == Economy.MONEY else Economy.Lack.PAPERWORK
		if piece.lacking:
			worst = Economy.Lack.NEEDS
		elif worst == Economy.Lack.NONE and short_of(index, piece) > 0:
			worst = Economy.Lack.WORKERS
	return worst


## How many don't live in building `index` because their home lacks something.
func staying_away(index: int) -> int:
	var n := 0
	for piece in _economy.rooms.layout_of(index).pieces:
		if piece.runs() and piece.lacking:
			n += piece.kind.residents - Economy.housed_by(piece.kind, true)
	return n


## The first room of building `index` with too few workers, or null.
func short_room(index: int) -> BuildingLayout.Piece:
	for piece in _economy.rooms.layout_of(index).pieces:
		if short_of(index, piece) > 0:
			return piece
	return null


## The room of building `index` that its missing workers would bring the most, or null when none lacks any.
func best_short(index: int) -> BuildingLayout.Piece:
	var best: BuildingLayout.Piece = null
	for piece in _economy.rooms.layout_of(index).pieces:
		if short_of(index, piece) > 0 and (best == null or gain_of(index, piece) > gain_of(index, best)):
			best = piece
	return best


## What the workers whom `piece` lacks would add a second, in money or in paperwork.
func gain_of(index: int, piece: BuildingLayout.Piece) -> float:
	return made_with(index, piece, piece.kind.seats()) - made_with(index, piece, piece.working)


## What `piece` earns a second in money, its upkeep taken off, or else makes in paperwork, with `working` people in it.
func made_with(index: int, piece: BuildingLayout.Piece, working: int) -> float:
	var share := float(working) / maxi(piece.kind.seats(), 1)
	if piece.kind.makes_money > 0.0:
		return maxf(piece.kind.makes_money * (1.0 + _economy.sills.share_of(index, &"air")) * share - _economy.bill_of(index, piece), 0.0)
	return piece.kind.makes_paperwork * share


## How many rooms of building `index` lack workers.
func short_rooms(index: int) -> int:
	return _economy.rooms.layout_of(index).pieces.reduce(func(n: int, piece: BuildingLayout.Piece) -> int:
		return n + int(short_of(index, piece) > 0), 0)


## How many workers building `index` lacks.
func short_count(index: int) -> int:
	var n := 0
	for piece in _economy.rooms.layout_of(index).pieces:
		n += short_of(index, piece)
	return n


## Workers an open room lacks that nobody moving in now will bring.
func short_of(index: int, piece: BuildingLayout.Piece) -> int:
	if not piece.runs() or piece.working >= piece.kind.seats():
		return 0
	var to_be := _economy.hands_to_be(index)
	var sum := _economy.sum_of(index)
	var skilled := maxi(piece.kind.skilled_workers - piece.skilled - (to_be.skilled - sum.skilled), 0)
	return maxi(piece.kind.seats() - piece.working - (to_be.all() - sum.residents), skilled)
