class_name PullSettings
extends Resource
## Tunables for freeing a block (pull.gd). Open data/pull.tres in Godot and change values
## in the Inspector.

@export var tick := 0.25                 # seconds between steps

@export_group("What a building asks")
## In a block with an empty plot (Plots) each asks only this share of the price (StageProfile): they'd like something there.
@export var plot_share := 0.75
## With so many blocks settled the homes can pull at two at once.
@export var two_from := 2

@export_group("How long it takes")
## Seconds a building takes to come over when the pull is just what the whole block asks
## (or less), falling evenly to fastest_seconds at twice that.
@export var seconds := 50.0
@export var fastest_seconds := 25.0
## With points enough for the whole block each takes this many times less.
@export var enough_speed := 1.0

@export_group("Signing for them")
## The god may fill in the form for the next building: can he, what it costs in paperwork,
## and the seconds his glove writes.
@export var form_on := true
@export var form_paperwork := 100.0
@export var form_seconds := 0.5

@export_group("The line before the next house")
## With enough for all: seconds between looks, metres between two people and off the wall,
## how fast they move up, and how high they hop doing it.
@export var line_refresh := 0.5
@export var line_gap := 1.3
@export var line_off := 2.6
@export var line_speed := 7.0
@export var line_hop := 0.35

@export_group("A block that can't be won yet")
## No block next to it is yours or free: why, and under that what to do (DistrictView lights those up).
@export var not_yet := "not next to yours yet"
@export var not_yet_hint := "Win a lit block first."
