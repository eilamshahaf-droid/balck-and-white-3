class_name CampaignSettings
extends Resource
## Tunables for buildings signing over and offices being taken (campaigns.gd). Open
## data/campaigns.tres in Godot and change values in the Inspector.

@export var tick := 0.25                    # seconds between steps

@export_group("Signing over: the buildings of an open block, one at a time")
## Seconds for every place in the building's grid, stairs included.
@export var seconds_per_place := 3.0
## A Rep at the door makes it this many times as fast.
@export var rep_speed := 2.0
## Seconds before a Rep with nothing to do sets out to help at the next house.
@export var help_every := 3.0

@export_group("Taking an office the Fixer opened")
## Seconds one Rep takes for the first office, for the second, and so on; the last number holds
## from there on. Reps know the stairs by then. More Reps, up to this many, share the work.
@export var office_seconds := PackedFloat32Array([150.0, 120.0, 90.0, 60.0])
@export var office_reps := 2
## A Rep set down where there is no work, and why.
@export var nothing_for_reps := "nothing for a Rep here yet: %s"
## Said once by a Rep when an office is taken, and seconds it stays.
@export var stairs_line := "We know the stairs by now."
@export var missionary_line := "Have you got a minute for the Committee?"


## Seconds one Rep takes for an office when `held` were taken before.
func seconds_for_office(held: int) -> float:
	return office_seconds[mini(held, office_seconds.size() - 1)]
