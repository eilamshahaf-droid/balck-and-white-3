class_name LostThing
extends RigidBody3D
## Something small of an inspector's that lies on the street: his hat, his pink note. The
## hand can throw it once it is nobody's (`leave`).

const LAYER_PROPS := 4
const LOST_BELOW := -30.0


func _init(size: Vector3, material: Material, p_mass: float) -> void:
	mass = p_mass
	collision_layer = LAYER_PROPS
	set_meta("surface", &"paper")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	var mesh := MeshInstance3D.new()
	mesh.mesh = SharedMeshes.box(Vector3.ONE)
	mesh.material_override = material
	mesh.scale = size
	add_child(mesh)


## Nobody comes back for it: the hand may have it.
func leave() -> void:
	add_to_group("god_grabbable")


func _physics_process(_delta: float) -> void:
	if global_position.y < LOST_BELOW:
		queue_free()
