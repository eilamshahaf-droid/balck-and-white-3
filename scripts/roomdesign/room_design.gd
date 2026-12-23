class_name RoomDesign
extends RefCounted
## The furniture of one room kind, as the room designer edits it, and its
## file (format 1, shared with the Artist's browser editor): {room, level, bay_width,
## floor_height, depth, cells, items: [{model, cell: [col, row], x (metres from the
## cell's left to the item's middle), y (metres above that floor), z (metres from the
## room's middle, back negative), depth (0 back, 1 middle, 2 front), rot (quarter
## turns), scale}], people: [{cell, x}] (where they stand, first person first; may be left out),
## paper, ground (names of RoomFinishes; left out: as it was)}. Rooms are designed unturned; the game may turn them. A room has one
## level today: the file keeps the field, and a room saved at another level opens as 1.


## One piece of furniture. `x` is metres from the room's left edge (so it can move
## across cells); the file stores it per cell.
class Item:
	var model: StringName
	var row := 0
	var x := 0.0
	var y := 0.0
	var z := 0.0
	var rot := 0
	var scale := 1.0
	## Its height was set by hand (or it hangs on a wall): don't settle it on what is below.
	var manual := false

	func copy() -> Item:
		var o := Item.new()
		o.model = model
		o.row = row
		o.x = x
		o.y = y
		o.z = z
		o.rot = rot
		o.scale = scale
		o.manual = manual
		return o


const LEVEL := 1

var room: StringName
var items: Array[Item] = []
## Where its people stand on the game's picture: x metres from the room's left edge, y the floor.
var people: Array[Vector2] = []
## The wallpaper and the floor, by name; empty for what a room has by itself.
var paper: StringName
var ground: StringName


func _init(room_id: StringName = &"") -> void:
	room = room_id


## The store's key for this room.
static func key_of(room_id: StringName) -> String:
	return "%s_%d" % [room_id, LEVEL]


func key() -> String:
	return key_of(room)


## 0 at the back, 1 in the middle, 2 at the front.
static func depth_slot(z: float, band: float) -> int:
	return 0 if z < -band else (2 if z > band else 1)


func to_dict(kind: RoomKind, s: RoomDesignerSettings) -> Dictionary:
	var cells := []
	for c in kind.cells:
		cells.append([c.x, c.y])
	var out := []
	for o in items:
		var col := floori(o.x / s.bay_width)
		out.append({
			"model": String(o.model),
			"cell": [col, o.row],
			"x": snappedf(o.x - col * s.bay_width, 0.001),
			"y": snappedf(o.y, 0.001),
			"z": snappedf(o.z, 0.01),
			"depth": depth_slot(o.z, s.depth_band),
			"rot": o.rot,
			"scale": snappedf(o.scale, 0.01),
		})
	var file := {
		"format": s.format, "room": String(room), "title": kind.title,
		"category": s.category_of(room), "level": LEVEL, "bay_width": s.bay_width,
		"floor_height": s.floor_height, "depth": s.depth, "cells": cells, "items": out,
	}
	if not people.is_empty():
		file["people"] = people.map(func(p: Vector2) -> Dictionary:
			var col := floori(p.x / s.bay_width)
			return {"cell": [col, int(p.y)], "x": snappedf(p.x - col * s.bay_width, 0.001)})
	if paper != &"":
		file["paper"] = String(paper)
	if ground != &"":
		file["ground"] = String(ground)
	return file


## A design from a format-1 dictionary; null when it isn't one.
static func from_dict(d: Dictionary, s: RoomDesignerSettings) -> RoomDesign:
	if not d.has("room") or not d.has("items"):
		return null
	var design := RoomDesign.new(StringName(str(d["room"])))
	design.paper = StringName(str(d.get("paper", "")))
	design.ground = StringName(str(d.get("ground", "")))
	var bay := float(d.get("bay_width", s.bay_width))
	for raw: Variant in d.get("people", []):
		var cell: Array = raw["cell"]
		design.people.append(Vector2(int(cell[0]) * bay + float(raw["x"]), int(cell[1])))
	# Rooms were deeper once: everything keeps its distance from the back wall.
	var nearer := (float(d.get("depth", s.depth)) - s.depth) / 2.0
	var reach := s.depth / 2.0 - s.wall_margin
	for raw: Variant in d["items"]:
		if not raw is Dictionary:
			continue
		var i: Dictionary = raw
		var cell: Array = i.get("cell", [0, 0])
		var o := Item.new()
		o.model = StringName(str(i.get("model", "")))
		o.row = int(cell[1])
		o.x = int(cell[0]) * bay + float(i.get("x", bay / 2.0))
		o.y = float(i.get("y", 0.0))
		# Older files only have the depth slot.
		o.z = float(i["z"]) if i.has("z") else (int(i.get("depth", 1)) - 1) * 1.7
		o.z = clampf(o.z + nearer, -reach, reach)
		o.rot = int(i.get("rot", 0)) % 4
		o.scale = float(i.get("scale", 1.0))
		o.manual = o.y > 0.0
		design.items.append(o)
	return design


## All of it as it is now, for undo.
func copy() -> RoomDesign:
	var out := RoomDesign.new(room)
	out.paper = paper
	out.ground = ground
	out.people = people.duplicate()
	for o in items:
		out.items.append(o.copy())
	return out
