class_name RoomSigns
extends RefCounted
## What a room brings, in little pictures (IconText): "+2{person}  +20{pull}" for a home, and
## for a workplace its workers, dashed where they are missing, an arrow and what they make. A
## plus is what the room brings; people without one are who it needs.


## The line for `kind` with so many of its workers there, of any level and of level 2.
## `kinds` are the rooms on offer, to know whose need a utility meets.
static func of(kind: RoomKind, plain: int, skilled: int, kinds: Array[RoomKind]) -> String:
	match kind.sort:
		RoomKind.Sort.HOME:
			return "+%d%s   +%d{pull}" % [kind.residents, _person(kind.level), roundi(kind.points)]
		RoomKind.Sort.UTILITY:
			return "%s{%s} for %s" % [_workers(kind, plain, skilled), _picture_of(kind.id), _whose(kind, kinds)]
		RoomKind.Sort.TRAINING:
			return "+%d Rep%s{rep}" % [kind.reps, "" if kind.reps == 1 else "s"] if kind.reps > 0 \
					else "+%d Fixer" % kind.fixers
	return _workers(kind, plain, skilled) + made(kind)


## The rooms that `needs` names and `there` lacks, as pictures.
static func missing(needs: Array[StringName], there: BuildingLayout) -> Array[UiIcon.Kind]:
	var out: Array[UiIcon.Kind] = []
	for id in needs:
		if not there.has_open(id):
			out.append(IconText.PICTURES[_picture_of(id)])
	return out


static func _picture_of(utility: StringName) -> String:
	return "post" if utility == &"mail" else String(utility)


static func _person(level: int) -> String:
	return "{skilled}" if level > 1 else "{person}"


static func _workers(kind: RoomKind, plain: int, skilled: int) -> String:
	if kind.seats() == 0:
		return ""
	return "{person}".repeat(plain) + "{missing}".repeat(kind.workers - plain) \
			+ "{skilled}".repeat(skilled) + "{missing_skilled}".repeat(kind.skilled_workers - skilled) + " {arrow} "


## What it makes a second with that `share` of its workers, what it costs taken off.
static func made(kind: RoomKind, share := 1.0) -> String:
	var paper := kind.makes_money <= 0.0
	var line := String.num(kind.makes_paperwork * share if paper else maxf(kind.makes_money * share - kind.upkeep, 0.0), 1).trim_suffix(".0")
	return "+%s/s{paper}" % line if paper else "+$%s/s" % line


## Who is free to work in it and how many are still to be found, for a room that lacks some.
static func to_find(kind: RoomKind, plain: int, skilled: int) -> String:
	var hats := kind.skilled_workers - skilled
	return _workers(kind, plain, skilled).trim_suffix("{arrow} ") + (UiIcon.S.more_to_find % (kind.seats() - plain - skilled) if hats <= 0
			else UiIcon.S.hat_to_find if hats == 1 else UiIcon.S.hats_to_find % hats)


## Everybody it wants at work: "3{skilled}".
static func wanted(kind: RoomKind) -> String:
	var parts := PackedStringArray()
	if kind.workers > 0:
		parts.append("%d{person}" % kind.workers)
	if kind.skilled_workers > 0:
		parts.append("%d{skilled}" % kind.skilled_workers)
	return " ".join(parts)


static func _whose(kind: RoomKind, kinds: Array[RoomKind]) -> String:
	var levels := {}
	for home in kinds:
		if home.needs.has(kind.id):
			levels[home.level] = true
	return " and ".join(levels.keys().map(_person))


## The shape of `kind` in the middle of `r`, its places at most `most` pixels wide; only
## `through` in that colour, when it can't be had yet.
static func draw_shape(on: CanvasItem, kind: RoomKind, r: Rect2, most: float,
		through := Color.TRANSPARENT) -> void:
	var box := Vector2(RoomPictures.box_of(kind))
	var side := minf(most, minf((r.size.x - 6.0) / box.x, (r.size.y - 10.0) / box.y))
	var corner := r.get_center() + Vector2(-box.x, box.y) * side / 2.0
	for c in kind.cells:
		var cell := Rect2(corner + Vector2(c.x, -c.y - 1) * side, Vector2(side, side))
		on.draw_rect(cell, Color(through, 0.3) if through.a > 0.0 else kind.color.darkened(0.12))
		on.draw_rect(cell, through if through.a > 0.0 else UiIcon.S.ink, false, 1.5)
