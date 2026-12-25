class_name DollhouseSettings
extends Resource
## How the room editor looks (the UI brief, "the dollhouse"): the cutting mat, the house
## with its front off, the pictures of its rooms, the palette and the totals card.

@export_group("Screen")
@export var margin := 36.0
## The house stands between these two columns, under the title and over the hint.
@export var palette_width := 400.0
@export var card_width := 372.0
@export var title_room := 118.0
@export var hint_room := 96.0
## The title: how far down its middle is, how high and wide the arrows to the next houses are, the space between its parts, and
## the room its number has.
@export var title_middle := 50.0
@export var title_arrow := Vector2(88, 44)
@export var title_gap := 14.0
@export var title_number := 44.0
@export var title_plate := Vector2(60, 46)
@export var title_plate_font := 32
## How far over the foot of the screen the strip with the hint begins.
@export var hint_up := 60.0
@export var gutter := 92.0
## Where in the glove what it has hold of is.
@export var glove_hold := Vector2(0.45, 0.35)
## Seconds between updates of the numbers.
@export var refresh := 0.25

## Rooms placed until the tape with the mouse buttons goes.
@export var hint_rooms := 3

@export_group("Cutting mat")
@export var mat := Color("2f6b55")
@export var mat_line := Color(1, 1, 1, 0.09)
@export var mat_line_strong := Color(1, 1, 1, 0.24)
@export var mat_step := 20.0
## Every this many lines one is stronger.
@export var mat_every := 5

@export_group("House")
## The widest one bay is drawn (pixels); a big building shrinks to fit.
@export var bay_most := 140.0
@export var frame_dark := Color("6e4f31")
@export var frame_light := Color("b98f62")
@export var frame_width := 7.0
@export var roof := Color("3c3430")
@export var roof_height := 20.0
@export var roof_eaves := 14.0
## The white card between the rooms, and how thick it is round each.
@export var slab := Color("f4f1ea")
@export var slab_width := 5.0
## Inside it, the cut edge of the walls in the colour of the room's kind.
@export var edge_width := 4.0
@export var shadow := Color(0, 0, 0, 0.28)
@export var shadow_offset := Vector2(8, 13)
@export var stairs_wall := Color("e9e1d0")
## The staircase is quieter than the rooms beside it.
@export_range(0.0, 1.0) var stairs_alpha := 0.85
@export var number_radius := 15.0
@export var off_ground := "Not on the ground floor"
@export var ground_mark := 22.0   # the small house on the card of a room that must stand on its lowest floor
@export var ground_lit := Color("dba23a")
## A room closed for want of upkeep has its lights out.
@export var closed_shade := Color(0.13, 0.11, 0.1, 0.62)

## A place with no room of its own: plaster and boards, in a few drawings and their mirrors.
@export var bare_pictures: Array[Texture2D] = []
## The crate its people sit on, as a share of the place.
@export var crate := Vector2(0.52, 0.13)
@export var crate_wood := Color("c39a66")
@export var crate_edge := Color("8a6a44")
## Those people sit, so they are smaller, and pale: the colour of the wall and how much of it.
@export var first_people_tall := 0.5
@export var first_people_pale := Color(0.87, 0.847, 0.792, 0.45)

@export_group("In pencil")
## The paper a room in the line is drawn on, how hard the pencil is pressed (a power), the line
## round it and the name on the wood under it.
@export var tracing_paper := Color("eef1ee")
@export var pencil_press := 4.0
@export var pencil_line := Color("5d6361")
@export var pencil_edge := 3.0
## The same for what is only remembered, and the paper over its drawing.
@export var thin_edge := 1.5
@export var thin_paper := Color("eef1eea6")
@export var pencil_wood := Color("dfe4df")
@export var pencil_name := Color("8c9290")
## On a card when no more rooms can wait.
@export var line_full := "line full"
## On its ticket: its price; on the one that is next how much of it is there, in a room wide enough; and
## when it was just paid. Over the others under the hand: what a click does.
@export var ticket_still := "Click: build it all the same."
@export var ticket_choose := "Click: this one first. The rest waits."
@export var ticket_take := "Build this one"
@export var ticket_next_sum := "next, %s"
## On those after it.
@export var ticket_then := "then %s"
@export var ticket_paid := "paid"
## The eraser in its corner under the hand: its picture, how wide, how far from the corner, how
## large at least the place a click finds it, and the word on the wood.
@export var eraser: Texture2D
@export var eraser_wide := 40.0
@export var eraser_small := 26.0
@export var eraser_share := 0.25   # of the place at most
@export var eraser_inset := Vector2(4, 6)
@export var eraser_reach := 44.0
## A click there on a drawing just put down counts once the hand has moved so far.
@export var fresh_reach := 16.0
## And anywhere else on it after so many seconds: until then it is the second half of a double click.
@export var fresh_seconds := 0.5
@export var eraser_hint := "Rub it out"
## The tag that takes a room out: how high, free at its ends, half as wide as its x, how near counts as on it,
## what it says after the sum, and how long the hand rests on the room before it comes.
@export var take_out_high := 28.0
@export var take_out_pad := 7.0
@export var take_out_arm := 5.0
@export var take_out_near := 5.0
@export var take_out_back := " back"
## And on one that came with a floor City Hall had sealed; on a room of one place only the sum.
@export var take_out_found := "came with the seal, $0 back"
@export var take_out_words := "Take it out"
@export var take_out_after := 0.35
@export var take_out_seconds := 0.12
## The pointer, when a click would pencil a room in.
@export var pencil_degrees := 48.0
@export var draft_tape := Vector2(42, 17)
@export var draft_tape_inset := Vector2(4, 12)   # off the corner, so the name on the wood above stays free
@export var draft_tape_color := Color(0.925, 0.89, 0.71, 0.8)
@export var draft_tape_degrees := 38.0
## The ticket: where in the room, and its least size.
@export var ticket_at := Vector2(34, 8)
@export var ticket_size := Vector2(50, 26)
## Over the edge of a drawing that is paid for, while a room in the hand holds it up.
@export var ticket_waits := "Waits while you hold\na %s"
## The same once the hand is empty.
@export var ticket_soon := "built in %d s"
@export var ticket_degrees := -3.0
## Paid: the seconds the colour takes from the floor to the ceiling, and how far the ticket falls.
@export var rise_seconds := 0.4
@export var rise_drop := 60.0
## The part of those seconds in which its ticket falls off.
@export var rise_ticket := 0.6

@export_group("The next floor")
## A pale one on the roof, so high however high the house is, and the room it needs over it.
@export var next_floor := 46.0
@export var next_floor_room := 28.0

@export_group("City Hall's tape")
## A strip is so much of a floor high; what the room's edge says, and under the hand.
@export var tape_wide := 0.24
@export var tape_words := "shut: taped, %s"
## On the paper across a shop that has no licence yet: how large.
@export var shut_font := 17
@export var shut_pad := Vector2(12.0, 7.0)
@export var closed_no_money := "shut: no money"
@export var closed_no_paper := "shut: no {paper}"
@export var tape_hint := "Click to tear off his tape"

@export_group("Cellar")
## A row of it is so much lower than a floor; its frame, and the pavement over it, in pixels.
@export_range(0.0, 1.0) var cellar_high := 0.72
@export var cellar_frame := 5.0
@export var cellar_edge := Color("5a3a2c")
@export var pavement := 16.0
@export var pavement_over := 62.0
@export var pavement_color := Color("8f9496")
## Where a floor would be lower than this, only so many rows of the cellar look out from under
## the street, and the house slides up in so many seconds.
@export var cellar_floor_least := 84.0
@export var cellar_peek := 0.5
@export var cellar_slide := 0.3
@export var cellar_bricks: Texture2D = preload("res://assets/ui/cellar/bricks.png")
@export var cellar_light: Texture2D = preload("res://assets/ui/cellar/light.png")
## Without the bulb.
@export var cellar_dark := Color(0.05, 0.03, 0.03, 0.45)
@export var cellar_mark := "B"
@export var cellar_mark_paper := Color("3a2520")
## What hangs and stands about in it (RoomSettings.cellar_spots), drawn for places this wide.
@export var cellar_things: Array[Texture2D] = [preload("res://assets/ui/cellar/moustache.png"),
		preload("res://assets/ui/cellar/barrel.png"), preload("res://assets/ui/cellar/boxes.png"),
		preload("res://assets/ui/cellar/ladder.png")]
@export var cellar_drawn_for := 262.0
@export var cellar_bulb_picture: Texture2D = preload("res://assets/ui/cellar/bulb.png")
@export var bulb_seconds := 2.6
@export var bulb_swings := 2.5
@export var bulb_degrees := 14.0
## The rooms on its wall: the first, the second, and that one while it can't be had.
@export var chalk := Color(0.953, 0.937, 0.894, 0.9)
@export var chalk_faint := 0.5
@export var chalk_first: Texture2D = preload("res://assets/ui/cellar/chalk_secret.png")
@export var chalk_second: Texture2D = preload("res://assets/ui/cellar/chalk_rep.png")
@export var chalk_later: Texture2D = preload("res://assets/ui/cellar/chalk_later.png")
## The words keep so far from the outline's right side.
@export var chalk_inside := 12.0
@export var chalk_later_words := "%s later"
@export var chalk_free := "free"
@export var next_floor_pale := Color(1.0, 1.0, 1.0, 0.16)
@export var next_floor_button := 250.0
@export var next_floor_button_wide := 350.0
@export var next_floor_words := "+1 floor   $%d   {paper} %d"
@export var next_floor_sealed := "+1 floor   not with a seal"
## When it comes the house gives way and springs back: how much of its height, how long.
@export var next_floor_squash := 0.08
@export var next_floor_seconds := 0.45

@export_group("Buttons")
## Between those in the lower right corner, and from them to what lies over them.
@export var button_gap := 14.0

@export_group("Labels")
## The edge of every floor, with the names of the rooms over it. Floors lower than the last
## number have none, only the strip under the hand.
@export var strip_height := 26.0
@export var strip_wood := Color("dcc096")
@export var strip_edge := Color("a88658")
@export var strip_font := 15
@export var strip_floor := 56.0
## Words that say nothing about a room by themselves: they go first where its name doesn't fit.
@export var strip_plain := PackedStringArray(["Room", "Shop", "Center"])
## A second click this soon (seconds) after the house was opened is the end of a double click.
@export var second_click := 0.4
@export var first_people := "Free. Build here."

@export_group("People")
## A clothes-peg person: how tall for a floor's height, and how wide for its own.
@export_range(0.0, 1.0) var peg_height := 0.62
@export var peg_width := 0.29
@export var peg_step := 0.72
## Without places of their own they spread over the room from this share of its width to as
## far from its other end.
@export_range(0.0, 0.5) var peg_ends := 0.12
## Nobody stands nearer to the right wall than this share of a place.
@export_range(0.0, 0.5) var peg_wall := 0.25
## The people, one a column: level 1, below him with the hat of level 2, and below that as one
## of the old tenants. The last column is somebody missing.
@export var peg_sheet: Texture2D
@export var peg_people := 8
## How much of a picture's height a person without a hat fills, and where his feet are in it.
@export var peg_filled := 0.842
@export var peg_foot := 0.966

## The tenants who stay: how long they wave, how often each, how long one waits for the one
## before (a share of it all), and the paper and floor of their room.
@export var wave_seconds := 1.5
@export var waves := 3.0
@export var wave_gap := 0.12
## How far one leans over when he waves.
@export var wave_tilt := 0.13
## The first time you open a house that asked you in they stand with their backs to you: for how
## long, how long the turn takes, the back of a head (its middle over the feet and its half width,
## in heights), and how long what they say stands there.
@export var back_seconds := 0.45
@export var turn_seconds := 0.7
@export var back_at := 0.83
@export var back_wide := 0.115
@export var back_color := Color("d9cba6")
@export var greet_seconds := 3.0
## What they say when somebody tries to take their room: letters, room around them, tilt.
@export var tenant_font := 30
@export var tenant_pad := Vector2(14.0, 5.0)
@export var tenant_tilt := -2.0
@export var tenant_paper := &"paper_flowers_small"
@export var tenant_paper_tint := Color(0.86, 0.76, 0.58)
@export var tenant_floor := &"floor_lino"
@export var tenant_floor_tint := Color(0.72, 0.6, 0.45)

@export_group("Tracing paper")
@export var tracing := Color(0.97, 0.96, 0.92, 0.78)
## With a room in the hand, how dark the places are that can't take it, and the line round
## those that can.
@export var closed_place := Color(0.13, 0.11, 0.1, 0.5)
@export var open_width := 3.0
@export var ghost_width := 3.5
@export var ghost_dash := 9.0
## Over a room, so near its edge (in places) the free place beside it still comes first.
@export var swap_edge := 0.2
## The tick on a room just placed (pixels, and seconds it stays).
@export var placed_texture: Texture2D
@export var placed_size := 50.0
@export var price_jump := 9.0
@export var price_jump_seconds := 0.33
## Meanwhile the glove wags its finger: so often, this far to each side (radians).
@export var wag_swings := 2.0
@export var wag_angle := 0.3
@export var shake_px := 14.0
@export var shake_seconds := 0.4
## The next room of the same kind, beside the pointer (pixels), smaller and see-through.
@export var next_beside := Vector2(18, 20)
@export var next_scale := 0.7
@export_range(0.0, 1.0) var next_alpha := 0.85
@export var placed_seconds := 1.0
@export var note_pad := Vector2(12, 8)
@export var note_line := 22.0

@export_group("Room pictures")
## Pixels one bay of a picture is wide.
@export var picture_width := 240
## The camera stands this many metres before the open front and this high over its
## floor (in floors): near makes the rooms deep, high shows more of the floors.
@export var picture_distance := 21.0
@export var picture_height := 1.25
@export var ambient := Color("fff4e2")
@export var ambient_energy := 0.38
@export var sun := Color("ffeed2")
@export var sun_energy := 0.28
@export var sun_degrees := Vector2(-52, 16)
## The sun never reaches the right side wall: so much of its own paper shines, or it is a
## dark strip.
@export_range(0.0, 1.0) var dark_wall_light := 0.6
@export_range(0.0, 1.0) var sun_shadow := 0.6

@export_group("Totals card")
@export var card := Color("f8f3e6")
@export var rule_red := Color("e2655a")
@export var line_height := 31.0
@export var card_font := 18
## From the card's top to its first line, under its last, and to where the writing starts.
@export var card_top := 10.0
@export var card_foot := 18.0
@export var card_left := 22.0
## How long the card says what tearing a seal did to the exposure.
@export var seen_seconds := 3.0

@export_group("Photographs of the rooms that go")
## The hand rests on old rooms this long; then they lift (and grow by this share), and slide
## out to the table (seconds).
@export var photo_rest := 0.15
@export var photo_lift := 0.1
@export var photo_slide := 0.2
@export var photo_grow := 0.04
## Seconds in which one goes home again, or is gone for good.
@export var photo_off := 0.35
## The biggest one on the table, and how much smaller each is when there are three or more.
@export var photo_most := Vector2(290, 150)
@export var photo_many := 0.62
@export var photo_edge := 8.0
@export var photo_back := "{coin}$%d back"
@export var photo_back_paper := "{coin}$%d and %d{paper} back"
@export var undo_texture: Texture2D
@export var undo_words := "Undo  %d s"
## Clipped to the corner of the room that took their place: the biggest, where its middle is from that
## corner, and the next one from there; and how large one lies in the hole it left.
@export var clip_most := Vector2(112, 72)
@export var clip_at := Vector2(-22, 6)
@export var clip_color := Color("8b9095")
@export var clip_step := Vector2(-30, -10)
@export var photo_in_hole := 0.78
## What is short for a room that would take the place of others.
@export var swap_short := "%s. The old one stays until then."

@export_group("Like another house (PlanPhotos)")
@export var plan_title := "Like one of these?"
## Of a house in the district before.
@export var plan_before := "as back home"
@export var plan_as := "as house %d"
## Why each lies there (HousePlan.Why).
@export var plan_why := PackedStringArray(["earns the most", "pulls the most", "your newest"])
## A photograph, how far each is turned (degrees), the space between two, the paper's edge, and how
## high the house on it is.
@export var plan_small := Vector2(126, 200)
@export var plan_tilts := PackedFloat32Array([-3.0, 2.0, -2.0])
@export var plan_gap := 6.0
@export var plan_edge := 7.0
@export var plan_house := 72.0
## They slide out of the house so fast when a room is taken in the hand.
@export var plan_slides := 14.0
## The one under the hand.
@export var plan_large := Vector2(280, 290)
@export var plan_house_large := 140.0
@export var plan_number := Color("b07a1c")
@export var plan_price := "$%d · %d{paper}"
@export var plan_price_money := "$%d"
@export var plan_rooms := "%d rooms"
@export var plan_room := "1 room"
@export var plan_now := "%d now, %d as money comes"
@export var plan_windows := "windows $%d"   # what hangs under them, paid last
@export var plan_all_now := "all of them now"
@export var plan_stop := "Stop the builders"
@export var plan_built := "%d rooms still to build"
@export var plan_built_one := "1 room still to build"
@export var plan_remembered := "Your last rooms,\nin pencil"
@export var plan_build_all := "Build them all"
## And under it, without or with paper.
@export var plan_all_price := "$%d"
@export var plan_all_price_paper := "$%d and %d{paper}"
@export var plan_rub_out := "Rub them out"
@export var plan_stairs := "The stairs"
## How far the cross over a place that is taken stays off its edge.
@export var blocked_inset := 14.0


func says_little(word: String) -> bool:
	return strip_plain.has(word)


func plan_reason(why: HousePlan.Why) -> String:
	return plan_why[why]


func plan_tilt(k: int) -> float:
	return plan_tilts[k % plan_tilts.size()]


@export_group("Pull card")
@export var pull_paper := Color("ecdeb4")
@export var pull_size := Vector2(372, 148)
## The wish of the block for one certain house (WishNote): the slip, the picture on it, how far from its edge, the name's
## letters, and what it says once the house is there. The ring of blue pen round a room's name goes so far past it.
@export var wish_size := Vector2(372, 128)
@export var wish_picture := Vector2(159, 106)
@export var wish_edge := 11.0
@export var wish_font := 26
@export var wish_signs := "%d names sign"
@export var wish_signs_one := "1 name signs"
@export var ring_past := Vector2(12.0, 5.0)
@export var pull_wish := Vector2(28, 18)   # the picture of what a block waits for
@export var pull_title := "Pull on %s"
## With two blocks: the title, and the space between their bars.
@export var pull_both := "Pull on two blocks"
@export var pull_gap := 18.0
@export var pull_none := "Choose a block to win over"
@export var pull_all := "Every block is won"
@export var pull_joined := "%d of %d joined"
@export var pull_moving := "Enough, once they have moved in."
@export var pull_joins := "The next building joins"
@export var pull_more := "{pull}%d more for the next building"
@export var pull_watched := "Nobody joins while an inspector is watching"

@export_group("Palette")
## On a room that would leave hardly any money, or not enough paperwork, coming in.
@export var left_over := "It leaves %s."
## For a room that would use more paperwork than there comes in.
@export var paper_short := "You would use %.1f paper a second more than you make."
@export var paper := Color("eee0c1")
@export var paper_edge := Color("8d7a58")
@export var paper_new := Color("fff6da")
@export var new_word := "new"
@export var price_paper := " · %d{paper}"
## On the card of a room that goes only into the other sort of building.
@export var elsewhere_words := "office buildings only"
## A room with no place in the house is a low card (so high), with a few words where its price was: the shape
## fits nowhere, nor on the ground floor, it isn't for this sort of house, or stands there already.
@export var card_low := 28.0
@export var card_low_seconds := 0.2
@export var low_shape := "doesn't fit"
@export var low_ground := "no shop front"
@export var low_elsewhere := "offices only"
@export var low_there := "this house has one"
## A mail room or a laundry where one stands already: %s is what it brings.
@export var nobody_waits := "nobody waits for %s"
@export var card_most := 66.0
@export var card_gap := 10.0
## The picked card slides this far to the side.
@export var card_shift := 16.0
@export var chip := 15.0
@export var chips_width := 60.0
## A card that can't be had now.
@export var paper_pale := Color("dccfae")
## Under a price there isn't enough for: a coin that fills up, and how long it still takes.
@export var wait_words := "in %d s"
@export var wait_words_long := "in %d min"
## On a card that can't be paid yet, until the player has drawn a room.
@export var draw_words := "Draw, pay later"
## Over the room in the hand, what a click does: it pays, it is given, or old rooms bring more than it costs.
@export var offer_font := 20
@export var buy_words := "Buy now, "
@export var buy_given := "Put it here, $0"
@export var buy_back := "Swap, {coin}$%d back"
## The price and the line of a room that is given (RoomKind.first_given).
@export var given_price := "$0, then −%.1f{paper}/s"
@export var given_words := "with your Fixer"
## On the card of the home in the hand, while the house has not what it needs.
@export var needs_too := "needs %s too"
## The cards of rooms that can't be had yet: how high, where the lock is and its size, what
## the tape leaves out of RoomKind.locked_words; and how the lock drops off.
@export var closed_card := 50.0
@export var closed_lock_at := 150.0
@export var closed_lock := 26.0
@export var locked_prefix := "Opens "
@export var lock_seconds := 0.6
@export var lock_falls := 90.0
## How the cards of new rooms slide in.
@export var slide_seconds := 0.3
@export var slide_gap := 0.05
## The mat comes over the city, and off it again, in so many seconds.
@export var mat_seconds := 0.14


## How long a price still takes, `seconds` from now.
func wait_text(seconds: float) -> String:
	return wait_words % ceili(seconds) if seconds < 90.0 else wait_words_long % ceili(seconds / 60.0)


## The drawing for the bare place `cell`.
func bare_picture(cell: Vector2i) -> Texture2D:
	return bare_pictures[(cell.x + cell.y * 2) % bare_pictures.size()]

@export_group("The way to the windows")
## The tag (WindowsTag): how large, how far from the house, where the flower box is on it, and what it says.
@export var windows_size := Vector2(212, 54)
@export var windows_beside := 50.0
@export var windows_picture := Rect2(8, 0, 62, 50)
@export var windows_words := "The windows"

@export_group("The last house's photograph")
## Seconds before the last house of a block comes over that its photograph lies down, and how long it stays after.
@export var last_before := 10.0
@export var last_stays := 3.0
@export var last_slide := 0.35
@export var last_size := Vector2(236, 62)
@export var last_edge := 6.0
## How wide its picture is, how far it lies over the foot of the screen, and the writing.
@export var last_wide := 78.0
@export var last_up := 20.0
@export var last_font := 23
@export var last_words := "Last house, %s"
@export var last_final := "The last one!"
@export var last_done := "They're in!"
@export var last_look := "go and look"
## City Hall asked for a house back, and its neighbours sent him home: so long it lies there.
@export var last_no := "They said no."
@export var last_no_stays := 2.0
## Its camera: pixels taken for each on the screen, angle, sides tried, how steep, and how many houses away.
@export var last_sharp := 2.0
@export var last_fov := 40.0
## Of a street for an album: how wide it sees and how steeply down it looks (degrees), what is at least half as wide
## as what it shows, how near and far it may stand (metres), and what a free side counts beside the thing itself.
@export var album_fov := 40.0
@export var album_pitches: PackedFloat32Array = [28.0, 34.0, 44.0]
@export var album_least := 4.0
@export var album_from := Vector2(15.0, 58.0)
@export var album_free := 0.2
@export var last_turns := 8
@export var front_turned := 0.35   # from the front, a little from its side
@export var last_pitch := 42.0
@export var last_away := 1.7
