class_name WishKind
extends Resource
## One thing the neighbours of a closed block may ask for before all of them sign (Wishes).

## What makes it true: so many open rooms of a kind, so many more houses with every place taken, a
## piece on a special plot, one order of the Fixer's at the office of that very block, or one house as its `rule` says.
enum Sort { ROOMS, FULL_HOUSE, LAWN, WORD, HOUSE }
## What that house must be like (HouseRule), the easiest first: a home of the kind `room` on its top floor, with people in it;
## every place taken and no shop; two different shops, both with everybody they need; every place taken by at least
## `count` rooms, each of another kind.
enum Rule { VIEW, QUIET, SHOPS, ALIKE }

@export var id := &""
@export var sort := Sort.ROOMS
## The kind of room (its id), and how many of it or how many houses.
@export var room := &""
@export var count := 1
@export var rule := Rule.VIEW

@export_group("Its words")
## On its card, at most four words.
@export var title := ""
## The same in one or two words, on the minutes.
@export var short := ""
## What the houses that wait say on the petition, in two lines.
@export_multiline var asks := ""
## After "The others want" and "waits for".
@export var wanted := ""
## After "They heard" once it is true, the second line on a line of its own.
@export_multiline var heard := ""
## After "The rest", on the tag of its card, in two lines.
@export_multiline var once := ""
## What somebody calls from the block when it comes true; "" for nobody.
@export var cheer := ""
## On its button, before the price.
@export var button := ""
## On its card; null for what WishCards draws itself.
@export var picture: Texture2D
## Its `title`, `asks`, `wanted` and `once` when only one is still missing; null for the same.
@export var last: WishKind
