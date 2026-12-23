class_name WarmUp
extends Node3D
## Shows once, behind the loading card, what only appears later in a game: a coloured
## light, a see-through building, a room's picture. The renderer makes a shader the
## moment something first needs it, and a light makes it remake most of them: without this
## the first of them froze the game for seconds. The loading card finds it by its group
## and runs it (LoadingScreen); a game started without the card goes without.

const GROUP := &"warm_up"
const GHOST := preload("res://shaders/toon_ghost.gdshader")
## Reaches everything the camera sees.
const LIGHT_RANGE := 2000.0

@export var rig: GodCamera
@export var editor: RoomEditor


func _ready() -> void:
	add_to_group(GROUP)


## Put it all before the camera; it goes when this node is freed.
func begin() -> void:
	var light := OmniLight3D.new()
	light.omni_range = LIGHT_RANGE
	light.position = rig.pivot + Vector3.UP * LIGHT_RANGE * 0.1
	add_child(light)
	var ghost := ShaderMaterial.new()
	ghost.shader = GHOST
	var glass := MeshInstance3D.new()
	glass.mesh = SharedMeshes.box(Vector3.ONE)
	glass.material_override = ghost
	glass.position = rig.pivot
	add_child(glass)
	editor.warm_up()
