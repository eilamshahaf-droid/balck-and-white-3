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


func kind(id: StringName) -> WishKind:
	for k in kinds:
		if k.id == id:
			return k
	return null
