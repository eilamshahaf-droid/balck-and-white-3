class_name FloorSeal
extends RefCounted
## City Hall's seal on one floor of a house: which floor, and the room that has stood behind it
## since the day they sealed it.

var row := 0
var kind: RoomKind
## The room's bottom left place.
var origin := Vector2i.ZERO


func _init(on_row: int, behind: RoomKind, at: Vector2i) -> void:
	row = on_row
	kind = behind
	origin = at


## The places in a row, on this floor of a house `columns` wide with its staircase at `stairs`: the
## sheets of paper there are, each as from (x) and how many (y).
static func sheets(columns: int, stairs: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if stairs > 0:
		out.append(Vector2i(0, stairs))
	if stairs < columns - 1:
		out.append(Vector2i(stairs + 1, columns - stairs - 1))
	return out
