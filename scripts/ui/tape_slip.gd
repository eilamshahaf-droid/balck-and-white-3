class_name TapeSlip
extends PinkSlip
## City Hall's card about the tape its inspectors left on rooms of yours: where, and which room is
## shut; the first times what to do about it. It goes with the tape. A click goes there.


## The newest is `tape`, on the house with `number` or else called `place`; there are `count` of
## them. With `advise` it says what to do.
func update(tape: RoomTape, number: int, place: String, count: int, advise: bool) -> void:
	_face.texture = S.head_of(tape.face)
	_plate.number = number
	var shut := I.tape_shut_one % tape.piece.kind.title if count == 1 else I.tape_shut_many % count
	_write(I.tape_left if number > 0 else place, I.tape_advice if advise else shut)
