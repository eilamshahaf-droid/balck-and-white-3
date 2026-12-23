class_name BatchedMesh
extends MeshInstance3D
## A small thing's mesh that is drawn together with every other of its kind: hundreds of
## doors, leaves of paper and pigeons cost one draw call a kind instead of one each. It
## stays an ordinary MeshInstance3D to the scripts that move or measure it; it only hides
## and hands its place to a MeshBatch, which finds the batch by mesh and material, so set
## both before it enters the tree and leave them.
##
## What a batch can't do, one mesh can do alone for a while: `stand_out(true, why)` draws it
## by itself, until every reason for it is over.

## Why one is drawn by itself: an outline over it, a shape or a material of its own.
enum Why { OUTLINE = 1, SHAPE = 2, MATERIAL = 4 }

var _reasons := 0
var _batch: MeshBatch
var _slot := -1


func _enter_tree() -> void:
	_batch = MeshBatches.batch_for(self)
	if _batch:
		visible = _reasons != 0
		_slot = _batch.add(self)


func _exit_tree() -> void:
	if _batch and is_instance_valid(_batch):
		_batch.remove(_slot)
	_batch = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and _batch and not visible:
		_batch.move(_slot, global_transform)


## `why` this one has to be drawn by itself starts (`on`) or is over.
func stand_out(on: bool, why: Why) -> void:
	_reasons = _reasons | why if on else _reasons & ~why
	var alone := _reasons != 0
	if _batch == null or alone == visible:
		return
	visible = alone
	_batch.move(_slot, MeshBatch.NOWHERE if alone else global_transform)


## The batch moved this one to another place in its list.
func take_slot(slot: int) -> void:
	_slot = slot
