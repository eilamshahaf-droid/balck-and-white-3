class_name NeighbourSlip
extends PinkSlip
## City Hall's one card about everybody who passes for a neighbour: how many there are and
## what gives them away. A click flies to the nearest of them.


## So many are about.
func update(count: int) -> void:
	_face.texture = S.head_of(Inspector.Wear.NEIGHBOUR)
	_plate.visible = false
	_write(I.neighbour_one if count == 1 else I.neighbours % count, I.neighbour_line if count == 1 else I.neighbours_line)
