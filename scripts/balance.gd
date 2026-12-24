class_name Balance
extends Resource
## What the paperwork pool starts with and how exposure fades (faith.gd). Open
## data/balance.tres in Godot and change values in the Inspector.

@export var exposure_decay := 0.0005         # per second, as the news moves on
@export var belief_start := 100.0            # paperwork in the pool when the game starts
