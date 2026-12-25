class_name WishSettings
extends Resource
## Tunables for the wishes on the petitions (wishes.gd). Load with load(), not preload():
## `kinds` is a typed array of a custom class.

const WORD_FIRST := 100   # more than any block has houses: who wants a word with the Fixer comes first

@export var tick := 0.25
## With so many blocks won every closed block writes its wish.
@export var from_blocks := 3
## This share of a block's houses (rounded up) signs whatever the others wait for.
@export_range(0.0, 1.0) var anyway_share := 0.5
## Seconds between two of the others once their wish is true and the pull is enough.
@export var join_gap := 10.0
## The Fixer's bar has so many parts; each one full has one more house sign at once.
@export var bar_parts := 4
## What an empty place in a house is taken to cost, to compare that wish with the others.
@export var place_worth := 50.0
@export var kinds: Array[WishKind] = []

@export_group("One certain house (HouseRule): what to do next in it")
@export var todo_add := "Add a %s"
@export var todo_move_up := "Move it to the top floor"
@export var todo_move_in := "Nobody has moved in yet"
@export var todo_take_out := "Take the %s out"
@export var todo_fill := "Fill %d more places"
@export var todo_fill_one := "Fill 1 more place"
@export var todo_two_shops := "Add two shops"
@export var todo_shop := "Add one more shop"
@export var todo_swap := "Swap one %s"
@export var todo_open := "Open the %s"
@export var todo_workers := "%s needs %d more people"
@export var todo_one_worker := "%s needs 1 more person"
@export var todo_one_more_kind := "Fit in one more kind of room"
@export var todo_seal := "Open the sealed floor"
## In a house it can't be done in.
@export var todo_elsewhere := "Not in this house. Try %s"
@export var todo_nowhere := "Not in this house"


func kind(id: StringName) -> WishKind:
	for k in kinds:
		if k.id == id:
			return k
	return null
