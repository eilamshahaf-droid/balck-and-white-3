class_name MeshBatch
extends MultiMeshInstance3D
## Every BatchedMesh of one mesh and one material, in one draw call. A mesh tells it when
## it moves; nothing is copied for those that stand still.

## Where a mesh that is drawn by itself is put meanwhile.
const NOWHERE := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
const FIRST_ROOM := 32

var _members: Array[BatchedMesh] = []


func _init(mesh: Mesh, material: Material) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	material_override = material
	# The whole city in one box: it is never culled while things in it move about.
	custom_aabb = AABB(Vector3(-4000.0, -100.0, -4000.0), Vector3(8000.0, 1000.0, 8000.0))


## Take in `one` and say which place it has.
func add(one: BatchedMesh) -> int:
	_members.append(one)
	var slot := _members.size() - 1
	if multimesh.instance_count <= slot:
		# Growing empties the list of places: write them all again.
		multimesh.instance_count = maxi(FIRST_ROOM, multimesh.instance_count * 2)
		for i in _members.size():
			move(i, NOWHERE if _members[i].visible else _members[i].global_transform)
	else:
		move(slot, NOWHERE if one.visible else one.global_transform)
	multimesh.visible_instance_count = _members.size()
	return slot


## The last one takes the place of the one that leaves.
func remove(slot: int) -> void:
	var last: BatchedMesh = _members.pop_back()
	if slot < _members.size():
		_members[slot] = last
		last.take_slot(slot)
		move(slot, NOWHERE if last.visible else last.global_transform)
	multimesh.visible_instance_count = _members.size()


func move(slot: int, to: Transform3D) -> void:
	multimesh.set_instance_transform(slot, to)
