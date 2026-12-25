class_name Sight
extends Node3D
## A place in the city that a line at the bottom can take the player to (SaidLine): a click on it flies
## there, to where most of `spots` can be seen.

## The camera is there now, or soon will be.
signal looked

const TURNS: Array[float] = [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.7, -1.7, 2.3, -2.3, PI]

var spots: Array[Vector3] = []
## What it is, in a few words, for the edge of a photograph.
var caption := ""
## From how far, how steeply down (degrees), and from which side at best.
var away := 45.0
var pitches: Array[float] = []
var yaw := 0.0


func _init(at: Vector3, what: Array[Vector3], from: Vector3, metres: float, steep: PackedFloat32Array) -> void:
	position = at
	spots = what
	away = metres
	yaw = atan2(from.x, from.z)
	for degrees in steep:
		pitches.append(deg_to_rad(degrees))


## The middle of what there is to see.
func middle() -> Vector3:
	var out := Vector3.ZERO
	for spot in spots:
		out += spot / spots.size()
	return out


## From which side and how steeply down it is seen best.
func view(rig: GodCamera) -> Vector2:
	var yaws: Array[float] = []
	for turn in TURNS:
		yaws.append(yaw + turn)
	return rig.best_view(spots, global_position, away, yaws, pitches, 3.0)


func look(rig: GodCamera) -> void:
	rig.turn_to(view(rig))
	rig.fly_to(global_position, false, away)
	rig.sharp_at = global_position
	looked.emit()
