class_name TapeSlip
extends PinkSlip
## City Hall's card about the tape its inspectors left on rooms of yours: who left it and where,
## which room is shut, and the first times what to do about it. While the house is in sight it
## has no "Show me". It goes with the tape.


func _init(hides_glove: bool) -> void:
	super("", hides_glove)


## The newest is `tape`, on the house with `number` or else called `place`; there are `count` of
## them. With `advise` it says what to do, and with `far` a click goes there.
func update(tape: RoomTape, number: int, place: String, count: int, advise: bool, far: bool) -> void:
	_face.texture = S.head_of(tape.face)
	_plate.number = number
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_say(_title, I.tape_left if number > 0 else "%s %s" % [I.tape_left, place])
	_say(_line, I.tape_shut_one % tape.piece.kind.title if count == 1 else I.tape_shut_many % count)
	_say(_advice, I.tape_advice if advise else "")
	_link_words = I.form_link if far else ""
	_fit()
