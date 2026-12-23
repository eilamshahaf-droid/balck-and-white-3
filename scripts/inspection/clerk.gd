class_name Clerk
extends Inspector
## The clerk of an office of City Hall's: a grey suit, a hat with a brim and a brown suitcase.
## He walks like an inspector and the hand can lift him like one; nothing on him is red.

const F: FarewellSettings = preload("res://data/farewell.tres")
const CROWN := Vector3(0.36, 0.26, 0.36)
const CASE := Vector3(0.2, 0.5, 0.7)
const CASE_AT := Vector3(-0.45, 0.42, 0.05)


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
	return clerk


static func _plain(color: Color) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_color = color
	return out
