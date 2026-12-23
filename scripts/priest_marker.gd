class_name PriestMarker
extends Node3D
## Makes the Secretary easy to find: a golden ring on the ground around their feet
## (PeopleMarks writes the name above). It follows their body, which comes and goes as the
## street swaps people in and out.

const M: MiracleSettings = preload("res://data/miracles.tres")
const LIFT := 0.12   # clear of the pavement

@export var population: Population

var _ring: MeshInstance3D


func _ready() -> void:
	var disc := TorusMesh.new()
	disc.inner_radius = M.priest_ring_radius - 0.15
	disc.outer_radius = M.priest_ring_radius
	disc.rings = 24
	disc.ring_segments = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = M.priest_ring_color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = mat
	_ring = MeshInstance3D.new()
	_ring.mesh = disc
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.add_to_group(&"no_toon")
	add_child(_ring)


func _process(_delta: float) -> void:
	var priest := population.priest
	var body := priest.body if priest else null
	visible = body != null and is_instance_valid(body)
	if visible:
		global_position = body.global_position + Vector3.UP * LIFT
