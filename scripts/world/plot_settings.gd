class_name PlotSettings
extends Resource
## Every number and word of the special plots (Plots, PlotView, PlotPapers). Open
## data/plots.tres in Godot and change values in the Inspector.

@export var kinds: Array[PlotKind] = []
## What the first piece on a plot costs, the second, and so on.
@export var prices: Array[float] = [200.0, 300.0, 400.0, 500.0]
## Visitors one piece needs; with fewer it gives that share.
@export var visitors := 80

@export_group("On the lawn")
@export var grass := Color("5c9457")
@export var path_color := Color("cdbf90")
@export var path_width := 0.7
@export var lift := 0.06
## Before the block is won.
@export var reserved := "Reserved"
## What a click on it says before that, and for how many seconds.
@export var not_yet := "Not yours yet."
## In a block whose office gave up by itself.
@export var theirs := "Theirs. They like it empty."
@export var not_yet_seconds := 2.5
@export var post := Vector2(3.4, 1.3)   # the board, metres
@export var post_high := 2.6
@export var post_paint := Color("f3ecd8")
@export var post_ink := Color("3a3128")
@export var post_font: Font
@export var wood := Color("a97b4a")
## The neighbours who stand there and ask, and their shirts.
@export var askers := 5
@export var ask_ring := Vector2(2.6, 1.7)
@export var shirts: Array[Color] = [Color("f28c28"), Color("2aa79b"), Color("f4d03f"), Color("f2b5d4"), Color("e74c3c")]
## A free part: its dashed edge, and what it is under the hand.
@export var edge_color := Color("f6f0d0")
@export var edge_width := 0.28
@export var edge_dash := Vector2(0.75, 0.5)   # long, and the gap
@export var edge_inset := 0.35
@export var hot_color := Color(1.0, 0.89, 0.36, 0.62)
## How solid a piece is that is only tried out.
@export var tried := 0.65
@export var pop_seconds := 0.45

@export_group("The visitors")
## Bodies that stand for the visitors of a full piece.
@export var bodies := 8
@export var walk_speed := 7.0
@export var walk_hop := 0.22
## Every so many seconds one of them goes home and another comes.
@export var change_seconds := 4.0
## Where they stand round the middle of a piece, metres.
@export var ring := Vector2(2.6, 2.15)

@export_group("Photographs")
@export var picture := Vector2i(400, 236)
@export var picture_plot := Vector2(13, 11)
@export var picture_from := 22.5
@export var picture_street := Color("7f8c8a")
@export var picture_ambient := 0.9
@export var picture_sun := 1.25

@export_group("Papers")
@export var asks := "Yours. Build what?"
## The same while a block won't sign before something stands on a lawn.
@export var asks_wanted := "Something for here?"
@export var asks_font := 24
## Under the words a picture of each that could stand there: its size, the gap, and the room round all of it.
@export var asks_picture := Vector2(66, 48)
@export var asks_picture_gap := 6.0
@export var asks_room := Vector2(14, 10)
@export var asks_high := 5.2   # metres over the lawn
## The four cards: one, the gap, and their distance from the lower edge.
@export var card := Vector2(250, 234)
@export var card_picture := 112.0
@export var card_gap := 16.0
@export var card_paper := Color("fffdf4")
@export var cards_up := 66.0
## In place of a sum by shops while there is none.
@export var no_shop := "a shop you open"
@export var have_one := "You have one"
@export var too_dear := "Not enough money yet"
## How near the camera comes for the cards, and how far below the middle of the screen the
## lawn's middle is left (as a share of that distance).
@export var look_from := 16.0
## "Back" in the corner, until the camera has moved on so far (metres).
@export var back_margin := 36
@export var back_until := 2.0
@export var look_down := 0.24
## From where it may look: turned so many degrees from now, and so steep. The first that sees most.
@export var look_turns: Array[float] = [0.0, 30.0, -30.0, 60.0, -60.0, 90.0, -90.0, 120.0, -120.0, 150.0, -150.0, 180.0]
@export var look_pitches: Array[float] = [50.0, 62.0]
@export var look_room := 6.0    # with no building so near it
@export var look_round := 1.7   # it should see so much further than the lawn
@export var tag_inset := 46.0     # left of the words, where its hole is
@export var tag_line := 24.0
@export var tag_beside := 18.0
## Seconds a tag waits for the hand on its way to it.
@export var tag_stays := 0.6
@export var square := 46.0
@export var square_gap := 10.0
@export var button := 36.0
## The photograph of a piece just taken out.
@export var photo := Vector2(132, 150)
@export var full_color := Color("6fae6a")
@export var empty_color := Color("e8e2c8")
@export var people_line := "%d of %d people"
## What a piece brings today, and with those who are still missing.
@export var brings_now := "%s now"
## On the foot of that tag: what a click on the lawn does, or how long the money still takes.
@export var buy_now := "Buy now, {coin}$%d"
@export var short_of := "{coin}$%d %s"
@export var with_more := "%s with{missing}%d more visitors"
@export var from_free := "From %d free block%s"
@export var from_taken := "From this block"
@export var stands_still := "Win this block back first"
@export var take_out := "Take it out: $%d back"
@export var paid_back := "$%d back"
@export var undo := "Undo %d s"


func kind(id: StringName) -> PlotKind:
	for k in kinds:
		if k.id == id:
			return k
	return null


func shirt(k: int) -> Color:
	return shirts[k % shirts.size()]
