class_name EconomySettings
extends Resource
## Tunables for who lives and works in your buildings and what that brings in
## (economy.gd, training.gd). Open data/economy.tres in Godot and change values in the
## Inspector.

@export var tick := 0.5   # seconds between rounds
## A house in which nobody moves in is counted again only every so many rounds, so that no round is long.
@export_range(1, 8) var count_in := 4

## The rooms the headquarters asks for before any other building; any home will do for the small
## apartment.
## What a room says of its work: what it would earn with everybody there, or how many it needs.
@export var more_words := "%s more: %s"
## And over the house where they would bring the most.
@export var jobs_words := "Needs %d{%s}"
@export var gain_words := "+%d{person}   +%d{pull}"
@export var nobody_words := "$0, needs %d{person}"
@export var needs_words := "needs %d{person}"
## What a home that came along pulls here, of what it did (Carried).
@export_range(0.0, 1.0) var came_pull := 0.5
## A room of the house that came along, until its licence is valid (Districts.is_unlicensed), and on its tag.
@export var shut_words := "opens with your first block"
@export var unlicensed_words := "Win a block, and it opens for good."
@export var first_rooms: Array[StringName] = [&"mail", &"small_apartment", &"office"]

@export_group("Residents")
## People in a plain place, with no room built: they can't do anything.
@export var plain_per_place := 2
## Seconds a new home takes to fill.
@export var fill_seconds := 60.0
## What a home whose needs are not met keeps of its people and points (never under one
## resident).
@export_range(0.0, 1.0) var lacking_share := 0.5

## The people of a level-2 home whose needs are not met do only the plain jobs. (Not decided
## by Eilam: without it a laundry can be left out for nothing.)
@export var lacking_work_as_first := true

@export_group("The holiday pay")
## Money a second the headquarters pays at the start; its own rooms cost no money while
## it does.
@export var holiday_pay := 1.5
## The block won that City Hall notices, the seconds in the city until it does, and then
## those until the pay stops (0: at once).
@export var notice_block := 2
@export var notice_after := 30.0
@export var notice_seconds := 240.0

## The planner warns when a room would leave less than this coming in a second.
@export var low_income := 1.0

## What a room for work would make now, and with everybody it wants.
## Of a room in another's place: that one struck out, and pull that comes to as much as before.
@export var swap_for := "for {~%s}"
@export var swap_rooms := "%d rooms"
@export var swap_same := "the same"
@export var makes_words := "%s now, %s with %s"
## A room under City Hall's tape (Tapes).

@export_group("Stores")
@export var money_cap := 1000.0
@export var paperwork_cap := 200.0

@export_group("Training")
## Seconds a new training room takes to turn out its units.
@export var course_seconds := 30.0

@export_group("The god's attention")
## Signing over, taking, training and the Fixer go this many times as fast under the hand.
@export var attention := 2.0
