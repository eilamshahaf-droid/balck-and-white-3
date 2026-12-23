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

@export_group("Taking an office the Fixer opened")
## Seconds one Rep takes; more Reps, up to this many, share the work.
@export var office_seconds := 150.0
@export var office_reps := 2
## A Rep set down where there is no work, and why.
@export var nothing_for_reps := "nothing for a Rep here yet: %s"
@export var missionary_line := "Have you got a minute for the Committee?"
