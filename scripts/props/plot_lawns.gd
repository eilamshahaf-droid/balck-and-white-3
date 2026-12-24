class_name PlotLawns
extends Node3D
## The special plots in the city: a PlotLawn for each (Plots), and the people on them
## (PlotVisitors). Finds the one under the hand for the papers about it (PlotPapers).

const REACH := 1500.0

@export var plots: Plots
@export var districts: Districts
@export var rig: GodCamera

var lawns: Array[PlotLawn] = []


func _ready() -> void:
	# Plots finds them at the same signal, and stands before this in the scene.
	districts.layout_ready.connect(func() -> void:
		for k in plots.all.size():
			var lawn := PlotLawn.new(k, plots, districts.start_building().global_position)
			add_child(lawn)
			lawns.append(lawn)
			var visitors := PlotVisitors.new(lawn, districts)
			add_child(visitors))


## The lawn at `at` on the screen, unless something stands before it; or null.
func lawn_at(at: Vector2) -> PlotLawn:
	var camera := rig.camera
	var from := camera.project_ray_origin(at)
	var way := camera.project_ray_normal(at)
	if way.y >= 0.0:
		return null
	var ground := ground_at(at)
	for lawn in lawns:
		if lawn.has_point(ground):
			var query := PhysicsRayQueryParameters3D.create(from, ground + Vector3.UP * 0.5, 1)
			query.exclude = rig.faded_rids()
			return null if get_world_3d().direct_space_state.intersect_ray(query) else lawn
	return null


## Where the street under `at` on the screen is.
func ground_at(at: Vector2) -> Vector3:
	var from := rig.camera.project_ray_origin(at)
	var way := rig.camera.project_ray_normal(at)
	return from + way * minf(from.y / maxf(-way.y, 0.001), REACH)
