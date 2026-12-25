class_name RoomWords
extends RefCounted
## What the dollhouse says of a room: its name, what it gives or lacks, what it does now and what
## taking it out gives back. In little pictures (IconText); DollhouseView and FloorStrips write it.

const SHRINE: ShrineSettings = preload("res://data/shrine.tres")

var settings: DollhouseSettings
var rooms: Rooms
var economy: Economy
var shrine: Shrine
## The building on show, and the room in the hand, if any.
var index := -1
var ghost: RoomKind


func name_of(piece: BuildingLayout.Piece) -> String:
	var who := rooms.tenant_in(index, piece)
	return who.label if who and who.label != "" else piece.kind.title


## What stands beside the name of `piece`: what it gives, or crossed out what it lacks.
func brief_of(piece: BuildingLayout.Piece, layout: BuildingLayout) -> String:
	if piece.open and piece.lacking and not helps(piece):
		var out := ""
		for picture in RoomSigns.missing(piece.kind.needs, layout):
			out += "{no_%s}" % IconText.PICTURES.find_key(picture)
		return out
	var trouble := trouble_of(piece)
	if trouble != "":
		return trouble
	if piece.course_left > 0.0 or piece.kind.id == RoomPictures.SHRINE:
		return work_of(piece)
	if piece.kind.seats() > 0:
		return economy.words.earns_line(index, piece)
	return RoomSigns.of(piece.kind, 0, 0, rooms.settings.kinds).replace("   ", " ") \
			if piece.kind.residents > 0 else ""


## What keeps `piece` from giving all it could; "" when nothing does.
func trouble_of(piece: BuildingLayout.Piece) -> String:
	if not piece.open:
		return settings.closed_no_money if piece.closed_for == Economy.MONEY else settings.closed_no_paper
	if piece.taped > 0.0:
		return settings.tape_words % Tapes.loss_of(piece)
	if piece.lacking:
		if helps(piece):
			return "%d → %d{person}" % [Economy.housed_by(piece.kind, true), piece.kind.residents]
		return "%d of %d: needs %s" % [piece.living, piece.kind.residents, economy.words.needs_of(index, piece.kind)]
	return ""


## Is the room in the hand the last thing the home `piece` waits for.
func helps(piece: BuildingLayout.Piece) -> bool:
	if ghost == null or not piece.open or not piece.lacking:
		return false
	var layout := rooms.layout_of(index)
	return piece.kind.needs.all(func(id: StringName) -> bool: return id == ghost.id or layout.has_open(id))


## What `piece` does now.
func work_of(piece: BuildingLayout.Piece) -> String:
	if piece.kind.id == RoomPictures.SHRINE:
		return SHRINE.rate_words % roundi(shrine.a_minute)
	if piece.kind.residents > 0 and not piece.is_full():
		var whole := economy.points_of(piece)
		return "{pull}+%d of %d" % [roundi(whole * piece.living / Economy.housed_by(piece.kind, piece.lacking)),
				roundi(whole)]
	if piece.course_left > 0.0:
		return "Training: %d s" % ceili(piece.course_left)
	if piece.kind.seats() > 0:
		var lines := PackedStringArray([economy.words.earns_line(index, piece)])
		if piece.working > 0:
			lines.append(economy.words.more_line(index, piece))
		return "  ".join(lines).strip_edges()
	return RoomSigns.of(piece.kind, 0, 0, rooms.settings.kinds)


## What comes back when `piece` is taken out; `short` where there is only room for the sum.
func back_of(piece: BuildingLayout.Piece, short := false) -> String:
	if piece.found and not short:
		return settings.take_out_found
	var paperwork := roundi(rooms.paperwork_back(piece))
	return "$%d%s" % [roundi(rooms.money_back(piece)), " %d{paper}" % paperwork if paperwork > 0 else ""] + ("" if short else settings.take_out_back)
