class_name PlotKind
extends Resource
## Something the player can put on the empty plot of a big block, piece by piece (Plots).

## What every piece adds with all its visitors there, `step` of it.
enum Gives {
	PULL,        ## points of pull
	SHOP_PULL,   ## points of pull for every open shop of yours
	TAKING,      ## Reps take an office so much faster
	HASTE,       ## houses join, and Reps and Fixers work, so much faster
}

@export var id := &""
@export var title := ""
@export var gives := Gives.PULL
@export var step := 0.0
## What one piece gives, on the card (IconText); for a sum by shops how it comes about: how many
## points for each of how many shops.
@export var gain := ""
## The same as a sum on the tag, with a number in it: the points, or the percent.
@export var sum := "{pull}+%d"
## And what goes faster, on a line of its own.
@export var what := ""
## The longer sentence on the note under the hand.
@export var note := ""
## The piece that tells it apart, on the sign of a lawn that asks.
@export var sign_piece := 0
## The names of its four pieces, by their place on the plot.
@export var pieces: Array[String] = []


func piece(place: int) -> String:
	return pieces[place]


## Is it points of pull, or a share of something.
func is_pull() -> bool:
	return gives == Gives.PULL or gives == Gives.SHOP_PULL
