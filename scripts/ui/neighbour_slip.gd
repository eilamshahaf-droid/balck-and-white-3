class_name NeighbourSlip
extends PinkSlip
## City Hall's one card about everybody who passes for a neighbour: how many there are, what
## they take, and what gives them away. A click goes to the nearest of their pink sheets.


func _init(hides_glove: bool) -> void:
	super(I.neighbours_link, hides_glove)


## So many are about, and each wants `cost` paperwork.
func update(count: int, cost: float) -> void:
	_face.texture = S.head_of(Inspector.Wear.NEIGHBOUR)
	_plate.visible = false
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_say(_title, I.neighbour_one if count == 1 else I.neighbours % count)
	_say(_line, I.neighbours_with)
	_wants.text = (I.neighbour_takes if count == 1 else I.neighbours_take) % roundi(cost)
	_fit()
