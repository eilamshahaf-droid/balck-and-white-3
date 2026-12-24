class_name Tapes
extends Node3D
## What an inspector who got in leaves behind: as he goes he puts red tape on the shop or office
## of that house that brings the most (a home only where there is neither), and it stands still.
## The hand pulls it off for nothing (`pull`); left alone it falls off. A house has one at a
## time. Rooms of people who were there before you are left out, and so is the cellar, where
## nothing earns. The tape itself is a RoomTape on the front of the house.

## Tape went on `piece` of building `index`.
signal taped(index: int, piece: BuildingLayout.Piece)
## The hand took it off; it fell off by itself.
signal pulled(index: int, piece: BuildingLayout.Piece)
signal fell(index: int, piece: BuildingLayout.Piece)
## The only room worth it in `building` belongs to somebody who complained.
signal complained(building: Node3D)

const I: InspectorSettings = preload("res://data/inspectors.tres")

@export var inspectors: Inspectors
@export var districts: Districts
@export var rooms: Rooms
@export var economy: Economy

## The tape on each house that has one (building index).
var on: Dictionary[int, RoomTape] = {}
## How many there were so far: the first ones say what to do.
var count := 0

var _timer := 0.0


func _ready() -> void:
	inspectors.left_house.connect(_on_left)
	rooms.changed.connect(_check)


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or on.is_empty():
		return
	_timer = I.tick
	for index: int in on.keys():
		var tape := on[index]
		tape.piece.taped -= I.tick
		if tape.piece.taped <= 0.0:
			_take_off(index)
			fell.emit(index, tape.piece)
		elif tape.piece.taped < I.tape_loosens:
			tape.loosen(1.0 - tape.piece.taped / I.tape_loosens)


## The tape on `building`, or null.
func on_building(building: Node3D) -> RoomTape:
	return on.get(districts.index_of(building))


## The hand has it off: the room of building `index` works again. False when there is none.
func pull(index: int) -> bool:
	if not on.has(index):
		return false
	var piece := on[index].piece
	_take_off(index)
	pulled.emit(index, piece)
	return true


## Put tape on `piece` of building `index`, as somebody with `face` would.
func put(index: int, piece: BuildingLayout.Piece, face := Inspector.Wear.HAT) -> void:
	var before := _worth(piece.kind)
	rooms.hold(index, piece, I.tape_seconds)
	piece.shut_off = maxf(before - _worth(piece.kind), 0.0)
	count += 1
	_show(index, piece, face).stick()
	taped.emit(index, piece)


## What the taped `piece` doesn't bring a second (a home: the pull), as on a strip; "" for nothing.
static func loss_of(piece: BuildingLayout.Piece) -> String:
	if piece.shut_off < 0.05:
		return ""
	if piece.kind.residents > 0:
		return "−%d{pull}" % roundi(piece.shut_off)
	return PayScrap.money_a_second(-piece.shut_off) if piece.kind.makes_money > 0.0 \
			else PayScrap.pages_a_second(-piece.shut_off) + "{paper}"


## The room of building `index` that tape would go on, or null.
func choose(index: int) -> BuildingLayout.Piece:
	var best: BuildingLayout.Piece = null
	var most := 0.0
	for piece in rooms.layout_of(index).pieces:
		var worth := _value(piece)
		if not piece.tenant and worth > most:
			most = worth
			best = piece
	return best


func _on_left(inspector: Inspector) -> void:
	var index := districts.index_of(inspector.building)
	if on.has(index) or not districts.is_yours(index):
		return
	var piece := choose(index)
	if piece:
		put(index, piece, inspector.wears())
	elif rooms.layout_of(index).pieces.any(func(p: BuildingLayout.Piece) -> bool: return p.tenant):
		complained.emit(inspector.building)


## What a room brings now; a home counts only where nothing earns.
func _value(piece: BuildingLayout.Piece) -> float:
	if not piece.runs():
		return 0.0
	if piece.kind.residents > 0:
		return piece.kind.points * piece.moved_in * I.tape_home_share
	return piece.kind.earns() * piece.working


## The number a room of `kind` adds to.
func _worth(kind: RoomKind) -> float:
	if kind.residents > 0:
		return economy.points
	return economy.money_rate if kind.makes_money > 0.0 else economy.paperwork_rate


func _show(index: int, piece: BuildingLayout.Piece, face: Inspector.Wear) -> RoomTape:
	var tape := RoomTape.new(districts.buildings[index], rooms.layout_of(index), piece)
	tape.face = face
	on[index] = tape
	add_child(tape)
	tape.lay()
	return tape


func _take_off(index: int) -> void:
	var tape := on[index]
	on.erase(index)
	tape.come_off()
	rooms.hold(index, tape.piece, 0.0)


## The rooms of building `index` changed: tape on one that is gone goes with it.
func _check(index: int) -> void:
	if not on.has(index):
		return
	if districts.is_yours(index) and rooms.layout_of(index).pieces.has(on[index].piece):
		on[index].lay()   # it may have a floor more
		return
	on[index].piece.taped = 0.0
	on[index].queue_free()
	on.erase(index)


## What a saved city keeps of this (Saving); the rooms know the rest.
func to_save() -> Dictionary:
	return {"count": count, "faces": on.keys().map(func(index: int) -> Array: return [index, on[index].face])}


## Back to a saved city: after Rooms.
func from_save(saved: Dictionary) -> void:
	count = saved.get("count", 0)
	for one: Array in saved.get("faces", []):
		for piece in rooms.layout_of(one[0]).pieces:
			if piece.taped > 0.0:
				_show(one[0], piece, one[1])
				break
