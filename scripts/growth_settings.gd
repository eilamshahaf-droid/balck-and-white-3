class_name GrowthSettings
extends Resource
## The add-a-floor animation (docs/ART.md, "Adding a floor: the animation"): the poses
## the building goes through, and the puffs, papers, flecks and lights around it.
## Open data/growth.tres in Godot and change values in the Inspector.

@export_group("Poses")
## The motion is stepped: this many poses a second, each held until the next.
@export var steps_per_second := 12.0
## Seconds of every key pose; between keys the values run straight.
@export var pose_times := PackedFloat32Array(
		[0.0, 0.083, 0.167, 0.25, 0.333, 0.417, 0.5, 0.583, 0.667, 0.75])
## Where the roof is: 0 the old roof, 1 the new. Past 1 it counts in single floors.
@export var pose_roof := PackedFloat32Array(
		[0.0, 0.0, 0.0, 0.0, 0.4, 0.9, 1.1, 1.08, 0.97, 1.0])
## The building's height, squeezed or stretched about its feet.
@export var pose_squash := PackedFloat32Array(
		[1.0, 0.975, 0.955, 0.945, 1.07, 1.05, 1.0, 1.0, 0.975, 1.0])
## How much it bulges sideways for what it loses in height.
@export var bulge := 0.6
## Each play overshoots by its own share of the table's (lowest, highest).
@export var overshoot_spread := Vector2(0.6, 1.0)
@export var shudder_from := 0.16
@export var shudder_to := 0.26
@export var shudder := 0.05                  # metres sideways
@export var burst_at := 0.333                # puffs come out of the seam
@export var throw_at := 0.417                # papers fly from under the roof
@export var land_at := 0.667                 # the roof lands: flecks, the camera dips
@export var end_at := 1.1
@export var camera_dip := 0.12               # metres, for one pose

@export_group("Effects")
## Puffs and papers grow with the camera's distance past this many metres ...
@export var effect_distance := 32.0
## ... and this many times more at the far zoom (metres).
@export var effect_far_boost := 1.5
@export var effect_far_distance := 150.0
@export var puff_color := Color("d8cdb8")
@export var puff_count := 6
@export var puff_big := 1.0                  # radius of the two large ones, metres
@export var puff_small := Vector2(0.35, 0.55)
@export var puff_spread := 0.2               # sizes differ by this share each play
@export var puff_drift := 0.35               # metres outward
@export var puff_move := 0.25                # seconds moving, then shrinking
@export var puff_shrink := 0.167
@export var papers := Vector2i(2, 4)
@export var paper_size := Vector2(0.8, 1.0)
@export var paper_out := Vector2(4.5, 6.5)   # metres a second sideways
@export var paper_up := Vector2(3.0, 4.0)
@export var paper_forward := 1.2
@export var paper_gravity := 9.8
## Papers stay where they land; past this many the oldest goes.
@export var papers_kept := 24
@export var fleck_count := 8
@export var crumb_count := 4
@export var fleck_size := Vector2(0.1, 0.17)
@export var fleck_colors := PackedColorArray(
		[Color(0.62, 0.3, 0.22), Color(0.8, 0.76, 0.7), Color(0.5, 0.24, 0.18)])
@export var fleck_seconds := 0.5

@export_group("Window lights")
@export var light_color := Color(1.0, 0.8, 0.48)
@export var light_at := 0.75
@export var light_step := 0.04               # seconds between one window and the next
@export var light_all_within := 0.6          # but every window within this
@export var light_hold := 10.0               # seconds lit; then they settle to the
@export var light_fade := 40.0               # building's own, too slowly to notice


## The roof's place at `t` seconds (see pose_roof).
func roof_at(t: float) -> float:
	return _between(pose_roof, t)


## The building's squash at `t` seconds.
func squash_at(t: float) -> float:
	return _between(pose_squash, t)


func fleck_color(i: int) -> Color:
	return fleck_colors[i % fleck_colors.size()]


func _between(values: PackedFloat32Array, t: float) -> float:
	for i in range(1, pose_times.size()):
		if t < pose_times[i]:
			return lerpf(values[i - 1], values[i],
					inverse_lerp(pose_times[i - 1], pose_times[i], maxf(t, 0.0)))
	return values[values.size() - 1]
