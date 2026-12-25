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
@export var yawn: YawnShow
@export var chalk: StreetChalk
@export var edicts: EdictShow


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
	PlotModels.load_all()
	var piece := MeshInstance3D.new()   # one of a special plot, not built yet
	piece.mesh = PlotModels.mesh(&"park", 0)
	piece.material_override = PlotModels.paint(&"park", 0, 0.5)
	piece.position = rig.pivot
	add_child(piece)
	yawn.warm_up(rig.pivot)
	add_child(chalk.warm_up(rig.pivot))
	add_child(edicts.warm_up(rig.pivot))
	editor.warm_up()
