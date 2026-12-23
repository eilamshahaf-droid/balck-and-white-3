class_name Clerk
extends Inspector
## The clerk of an office of City Hall's: a grey suit, a hat with a brim and a brown suitcase.
## He walks like an inspector and the hand can lift him like one, as often as it likes; nothing
## on him is red. When he appeals (Appeals) he is never early: he stands on the pavement and
## reads his papers until it is time to go.

const F: FarewellSettings = preload("res://data/farewell.tres")
const A: AppealSettings = preload("res://data/appeals.tres")
const CROWN := Vector3(0.36, 0.26, 0.36)
const CASE := Vector3(0.2, 0.5, 0.7)
const CASE_AT := Vector3(-0.45, 0.42, 0.05)
const PAPERS_AT := Vector3(0.0, 1.25, 0.42)
const DETOUR := 1.3   # a way through the streets against the straight line

## He gets to his door no sooner than so many seconds after he stepped out.
var walk_for := 0.0

var _papers: MeshInstance3D   # in his hands while he reads


## The clerk comes with a suit of his own.
static func dressed() -> Clerk:
	var clerk := Clerk.new()
	clerk.build(_plain(F.suit), _plain(F.skin))
	var crown := clerk._part(Vector3.ONE, Vector3.ZERO, _plain(F.suit.darkened(0.25)))
	crown.reparent(clerk._hat, false)
	# On the brim, which is a box of one metre pressed flat.
	crown.scale = CROWN / HAT
	crown.position.y = (CROWN.y + HAT.y) / 2.0 / HAT.y
	clerk._part(CASE, CASE_AT, _plain(F.case_color))
	clerk._papers = clerk._part(A.paper_size, PAPERS_AT, _plain(A.cream))
	clerk._papers.rotation.x = -0.5
	clerk._papers.visible = false
	return clerk


func head_for(p_city: City, goal: Vector3) -> void:
	super(p_city, goal)
	var early := walk_for - age - seconds_away()
	if early > 0.0 and not _goes_home:
		_state = State.SITTING   # on his feet: he only waits
		_rest = early
	_papers.visible = is_reading()


func go_home(p_city: City, door: Vector3, sits: float) -> void:
	if is_reading():
		_state = State.WALKING
	super(p_city, door, sits)


## He stands there with his papers.
func is_reading() -> bool:
	return _state == State.SITTING and not _goes_home


## His way is there to see while he reads, too.
func route_left() -> Array[Vector3]:
	return _route if is_reading() else super()


## Seconds until he is at the door; a guess while he is in the hand, in the air or on his back.
func seconds_to_door() -> float:
	if is_walking():
		return seconds_away()
	if is_reading():
		return _rest + seconds_away()
	return maxf(walk_for - age, global_position.distance_to(_goal) * DETOUR / I.speed)


## He is thrown as often as you like: his office closes before he tires.
func _has_had_enough() -> bool:
	return false


static func _plain(color: Color) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_color = color
	return out
