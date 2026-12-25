class_name Clerk
extends Inspector
## The clerk of an office of City Hall's: a grey suit, a hat with a brim and a brown suitcase.
## He walks like an inspector and the hand can lift him like one, as often as it likes; nothing
## on him is red. When he appeals (Appeals) he is never early: he stands on the pavement and
## reads his papers until it is time to go. When nobody is left to appeal to he packs his hat (`pack`).

const F: FarewellSettings = preload("res://data/farewell.tres")
const A: AppealSettings = preload("res://data/appeals.tres")
const CROWN := Vector3(0.36, 0.26, 0.36)
const PAPERS_AT := Vector3(0.0, 1.25, 0.42)
## His suitcase, open before him: its lower half and its lid, and where his hat goes.
const CASE_BASE := Vector3(0.6, 0.14, 0.8)
const CASE_LID := Vector3(0.08, 0.6, 0.8)
const CASE_AT := Vector3(0.0, 0.07, 0.95)
const HAT_IN := Vector3(0.04, 0.2, 0.95)
## The paper he seals with, under his arm (LastSeal), and the hand he salutes with.
const ROLL := Vector3(0.17, 0.62, 0.17)
const ROLL_AT := Vector3(0.3, 1.02, 0.36)
const ROLL_END := Vector3(0.85, 0.42, 0.02)
const ARM := Vector3(0.15, 0.62, 0.15)
const ARM_AT := Vector3(0.34, 1.4, 0.1)

## He gets to his door no sooner than so many seconds after he stepped out.
var walk_for := 0.0

var _corner := -1        # the corner he was nearest to when his way from there was measured,
var _from_corner := 0.0   # and how many metres that is
var _papers: MeshInstance3D   # in his hands while he reads
var _case := Node3D.new()     # at his side,
var _open := Node3D.new()     # or open on the street
var _roll: Node3D


## The clerk comes with a suit of his own.
static func dressed() -> Clerk:
	var clerk := Clerk.new()
	clerk.build(_plain(F.suit), _plain(F.skin))
	var crown := clerk._part(Vector3.ONE, Vector3.ZERO, _plain(F.suit.darkened(0.25)))
	crown.reparent(clerk._hat, false)
	# On the brim, which is a box of one metre pressed flat.
	crown.scale = CROWN / HAT
	crown.position.y = (CROWN.y + HAT.y) / 2.0 / HAT.y
	clerk._body.add_child(clerk._case)
	InspectorLooks.give_case(clerk._case)
	clerk._body.add_child(clerk._open)
	InspectorLooks.box(clerk._open, CASE_BASE, CASE_AT, F.case_color)
	InspectorLooks.box(clerk._open, CASE_LID, CASE_AT + Vector3(-CASE_BASE.x / 2.0, CASE_LID.y / 2.0, 0.0), F.case_color)
	clerk._open.visible = false
	clerk._papers = clerk._part(A.paper_size, PAPERS_AT, _plain(A.cream))
	clerk._papers.rotation.x = -0.5
	clerk._papers.visible = false
	return clerk


func head_for(p_city: City, goal: Vector3, by := Vector3.INF) -> void:
	super(p_city, goal, by)
	var early := walk_for - age - seconds_away()
	if early > 0.0 and not _goes_home:
		_state = State.SITTING   # on his feet: he only waits
		_rest = early
	_papers.visible = is_reading() and not is_asleep


func go_home(p_city: City, door: Vector3, sits: float) -> void:
	if is_reading():
		_state = State.WALKING
		_sit(false)
	if _open.visible:   # his hat is in it
		_hat.visible = false
		_open.visible = false
		_case.visible = true
	super(p_city, door, sits)


## His hat goes into his suitcase, in so many seconds, and he stands there until he is sent home.
func pack(seconds: float) -> void:
	remove_from_group("god_grabbable")
	if not is_walking() and not is_reading() or _hat_off:
		return
	_state = State.SITTING
	_rest = INF
	_sit(false)
	_papers.visible = false
	_case.visible = false
	_open.visible = true
	var tween := create_tween()
	tween.tween_interval(seconds * 0.4)
	tween.tween_property(_hat, ^"position", HAT_AT + Vector3(0.0, 0.5, 0.4), seconds * 0.25)
	tween.tween_property(_hat, ^"position", HAT_IN, seconds * 0.35).set_ease(Tween.EASE_IN)


## A roll of brown paper with its end hanging open and `words` on that, in his other hand.
func carry_roll(color: Color, words: String, font: Font) -> void:
	_roll = Node3D.new()
	_roll.position = ROLL_AT
	_body.add_child(_roll)
	var roll := InspectorLooks.box(_roll, ROLL, Vector3.ZERO, color.darkened(0.12))
	roll.mesh = SharedMeshes.disc()
	InspectorLooks.box(_roll, ROLL_END, Vector3(ROLL_END.x / 2.0, 0.0, ROLL.z), color)
	var word := Label3D.new()
	word.text = words
	word.font = font
	word.font_size = 64
	word.pixel_size = 0.0028
	word.modulate = A.paper_ink
	word.outline_size = 0
	word.position = Vector3(ROLL_END.x * 0.55, 0.0, ROLL.z + 0.02)
	_roll.add_child(word)


func drop_roll() -> void:
	if _roll:
		_roll.queue_free()
		_roll = null


## His hand goes to the brim of his hat, in so many seconds, and stays there a while.
func salute(seconds: float) -> void:
	var arm := Node3D.new()
	arm.position = ARM_AT
	_body.add_child(arm)
	InspectorLooks.box(arm, ARM, Vector3(0.0, -ARM.y / 2.0, 0.0), F.suit.darkened(0.1))
	InspectorLooks.box(arm, Vector3.ONE * ARM.x * 1.1, Vector3(0.0, -ARM.y, 0.0), F.skin)
	var up := create_tween()
	up.tween_property(arm, ^"rotation:z", PI + 0.3, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.tween_interval(A.salutes)
	up.tween_property(arm, ^"rotation:z", 0.0, seconds)
	up.tween_callback(arm.queue_free)


## His suitcase goes ahead of him: one like it, for whoever throws it.
func throw_case() -> Node3D:
	_case.visible = false
	var out := Node3D.new()
	InspectorLooks.give_case(out)
	for part: Node3D in out.get_children():
		part.position -= InspectorLooks.CASE_AT
	out.scale = _body.scale
	return out


func take_case() -> void:
	_case.visible = true


## He stands there with his papers.
func is_reading() -> bool:
	return _state == State.SITTING and not _goes_home and not _open.visible


func fall_asleep() -> void:
	super()
	_papers.visible = false


func wake_up() -> void:
	super()
	_papers.visible = is_reading()


## His way is there to see while he reads, too.
func route_left() -> Array[Vector3]:
	return _route if is_reading() else super()


## Seconds until he is at the door; while he is in the hand, in the air or on his back, from the
## corner nearest to him, so that the time doesn't jump when he is on his feet again.
func seconds_to_door() -> float:
	if is_walking():
		return seconds_away()
	if is_reading():
		return _rest + seconds_away()
	var corner := _city.nearest_node(global_position)
	if corner != _corner:
		_corner = corner
		_from_corner = _city.way_length(corner, _goal)
	return maxf(walk_for - age, (global_position.distance_to(_city.node_position(corner)) + _from_corner) / I.speed)


## He is thrown as often as you like: his office closes before he tires.
func _has_had_enough() -> bool:
	return false


static func _plain(color: Color) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_color = color
	return out
