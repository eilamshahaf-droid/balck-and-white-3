class_name HouseTenant
extends Resource
## Neighbours whose room was in a house long before you and stays: the ones of 1961 in your
## own block, and in every other block the house that asks you in, with a trade and a sign of
## its own. StageProfile.tenants says which house has whom.

## Their kind of room, and the place of its first corner in the house's grid.
@export var kind: StringName
@export var at := Vector2i.ZERO
## On the wood under their room; "" is the name of the room.
@export var label := ""
## What they say when somebody tries to take it out, and the ink they write with.
@export var words := ""
@export var ink := Color("24201c")

@export_group("The house that asks you in")
## The sign over their heads, with the words and, for far away, with the drawing alone.
@export var sign_near: Texture2D
@export var sign_far: Texture2D
## The shirts of whoever stands on the roof: the first holds the sign.
@export var shirts: Array[Color] = []
@export var hats := false


## Do they hold a sign of their own.
func has_sign() -> bool:
	return sign_near != null
