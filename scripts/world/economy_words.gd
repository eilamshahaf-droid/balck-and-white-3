class_name EconomyWords
extends RefCounted
## What the economy (Economy) comes to, and what is missing in a building, said in words and little pictures
## (IconText): on the rooms' cards, on a room in the hand and on the tag of a house.

const S: EconomySettings = preload("res://data/economy.tres")

var _economy: Economy


func _init(economy: Economy) -> void:
	_economy = economy


## What to know before `kind` is fitted into building `index` in the place of `leaving`; ""
## when nothing.
func warning_for(index: int, kind: RoomKind, leaving: Array[BuildingLayout.Piece] = []) -> String:
	var missing := needs_of(index, kind)
	if missing != "":
		return "Half empty without %s" % missing
	if not leaving.is_empty() and _economy.plan(index, kind, leaving).homes_lacking > _economy.plan(index).homes_lacking:
		return "Homes here need it"
	return ""


## What `kind` in building `index` in the place of `leaving` would make with the people who
## live there, and with all the workers it wants, in pictures: "+$0.6 now, $4.2 with 3{skilled}".
func makes_line(index: int, kind: RoomKind, leaving: Array[BuildingLayout.Piece] = []) -> String:
	if kind.seats() == 0 or kind.makes_money + kind.makes_paperwork <= 0.0:
		return ""
	var hands := _economy.hands_for(index, kind, leaving).all()
	if hands >= kind.seats():
		return RoomSigns.made(kind)
	return S.makes_words % [RoomSigns.made(kind, float(hands) / kind.seats()).replace("/s", ""),
			RoomSigns.made(kind).trim_prefix("+"), RoomSigns.wanted(kind)]


## What building `index` has more or less with `kind` in place of the rooms `leaving` (IconText): people, pull and money.
func swap_line(index: int, kind: RoomKind, leaving: Array[BuildingLayout.Piece]) -> String:
	var now := _economy.plan(index)
	var then := _economy.plan(index, kind, leaving)
	var out := PackedStringArray([S.swap_for % (leaving[0].kind.title if leaving.size() == 1 else S.swap_rooms % leaving.size())])
	if then.residents != now.residents:
		out.append("%+d{person}" % (then.residents - now.residents))
	if kind.points > 0.0 or leaving.any(func(p: BuildingLayout.Piece) -> bool: return p.kind.points > 0.0):
		var more := roundi(then.points - now.points)
		out.append("{pull} " + S.swap_same if more == 0 else "%+d{pull}" % more)
	var money := (then.money - then.upkeep) - (now.money - now.upkeep)
	if absf(money) >= 0.05:
		out.append(PayScrap.money_a_second(money))
	return "  ".join(out)


## The rooms `kind` needs that building `index` doesn't have open, in words; "" for none.
func needs_of(index: int, kind: RoomKind) -> String:
	var out := PackedStringArray()
	for id in kind.needs:
		if not _economy.rooms.layout_of(index).has_open(id):
			var room := _economy.rooms.settings.kind(id)
			out.append("a " + (room.called if room.called != "" else room.title.to_lower()))
	return " and ".join(out)


## Who comes in and what they pull once the utility `kind` stands in building `index` ("+2{person}  +40{pull}");
## "" while no home there waits for just this.
func gain_line(index: int, kind: RoomKind) -> String:
	if kind.sort != RoomKind.Sort.UTILITY or _economy.homes_asking_for(index, kind.id) == 0:
		return ""
	var now := _economy.plan(index)
	var then := _economy.plan(index, kind)
	var pull := roundi(then.points - now.points)
	return S.gain_words % [then.residents - now.residents, pull] if pull > 0 else ""


## What `piece` of building `index` earns with those who work in it now, its upkeep taken off (IconText):
## "$2.2/s"; with nobody there "$0, needs 7". "" for a room where nothing is earned.
func earns_line(index: int, piece: BuildingLayout.Piece) -> String:
	if _economy.districts.is_unlicensed(index) and piece.kind.seats() > 0:
		return S.shut_words
	if piece.working == 0 and piece.kind.seats() > 0:
		return S.needs_words % piece.kind.seats() if earns_with(index, piece, 1) == "" else S.nobody_words % piece.kind.seats()
	return earns_with(index, piece, piece.working)


## What the missing ones would make of it: "3 more: $3.8/s"; "" when nobody is missing.
func more_line(index: int, piece: BuildingLayout.Piece) -> String:
	if _economy.districts.is_unlicensed(index):
		return ""
	var missing := piece.kind.seats() - piece.working
	var then := earns_with(index, piece, piece.kind.seats())
	if missing <= 0:
		return ""
	var who := "%d{missing_skilled}" % missing if piece.skilled < piece.kind.skilled_workers else str(missing)
	return S.more_words % [who, then] if then != "" else S.needs_words % missing


## The same with `working` people in it.
func earns_with(index: int, piece: BuildingLayout.Piece, working: int) -> String:
	return _a_second(piece.kind, _economy.lacks.made_with(index, piece, working))


## Whom `piece` of building `index` lacks and what they would add: "Needs 2{missing}  +$3.5/s".
func jobs_line(index: int, piece: BuildingLayout.Piece) -> String:
	var who := S.jobs_words % [_economy.lacks.short_of(index, piece),
			"missing_skilled" if piece.skilled < piece.kind.skilled_workers else "missing"]
	var gain := _economy.lacks.gain_of(index, piece)
	return "%s  +%s" % [who, _a_second(piece.kind, gain)] if gain >= 0.05 else who


static func _a_second(kind: RoomKind, much: float) -> String:
	if kind.makes_money > 0.0:
		return "$%.1f/s" % much
	return "%.1f{paper}/s" % much if kind.makes_paperwork > 0.0 else ""


## What building `index` is missing but for its homes' needs, in words, the worst first; empty
## when all is well. City Hall's tape has a scrap of its own (TapeScraps).
func missing_in(index: int) -> PackedStringArray:
	var out := PackedStringArray()
	if _economy.districts.is_unlicensed(index):
		out.append(S.unlicensed_words)
	var layout := _economy.rooms.layout_of(index)
	var short := 0
	var short_skilled := 0
	for piece in layout.pieces:
		if not piece.open:
			out.append("%s closed: open it again" % piece.kind.title)
		var missing := _economy.lacks.short_of(index, piece)
		short += missing
		short_skilled += mini(missing, piece.kind.skilled_workers - piece.skilled)
	if short_skilled > 0:
		out.append("%d{missing_skilled}missing: build better homes here" % short_skilled)
	elif short > 0:
		out.append("%d worker%s missing: build homes here" % [short, "" if short == 1 else "s"])
	if layout.is_untouched() and not _economy.districts.is_gift(index):
		out.append("You built nothing here yet")
	return out


## What the homes of building `index` lack, as pictures.
func missing_pictures(index: int) -> Array[UiIcon.Kind]:
	var needs: Array[StringName] = []
	for piece in _economy.rooms.layout_of(index).pieces:
		if piece.open:
			for id in piece.kind.needs:
				if not needs.has(id):
					needs.append(id)
	return RoomSigns.missing(needs, _economy.rooms.layout_of(index))
