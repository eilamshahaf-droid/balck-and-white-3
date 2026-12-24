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
