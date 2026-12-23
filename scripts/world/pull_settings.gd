class_name PullSettings
extends Resource
## Tunables for freeing a block (pull.gd). Open data/pull.tres in Godot and change values
## in the Inspector.

@export var tick := 0.25                 # seconds between steps

@export_group("What a building asks")
## The first building of a block asks this many points, the second twice as many, and so
## on; every block freed before raises it by price_step.
@export var price := 40.0
@export var price_step := 15.0

@export_group("How long it takes")
## Seconds a building takes to come over when the pull is just what the whole block asks
## (or less), falling evenly to fastest_seconds at twice that.
@export var seconds := 50.0
@export var fastest_seconds := 25.0
## The god's hand over the building makes it this many times as fast, but never faster.
@export var hand_join := 1.5
