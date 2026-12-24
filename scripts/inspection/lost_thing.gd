class_name LostThing
extends RigidBody3D
## Something small of an inspector's that lies on the street: his hat (or what he wears for
## one), his pink note. The hand can throw it once it is nobody's (`leave`).

const LAYER_PROPS := 4
const LOST_BELOW := -30.0


## Something of `size` that looks like `look`.
func _init(size: Vector3, look: Node3D, p_mass: float) -> void:
	mass = p_mass
	collision_layer = LAYER_PROPS
	set_meta("surface", &"paper")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	add_child(look)


## Nobody comes back for it: the hand may have it.
func leave() -> void:
	add_to_group("god_grabbable")


func _physics_process(_delta: float) -> void:
	if global_position.y < LOST_BELOW:
		queue_free()
