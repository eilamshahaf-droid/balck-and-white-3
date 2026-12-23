class_name MeshBatches
extends Node3D
## The city's MeshBatches, one for each mesh and material a BatchedMesh came with. With
## no city around (a tool's own little world) a BatchedMesh just draws itself.

static var _current: MeshBatches

var _batches := {}   # [Mesh, Material] -> MeshBatch


func _enter_tree() -> void:
	_current = self


func _exit_tree() -> void:
	if _current == self:
		_current = null


static func batch_for(one: BatchedMesh) -> MeshBatch:
	return _current._find(one.mesh, one.material_override) if _current else null


func _find(mesh: Mesh, material: Material) -> MeshBatch:
	var key: Array[Resource] = [mesh, material]
	if not _batches.has(key):
		var batch := MeshBatch.new(mesh, material)
		add_child(batch)
		_batches[key] = batch
	return _batches[key]
