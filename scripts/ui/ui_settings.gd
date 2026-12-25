class_name UiSettings
extends Resource
## The interface's numbers and colours (the UI brief "the god's desk"); its looks
## (paper, tape, fonts) are in data/ui_theme.tres.

@export_group("Fewer papers at once")
## With so many of City Hall's men out only what concerns them opens by itself, and for so many seconds after.
@export var rush_men := 2
@export var rush_goes := 2.0
## What waited for that comes back so many seconds after it is over: the grant, then the decrees, then what the
## Secretary has to say.
@export var rush_decrees := 6.0
@export var rush_news := 10.0
## The minutes put up on their peg meanwhile: the words on their edge, the page being the step they are at, and how wide that is.
@export var minutes_word := "Minutes"
@export var minutes_page := "Minutes, page %d"
@export var minutes_up := 186.0

@export_group("Colours")
@export var ink := Color("2b2620")
@export var muted := Color("6f665a")
@export var red := Color("b3261e")
@export var good := Color("2c6a35")
## What the hand is on, and nothing else.
@export var yellow := Color("ffe45c")

@export var blue := Color("1f3f8a")
@export var brass := Color("c79a34")
@export var tape_color := Color("ecdeb4")
## A block that comes over by itself: its bars and the pull.
@export var freedom := Color("2fa39a")
## The same for words on pink.
@export var freedom_ink := Color("14615b")
@export var string_color := Color("f6f0e2")
## The god's own colour: faith, the yawn, whoever sleeps. Nothing else has it.
@export var god_paper := Color("e7e3f8")
@export var god_ink := Color("5a5290")
@export var paper_shadow := Color(0.08, 0.05, 0.02, 0.35)
## The hairline round a paper that is only to read.
@export var paper_edge := 0.22
## What can be pressed: how thick its lower edge is, how much darker, and how far it sinks (pixels).
@export var button_edge := 4.0
@export_range(0.0, 1.0) var button_dark := 0.38
@export var button_sinks := 3.0

@export_group("Desk")
## Seconds between updates of the numbers on screen.
@export var refresh := 0.25
## How much the paper dims while the game is paused (1 = not at all).
@export var pause_dim := 0.8
@export var version_alpha := 0.5

@export_group("Tape strip")
@export var strip_position := Vector2(14, 8)
@export var icon_size := 22.0
## Pixels between one thing on the strip and the next.
@export var strip_gap := 28
## The dial's scrap when no office is left to send anybody, and the seconds it stays.
@export var dial_nobody := "Nobody left to send"
@export var dial_nobody_seconds := 8.0
## After the row of blocks: how many are won of those needed.
@export var strip_to_go := "%d of %d blocks"
## A new thing drops onto the strip: from how high, how far it swings (degrees), the seconds,
## and those its place is yellow.
@export var slot_drop := 34.0
@export var slot_swing := 9.0
@export var slot_seconds := 0.4
@export var slot_flash := 0.9
## Seconds the paperwork is red when City Hall took some.
@export var taken_seconds := 1.0
## Pixels more between a number and its small text.
@export var number_gap := 5.0
@export var pin_texture: Texture2D
## What can be kept shows from this share of it on.
@export var cap_from := 0.8
## In place of the rate when no more can be kept; as long as it is, one falls off the strip
## every so many seconds: its size, how it falls (pixels a second), for how long.
@export var full_word := "full"
@export var spill_every := 2.0
@export var spill_size := Vector2(24, 24)
@export var spill_aside := 45.0
@export var spill_spin := 4.0
@export var spill_speed_up := 420.0
@export var spill_seconds := 0.9
## What each thing on the strip is, under the hand: paperwork, money, pull.
@export var strip_words: Array[String] = ["Paperwork, from offices. You can keep %d.",
		"Money, from shops. You can keep $%d.", "Pull: who lives in your homes, on the block you are winning over."]
@export var pull_shared := "Pull: who lives in your homes, on the blocks you are winning over."
## The first time the hand is on the pin of one, for so many seconds.
@export var pin_words: Array[String] = ["A Rep works for you on a house until it signs.", "They come from a Rep Center."]
@export var pin_seconds := 6.0
@export var pin_near := 6.0   # pixels round it

@export_group("Little pictures")
## Drawn in the same units, by UiIcon.Kind (the coin and the pin are photographs).
@export var icon_pictures: Array[Texture2D] = []
## Their size beside words, for each pixel of the words' height: how large a drawing's pixel
## is, how high a photograph stands. Then the pixels left on each side.
@export var icon_scale := 0.0285
@export var icon_photo := 1.3
@export var icon_space := 2.5

@export_group("Row of blocks")
## A slot of the district that is free (its colours, and how crooked each lies) or taken.
@export var free_colors: Array[Color] = [Color("2fa39a"), Color("7d5fb2"), Color("e8833a"), Color("6aa84f")]
@export var row_tilts: Array[float] = [-7.0, 5.0, -4.0, 6.0, -6.0, 4.0]
@export var taken_gold := Color("f0bb35")
@export var taken_edge := Color("7a5210")
## Between two slots, for a slot's height.
@export var row_gap := 0.5
@export var row_words := "%d free, %d taken, %d to go."
## On the key, and on the block the clerk is after.
@export var row_wanted := "Wanted back in %d:%02d"
## The red tape round that one, how wide for a slot's height.
@export var row_tape := 0.2
@export var row_goal := " Four free: Freedom."
@export var row_taken_near := "2 taken. One more and it is Control."
## One side has enough: which ending it is is certain, and what is still to be won; or nothing.
@export var row_free_sure := "%s free. %s more to go."
@export var row_free_all := "All of them. It is Freedom."
@export var row_taken_sure := "%s taken. %s more to go."
@export var row_taken_all := "All of them. It is Control."

## A block just won falls into its slot from this many times its size.
@export var row_falls_from := 3.0

@export_group("A block won: its slot fills, and for the first one a banner hangs under it")
@export var party_row_tall := 30.0
@export var party_row_top := 118.0   # under what hangs from the strip
@export var party_row_seconds := 6.0
@export var party_fall_seconds := 0.7
@export var party_banner := Vector2(470, 108)
@export var party_tilt_degrees := -3.0
## Pixels between the row of blocks and the banner.
@export var party_string := 22.0
@export var party_banner_seconds := 6.0
@export var party_free := "%s is free!"
@export var party_taken := "%s is yours!"
## How it fell; under the row for every later one.
@export var party_fell_free := "They signed themselves out."
@export var party_fell_taken := "%s and a stamp."
@export var party_reps: Array[String] = ["No Rep", "One Rep", "Two Reps"]
@export var party_numbers: Array[String] = ["None", "One", "Two", "Three", "Four", "Five", "Six"]
## Scraps of confetti for the first block and for a later one: how big, how fast they fall.
@export var party_scraps := 110
@export var party_scraps_later := 36
@export var party_scrap := Vector2(20, 11)
@export var party_fall := Vector2(150, 300)
@export var party_gold: Array[Color] = [Color("e0ad3c"), Color("f2c14a"), Color("f7f0dc"), Color("b98420")]

@export_group("A house as a small flat picture (HousePicture)")
@export var house_roof := 7.0
@export var house_empty := Color("fffdf6")
@export var house_stairs := Color("8a5a34")
@export var house_step := Color("f0dcb8")
@export var house_sealed := Color("9a7245")   # a floor behind City Hall's seal
## How far the color of a room only pencilled in is gone.
@export var house_pale := 0.6
## On the tag of a house of yours, and on its sign under the hand.
@export var house_on_tag := Vector2(190, 100)
## What an office holds, on its tag.
@export var held_on_tag := Vector2(190, 118)
@export var house_on_sign := Vector2(150, 88)

@export_group("Help (H)")
@export var help_click := "CLICK a building"
@export var help_lift := "LIFT Reps and inspectors"
@export var help_eye := "The eye sends inspectors."
@export var help_more := "Help (H)"
## After so many seconds in a city it is only the sign.
@export var help_more_font := 16
@export var help_gap := 8.0
@export var help_favour := "CLICK an office   ·   RIGHT CLICK: he waits"
## The strip is so far from the edges of the screen, over the version.
@export var help_edge := 28
@export var help_size := Vector2(740, 362)
@export var help_margin := 90.0
@export var help_paper := Color(0.98, 0.955, 0.905)
@export var help_ruled := Color(0.55, 0.68, 0.88, 0.45)
@export var help_rule := 28.0
@export var help_title := "YOUR HAND CAN"
@export var help_heads: Array[String] = ["Throw him", "Any building", "Your house", "Joining you"]
@export var help_lines: Array[String] = ["inspectors, as far\nas you can", "click, then choose\nwhat happens",
		"click: its rooms\nhold: a floor more", "knock once,\nand they hurry"]
@export var help_tags: Array[String] = ["Rooms", "Send", "+ Floor"]
## A key and what it does, by turns; and what the last one on the first row does.
@export var help_keys: Array[String] = ["drag", "or", "W A S D", "move the city", "wheel", "zoom", "1", "home", "SPACE", "pause", "ESC", "menu"]
@export var help_home := "home"
@export var help_suit := Color(0.23, 0.29, 0.42)
@export var help_skin := Color(0.96, 0.78, 0.58)
@export var help_kraft := Color(0.79, 0.63, 0.44)
@export var help_wall := Color(0.53, 0.58, 0.87)
## The little rooms behind a click on your house.
@export var help_rooms: Array[Color] = [Color(0.62, 0.74, 0.92), Color(0.66, 0.84, 0.8), Color(1, 1, 1),
		Color(0.91, 0.75, 0.42), Color(0.55, 0.35, 0.21)]

@export_group("Two ways to win a block, on the minutes")
## The slip under one that is more urgent: how far it sticks out, and its tilt.
@export var slip_under := Vector2(10, 12)
@export var slip_under_tilt := 2.0
@export var ways_height := 236.0
## The slip is this wide while it shows them.
@export var ways_width := 462.0
## The upper part of each card; under it is what the way leaves you with: its paper and its
## line. In the second the number of houses in the block.
@export var ways_upper := 116.0
@export var ways_paper: Array[Color] = [Color("e6f2e4"), Color("fbeec6")]
@export var ways_leaves: Array[String] = ["They stay free. One\nof them asks you in.",
		"All %d houses are\nyours to build in."]
@export var way_skin := Color("e6bf87")
@export var ways_walls: Array[Color] = [Color("b9c6ea"), Color("f2dca6")]
@export var ways_gap := 44.0
## Between the two: a plus in a white circle, as both may run.
@export var ways_plus := Color("1f3f8f")
@export var ways_plus_size := 17.0
@export var ways_pictures: Array[String] = ["{house} {arrow} {pull}", "{fixer} {arrow} {rep}"]
@export var ways_titles: Array[String] = ["Win them over", "Send the Fixer"]
@export var ways_lines: Array[String] = ["more homes", "Reps take the office"]

@export_group("Shops")
## On a room's card, after its workers.
@export var more_to_find := " %d more to find"
@export var hats_to_find := " %d hats to find"
@export var hat_to_find := " 1 hat to find"

@export_group("What the pull asks")
@export var pull_next := "next {house} at %d"
## A freed block makes the next houses dearer: for so many seconds it says from what to what, and why.
## With two blocks to pull at.
@export var pull_two := "for %d blocks"
## Under a number on the strip, for so long: the room that is new, and what it takes off that.
@export var why_words := "%s: -%.1f/s"
@export var why_seconds := 3.0
@export var why_signed := "Signed for %s"
@export var pull_dearer := "next {house} at {~%d} %d, you won a block"
@export var dearer_seconds := 8.0

@export_group("The money's row")
## What hangs under the strip, a line high each (PayScrap, NextScrap, GrantTag): where the first begins, clear
## of the minutes slip, how far under the strip on its thread, how high, and the type's line and size.
@export var money_row_left := 404.0
@export var money_row_down := 14.0
@export var money_row_high := 36.0
@export var money_row_pad := 14.0
@export var money_row_base := 24.0
@export var money_row_line := 25.0
@export var money_row_font := 18
## The holiday pay; what stands between bars is a number.
@export var pay_says := "City Hall pays you |+$%.1f/s| by mistake"
@export var pay_notice := "City Hall pays you |+$%.1f/s| by mistake, |%s| left"
@export var pay_short := "|+$%.1f/s| by mistake, |%s| left"
## So many seconds before its end it hangs there again; and what the note about the money says of it meanwhile.
@export var pay_last := 30.0
@export var pay_extra := "\nCity Hall pays you $%.1f/s of it by mistake"
@export var pay_extra_ends := ", %s left"
## When it is over it says so for so long, and the money has the old rate beside the new.
@export var pay_gone := "City Hall has noticed."
@export var pay_lost := "You lose |$%.1f/s|."
@export var pay_gone_seconds := 8.0
## The seconds the whole sentence is there at first and once a block is missed, and the last ones, in red.
@export var pay_open_seconds := 8.0
@export var pay_notice_seconds := 6.0
@export var pay_red := 20.0

@export_group("The Secretary asks")
## After so many seconds with nothing done and nothing coming the Secretary raises a hand for so
## long; the next time so many seconds later at the earliest (QuietWatch).
@export var quiet_seconds := 40.0
@export var quiet_asks := 20.0
@export var quiet_again := 180.0
## Not while a house has signed so much of its name.
@export var quiet_nearly := 0.7
@export var quiet_words := "%s: ask me"
## Further than so many metres from the middle of the picture, or outside it, they walk to the
## headquarters first, so many seconds at most.
@export var quiet_near := 40.0
@export var quiet_way := 45.0
## The arm: where its shoulder is on them and how long it is (metres), how it leans and waves.
@export var quiet_shoulder := Vector3(0.45, 1.9, 0.0)
@export var quiet_arm_long := 1.5
@export var quiet_arm := -22.0
@export var quiet_wave := 16.0
@export var quiet_waves := 0.9
@export var quiet_skin := Color("cf9f68")

@export_group("What the money is saved up for")
## The room the player saves for (SavingBar, Hud): the scrap that says which, and a line more on
## the room editor's card; the bar behind the number, and the number.
@export var saving_height := 32.0
@export var saving_line := 26.0
@export var saving_for := "saving for a%s %s"
## What is built next (NextScrap): its words, how large the room's picture is, the bar under it, how many of those
## after it hang below under the hand, and how high each is.
@export var next_words := "next, house"
@export var next_house := "house"
@export var next_then_words := "and then"
@export var next_waits := "waits till you're done"
@export var next_picture := Vector2(40, 24)
@export var next_bar := 5.0
@export var next_then := 2
@export var next_row := 34.0
@export var saving_bar := Vector2(92, 15)
## Between it and City Hall's mistake beside it.
@export var saving_gap := 14.0
@export var saving_fill := Color("dba23a")
@export var saving_of := "%s%d of %s%d"

@export_group("Paid actions")
## Buttons and pages fly from the strip to the building paid for: one for so much money
## or paperwork, up to `paid_most` of each.
@export var paid_per_button := 25.0
@export var paid_per_page := 8.0
@export var paid_most := 6
@export var paid_size := 30.0
## They shrink to this share of it on the way.
@export var paid_shrink := 0.6
@export var paid_seconds := 0.6
@export var paid_stagger := 0.05
@export var paid_arc := 90.0
@export var paid_spin := 4.0
## Seconds the red amount taken stands over the rate, and seconds it then fades.
@export var spent_seconds := 1.5
@export var spent_fade := 0.4

@export_group("Action tags")
@export var tag_texture: Texture2D
@export var tag_size := Vector2(290, 80)
## A tag that can't be had, or isn't the one to pick: the same card in
## grey (this times the kraft), and its title.
@export var tag_pale := Color(0.985, 1.21, 1.555)
@export var tag_pale_ink := Color("7a7268")
## The bar along the lower edge of a tag that has to wait for something (pixels).
@export var tag_bar := 7.0
## What turns the card yellow under the hand.
@export var tag_hot := Color(1.31, 1.52, 0.86)
## The tags close when the camera moves their building so many pixels.
@export var tag_camera_px := 40.0
## Until a tag has been chosen once, a glove slides to the first one while the button is
## held: how large it is, and seconds for one slide.
@export var glove_texture: Texture2D
@export var teach_size := Vector2(38, 72)
@export var teach_seconds := 1.1
## The arc the column of tags follows, round the fingertip (pixels).
@export var tag_arc_radius := 230.0
## A small tag that hangs on another one, from its lower corner on, so far to the side and down.
@export var tag_small := Vector2(172, 34)
@export var tag_small_at := Vector2(166, 16)
## Pixels between one place in the column and the next.
@export var tag_spacing := 80.0
@export var tag_tilt_degrees := 8.0
## The tag pointed at grows this much.
@export var tag_grow := 1.12
## Long notes shrink down to this font size to fit the tag.
@export var tag_min_font := 14
## Each action's place in the column (0 at the top), the same on every building, so the
## hand learns where it is. Actions not listed take the first free places.
@export var tag_slots := {
	&"rooms": 0, &"floors": 1, &"sills": 2,
	&"sign": 0, &"send": 1,
	&"form": 0, &"last": 0, &"win": 1, &"fixer_else": 2, &"fixer": 3,
}

## A tag that was chosen stays so many seconds with a tick (pixels) on it, and takes the clicks
## that fall on it, so that none reaches the house behind.
@export var tag_used_seconds := 1.0
@export var tag_tick := 30.0
## A click on a price that is only a moment too early waits so many seconds for the rest, while
## the price shakes: seconds, times a second, pixels.
@export var early_seconds := 1.0
@export var early_shakes := 0.45
@export var early_speed := 7.0
@export var early_px := 7.0
## The tag that sends Reps to an office the Fixer has opened.
@export var send_words := "Send %d Reps"
@export var sign_again := "The %d who joined\nsign again, for you"
@export var send_free := "{rep} %d free"
@export var send_enough := "enough Reps are on their way"

@export_group("An office opened")
## City Hall's tape across its front (pixels): how high, how far down the wall (a share of it),
## the seconds before it snaps and while it falls, how far it swings (degrees) and drops, and
## the little dashes where it snapped.
@export var opened_tape := 26.0
@export var opened_down := 0.35
@export var opened_snap := 0.35
@export var opened_fall := 1.5
@export var opened_swing := 68.0
@export var opened_drop := 620.0
@export var opened_dash := 16.0

@export_group("Cuff tag")
## Metres above the hand's origin where its cuff is.
@export var cuff_lift := 1.6
## Where the tag hangs from the cuff (pixels across and down).
@export var cuff_string := Vector2(46, 10)
@export var cuff_height := 78.0
## On its yellow foot: what a click on it or its house opens, and how high that is.
@export var cuff_plan := "Plan it"
## With dots where it opens more than one thing, or something with a price.
@export var cuff_opens := "%s..."
@export var cuff_foot := 30.0
## On the tag of a house of a block you took; and of one just put first.
@export var cuff_joins := "Joins you in %d s"
@export var cuff_next := "Next!"
@export var cuff_two_wide := 268.0   # with two buttons there
## On the neighbours in line to sign, with the hand within so many pixels of one.
@export var cuff_line := "In line\n{pull} for all"
@export var cuff_line_reach := 26.0
## Pixels from the tag's end to its punched hole.
@export var cuff_hole_inset := 32.0
@export var cuff_eyelet := 10.0

@export_group("Refusal note")
@export var note_paper := Color("f3e6c8")
@export var note_padding := Vector2(18, 14)
@export var note_line := 25.0
## The torn lower edge: a tooth this wide, up to this deep.
@export var note_tooth := Vector2(13, 7)
## Seconds it stays, how far the hand may move before it goes (pixels), and its fade.
@export var note_seconds := 3.0
@export var note_leave := 180.0
## Pixels between the note and the outline of the building it is about.
@export var note_clear := 10.0
@export var note_fade := 0.2
@export var note_title := "Not yet."
## The hand rested so many seconds on a house that nothing hurries, as if that helped: said once in a game.
@export var hurry_after := 5.0
## The ring round the glove while the hand hurries somebody of yours (pixels).
@export var hurry_ring := 38.0
@export var hurry_ring_width := 7.0
@export var hurry_no := "City Hall's block: your hand can't hurry it"

@export_group("What City Hall holds: the card under the name of a closed office")
## As wide as this share of the wall it hangs on, at least (and wide enough for its name) and
## at most (pixels).
@export var held_share := 0.7
@export var held_least := 64.0
@export var held_most := 190.0
@export var held_edge := 6.0
## How far under the roof it hangs, and how high a line of words is.
@export var held_string := 26.0
@export var held_line_tall := 26.0
@export var held_name_font := 24
@export var held_envelope := "Envelope"
@export var held_lawn := "Lawn"
@export var envelope_paper := Color("c79a63")
## The seal on the red tape across its corner, at most so large.
@export var bound_seal := 17.0
@export var seal_color := Color("7a1719")
## What is printed on the tape across the front of an office (OpenedTape).
@export var held_tape_words := "HELD BY CITY HALL"
@export var held_tape_font := 15
## The block is won: seconds the card falls, how far (pixels), how far it turns (degrees), and
## how far the torn halves of the tape fly.
@export var held_falls := 0.6
@export var held_drop := 160.0
@export var held_turn := 24.0
@export var held_tear := 46.0

@export_group("The building under the hand")
## The hand is on a building that asks nothing of you.
@export var sealed_line := "One floor sealed: %s"
@export var floors_sealed := "not with a seal"
@export var free_line := "Free. They run it themselves."
## A building of the block that gave up.
@export var left_line := "Closed for good. Nobody misses it."
@export var asks_line := "Their house, your rooms."
@export var asks_short := "Their %s needs %d worker%s.\nBuild homes here."
## On the tag that turns the homes to another block: what the one they leave does, and how
## many of it stay with you.
@export var waits_words := "%s waits"
@export var waits_stay := ", %d of %d stay"
## And on that of a second block, when both can be won at once.
@export var both_words := "As well as the %s"
## The Fixer sent to a block that was free before City Hall got a house of it back.
@export var would_be_ours := "It would be ours, not theirs"

@export_group("Papers")
## How ragged the ends of a torn scrap are (pixels).
@export var torn_edge := 5.0
@export var card := Color("f1dfb6")
@export var pink := Color("f4c9c4")
@export var gold := Color("e0ad3c")

@export_group("The last name")
## The sheet that asks where the Fixer works too: its size, how far down it lies and its tilt, where the two cards
## begin, and round and between them; the picture on each, and what each does.
@export var last_title := "The last name"
@export var last_ways: Array[String] = ["Let them sign", "Take them"]
@export var last_note := "sign, or be taken?"
@export var last_size := Vector2(470, 248)
@export var last_top := 122.0
@export var last_tilt := -0.8
@export var last_cards_at := 92.0
@export var last_inset := 22.0
@export var last_gap := 18.0
@export var last_tile := Vector2(48, 20)
## Seconds after it opened in which a click on it does nothing.
@export var last_grace := 0.5
## On the petition's last line meanwhile.
@export var last_waits := "waits for you"
## One name in the row of those who have signed (SignedRow).
@export var signed_step := 22.0
## On the Fixer's tag at a block that comes over by itself, and on what calls that off.
@export var joining_too := "They're joining too.\n%d name%s to go."
@export var coming_over := "They are already coming over"
@export var stop_words := "Stop the neighbours"

@export_group("Fixer's cards")
@export var fixer_width := 320.0
@export var fixer_height := 106.0
## So much higher is the card of a loud action, for the head of whom it brings, and that.
@export var fixer_loud := 12.0
## A line more when it brings more of them (ExposureDial.warning).
@export var fixer_warn := 24.0
@export var fixer_head := Vector2(38, 35)
## The same with too many eyes on him, and what it says then.
@export var fixer_low := 78.0
## In their place while he is on his way.
@export var fixer_waits := 48.0
## The slip over his cards that they have heard of him.
@export var fixer_heard := 58.0
@export var fixer_waits_words := "His %s jobs wait at the door."
@export var waits_paper := Color(0.11, 0.12, 0.2, 0.82)
## The button over them that signs for the next house of that block.
@export var fixer_sign := 48.0
@export var fixer_eyes := "{eye} too many eyes"
## Between two cards, and from the building to the column.
@export var fixer_gap := 18.0
@export var fixer_clear := 60.0
## The pink card of the key building he is at: its size, and how high on the screen the cards beside it may go.
@export var case_width := 330.0
@export var case_height := 116.0
@export var case_top := 72.0
## So much taller while the neighbours sign too, and what it says then.
@export var case_race := 92.0
@export var case_race_header := "WHOEVER IS FIRST"
@export var case_neighbours := "The neighbours: %d to go"
@export var case_neighbours_wait := "The last name waits for you"
@export var case_fixer := "Your Fixer: %d to go"
## What the names of the neighbours have filled of the bar, a line of its own.
@export var case_let_in := "The neighbours let him in: +%d%%"
@export var case_let_in_height := 24.0
## The yellow button on a card, and how much taller the card is with it.
@export var case_button := 36.0
@export var case_order_height := 26.0
## How far the marks on his bar stick out of it.
@export var case_mark := 4.0

@export_group("Yellow buttons")
## A button that can't be had now.
@export var button_off := Color("c9c2b6")
## The one that lowers the exposure: with paper enough for it, and without.
@export var bury_size := Vector2(330, 52)
@export var bury_brief := Vector2(168, 40)
@export var bury_it := "Bury it {paper} %d"
@export var bury_words := "Bury the file {paper} %d  {eye} %d%% {arrow} %d%%"
@export var bury_short := "Bury the file {paper} %d, you have %d"

@export_group("Signs")
@export var kraft_texture: Texture2D
@export var kraft_tint := Color(1.1, 1.09, 0.95)
@export var kraft_edge := Color(0.235, 0.157, 0.078, 0.6)
@export var twine := Color("6b5a45")
## The middle of a sign's left hole; the right one mirrors it.
@export var sign_hole := Vector2(36, 18)
@export var sign_hole_size := 6.0
@export var pause_title := "BACK IN 5 MINUTES"
@export var pause_line := "Paused, but you can still plan. Space to go on."
@export var pause_sign_size := Vector2(460, 112)
@export var pause_sign_at := Vector2(440, 104)
## The strings: where they leave the number strip, and how far they lean in.
@export var pause_string_top := 52.0
@export var pause_string_lean := 14.0
## Seconds the colour takes to go, and the pixels the sign drops meanwhile.
@export var pause_fade := 0.2
@export var pause_drop := 24.0
## Seconds the whole sign hangs before it pulls up, and the pixels that still show then.
@export var pause_whole_seconds := 2.0
@export var pause_peek := 40.0
@export var pause_foot := "Paused. Space to go on."

@export_group("Menu")
@export var menu_dim := Color(0.1, 0.08, 0.06, 0.5)
@export var menu_header := "CITY HALL · WINDOW 3"
@export var menu_title := "OUT TO\nLUNCH"
@export var menu_line := "(the city waits; it is used to it)"
@export var menu_back := "Back to work"
@export var menu_settings := "Settings"
@export var menu_quit := "Quit to title"
@export var menu_promise := "Quitting files the city as it stands"
@export var menu_warning := "The city can't be saved here. Quitting ends it"
@export var ask_title := "Withdraw the request?"
@export var ask_stay := "Stay"
@export var ask_quit := "Quit"
## Places from the middle of the screen's top edge.
@export var menu_sign := Rect2(-270, 140, 540, 330)
@export var menu_sign_tilt := -2.0
@export var menu_pin := Vector2(0, 92)
@export var menu_pin_size := 30.0
@export var menu_clock := Vector2(462, 140)
@export var menu_clock_size := 38.0
@export var menu_buttons_at := 536.0
@export var menu_warning_at := 640.0
@export var ask_sign := Rect2(-250, 330, 500, 130)

## The line round the house that signs over next (JoinOutline): how thick, how near to it a paper
## folds to a pin and how big that is, the font and rows of the paper beside it, and from how
## much of the screen's width on the house is too near for all that.
@export_group("The house that joins next")
@export var join_line := 7.0
## White edges stay along the colour that fills it.
@export var join_edge := 1.5
@export var join_near := 90.0
## So many pixels beside the house the hand helps it still, and not the neighbour it is on.
@export var join_beside := 40.0
## Its line springs open so far when it comes over, in so many seconds.
@export var join_spring_px := 46.0
@export var join_springs := 0.7
@export var join_font := 20
@export var join_row := 26.0
@export var join_too_wide := 0.6

@export_group("The open paper, and the pins")
## An open paper stands so far beside its house, with an edge so long that points at it (pixels);
## a pin is so large, stands so high over its roof, and City Hall's have a red foot so high.
@export var open_gap := 26.0
## The open paper stays on its side of the house until another is better by this share of the paper.
@export_range(0.0, 1.0) var open_stays := 0.25
@export var open_tip := 22.0
@export var pin := Vector2(52, 54)
## The Fixer's sign at the edge while he has nothing to do.
@export var pin_asks := Vector2(270, 54)
@export var pin_string := 40.0
@export var pin_foot := 11.0
## Seconds the hand has to be on another house before its paper opens, and before one closes when the
## hand goes from the house to its paper or to nothing.
@export var open_after := 0.08
@export var open_keeps := 0.45
## Seconds the hand may still swing over other houses after it let somebody go.
@export var open_swings := 0.7
## Taken for the size of a paper that wasn't drawn yet, and how long (seconds) its place has to be free before
## it opens there again.
@export var open_guess := Vector2(236, 104)
@export var open_free_for := 1.5
## A mouse that moved less than this (pixels) rests. And how long nobody was in reach to be lifted before a paper opens.
@export var open_moves := 3.0
@export var open_free_of_men := 0.35


@export_group("City labels")
## How high over its roof a label hangs.
@export var strip_string := 58.0
## What is pinned to a building stays inside these (DeskFrame): under the number strip, so far
## from the other edges and the right column, and so far from its own roof.
@export var frame_top := 72.0
@export var frame_edge := 24.0
@export var frame_gap := 12.0
## A label about something out of sight (EdgeLabel): how far it stays from the upper edge,
## where the slips lie, and from the lower, where the hints do, and how big its arrow is.
@export var edge_head := 172.0
@export var edge_foot := 72.0
@export var edge_arrow := 13.0
## The way back when no building of the town is on the screen: the room round its words, and how
## often it looks.
@export var home_room := 104.0
@export var home_refresh := 0.4
@export var strip_most_pins := 3
@export var scrap_height := 24.0
## A label folded to one short line while a paper is open on the desk.
@export var fold_font := 16
@export var fold_height := 26.0
@export var fold_string := 22.0

@export_group("The wishes on the minutes")
@export var wish_row_card := Vector2(84, 80)
@export var wish_row_gap := 6.0

@export_group("One post on every roof")
## Between two boards on it (pixels); a board the hand is so near stands still; and so many seconds a click on
## the place one has left still means it.
@export var post_gap := 3.0
@export var post_near := 40.0
## And between the pins of two offices.
@export var post_apart := 6.0
@export var post_trace := 0.4
@export var strip_fast := "twice as fast"
## Once in a game, when the button has been held on such a house for so many seconds, for how
## long it stays up.
@export var strip_rest := "No need to press. Just rest it there."
@export var strip_rest_after := 2.0
@export var strip_rest_seconds := 6.0
@export var strip_signing := "joins you in %d s"
@export var strip_rep := "Send a Rep"
@export var strip_last := "The last name"
@export var strip_rep_comes := "a Rep is on the way"
@export var strip_taking := "yours in %d s"
## With somebody there who came over by himself.
@export var strip_again := ", %d sign again"
@export var strip_joining := "joins in %d s"
## After those: what the School and the Health Centre take off it.
@export var strip_school := "  {school}-%d s"
@export var strip_health := "  {health}-%d s"
@export var strip_watched := "Inspector watching. Lift him!"
@export var strip_joined := "%d of %d joined"
@export var strip_waiting := "%d of %d joined, {pull}%s"
## With two blocks being won, of the one that has none of the pull now.
@export var strip_turn := "%d of %d joined, waits its turn"
## The pull against what the next building of a block asks.
@export var pull_short := "%d of %d"
@export var pull_enough_next := "%d, next %d {tick}"
## On an office while there is no Fixer.
@export var hire_words := "Know a man for this?"
@export var hire_price := "hire a Fixer, $%d"
@export var pull_wish := "waits for %s"
## What a whole block that nobody has signed for asks now, and once another one is won.
@export var price_ahead := "%d now\n%d after your next block"
@export var price_stays := "%d\n%d of %d signed. It stays %d."
## The petition of the block being won: the sheet, where its lines begin and their height,
## the prices, the column of pull, the words and the signatures (%s: a name).
@export var petition_width := 480.0
@export var petition_top := 176.0
@export var petition_gap := 12.0
@export var petition_margin := 16.0
@export var petition_inset := 20.0
@export var petition_words := 98.0
@export var petition_folded := 40.0   # the same while only the next line is there
## Why a block with an empty plot asks for less, here and on its tag.
@export var lawn_reason := "They'd like something on that lawn."
@export_multiline var lawn_tag := "They'd like something\non that lawn."
@export var petition_reason_at := 86.0
@export var petition_line := 38.0
@export var petition_foot := 42.0
@export var petition_prices := 40.0
@export var petition_column := 18.0
@export var petition_hand := 24
@export var petition_inks: Array[Color] = [Color("1f3f8a"), Color("6a4a9c"), Color("1d7a72")]
@export var petition_header := "%s · %d SIGNATURES NEEDED"
@export var petition_title := "Dear City Hall, leave us alone"
@export var petition_names: Array[String] = ["%s", "%s (all of us)", "%s", "%s and the cat", "%s", "%s, top floor"]
@export var petition_nobody := "A neighbour"
@export var petition_office := "The office (we quit)"
@export var petition_pull := "{pull}%d"
@export var petition_time := "%d s"
## Under the next line the button to sign for them (%s: a first name): the room it takes, and
## its own height. Then the pen the glove writes with (pixels long).
@export var petition_form := 58.0
@export var petition_button := 44.0
@export var petition_sign := "Sign for %s"
## The same before the pull is there, in two lines and so much higher: what for, and what there is.
@export var petition_ahead := "Sign it now"
@export var petition_ahead_when := "joins at {pull}%d, now %d"
@export var petition_ahead_more := 20.0
## The pen that stays (Pen): the button that leaves it, under the one that signs, and the one that takes it back; the dashed
## box in place of the first while it lies there, with when it signs and what it waits for.
@export var petition_pen_leave := "Pen: signs at %d {paper}"
## And on the tag that signs, its second line.
@export var pen_tag := "Leave the pen"
@export var pen_when := "signs at %d {paper}"
@export var petition_pen_take := "Sign by hand"
@export var petition_pen_button := Vector2(252, 34)
@export var petition_pen_box := 62.0
@export var petition_pen_words := "The pen signs when full."
@export var petition_pen_fixer := "The pen waits for the Fixer."
@export var petition_pen_sum := "{paper} %d of %d"
@export var petition_pen_soon := "{paper} %d, in %d s"
@export var petition_block := "block %d of %d"
@export var petition_paid := "Paid. Joins at {pull}%d"
@export var petition_sign_office := "the office"
@export var petition_sign_nobody := "them"
@export var petition_pen := Vector2(34.0, -30.0)
@export var petition_glove := Vector2(38, 72)
@export var petition_glove_turn := -2.2
## The magnet on top of the column.
@export var petition_magnet := 24.0
## Seconds it stays when the hand leaves the block, so it can be reached.
@export var petition_stays := 1.6
@export var petition_more := "{pull}%d: %d more home%s"
## The wish on it (Wishes): the room its white slip takes, the picture there, how far the slip is
## tilted, and the least height of a line when there are many.
@export var petition_wish := 118.0
@export var petition_wish_picture := Vector2(126, 84)
## Once it is true it is a line so high, after so many seconds.
@export var petition_wish_line := 46.0
@export var petition_wish_folds := 4.0
@export var petition_wish_tilt := -0.6
@export var petition_line_least := 27.0
@export var petition_highest := 88.0
@export var petition_aim := "Win them over"
@export var petition_signed := "%s · %d OF %d JOINED"
@export var petition_waits_font := 17
## Seconds one of them takes for the name once the wish is true, and those the petition stays
## open after a click on their card.
@export var petition_glad_writes := 0.4
@export var petition_opened := 8.0
## Under the names while they wait: the pull stands still or goes to another block (%s).
@export var petition_still := "{pull}%d waits"
@export var petition_elsewhere := "{pull} is at the %s"

@export_group("Wishes")
## Their cards over the offices (WishCards): the card, the picture's margin, the lines of its
## name and of the houses, the string, and the picture alone when it is folded. In pixels.
@export var wish_card := Vector2(182, 188)
@export var wish_edge := 8.0
## The tail of the small one, which is a speech bubble: how wide and how long at most.
@export var wish_tail := 24.0
@export var wish_tail_long := 26.0
@export var wish_picture := 110.0
@export var wish_small := Vector2(76, 56)
@export var wish_gap := 10.0
## One that nods: how far down (pixels), for how many seconds, and how often.
@export var wish_nods := Vector3(9.0, 4.0, 5.0)
## Seconds between two cards when they come, and how long one pops up.
@export var wish_step := 0.3
@export var wish_pop := 0.3
@export var wish_name_font := 26
## What the office holds, at its upper right corner.
@export var wish_prize := Vector2(72, 74)
@export var wish_prize_at := Vector2(-46, -20)
@export var wish_prize_turn := 5.0
@export var wish_prize_word := "you get"
@export var wish_house := Vector2(18, 17)
@export var wish_houses_edge := 8.0   # free on each side of them
@export var wish_signs := Color("b9ded6")
@export var wish_word_picture: Texture2D
@export var wish_full_picture: Texture2D
@export var wish_anyway := "Half sign anyway.\nThe rest, %s"
@export var wish_heard := "They heard %s."
@export var wish_left := "%s: %d left"
@export var wish_none_left := "a new house"
@export var wish_all_full := "All are full: a new house"
@export var wish_secret := "Secret Office $%d"
@export var wish_training := "In training, %d:%02d"
@export var wish_in_training := "he is in training"
@export var wish_orders := "Give him orders"
@export var wish_no_house := "no house has room for it"
@export var wish_one_house := "in one house"
@export var wish_closest := "Open %s, the closest"
@export var wish_no_certain := "none of your houses can be that"
@export var wish_no_lawn := "win a block with a lawn first"
## A house that signs after its wish came true: a sheet with a tick waves from a window for so
## many seconds, so large (metres), and scraps fall: so many for the first, for each after it.
@export var wave_seconds := 2.0
@export var wave_sheet := Vector2(2.1, 2.7)
@export var wave_scraps := Vector2i(26, 9)
@export var wave_first := 1.6
## How far up the house (of half its height), the camera distance from which it grows and how much
## at most, and the light in the window.
@export var wave_height := 0.75
## It is on a long wall, where the windows are; on a gable only when the long one is seen so flat.
@export var wave_long := 0.15
@export var wave_distance := 90.0
@export var wave_most := 2.5
@export var wave_light := Color("ffd98a")
## Who signs because the Fixer had a word: seconds the name hangs on his bar and then flies.
@export var heard_hangs := 1.6
@export var heard_flies := 0.8
@export var heard_string := 12.0
@export var heard_note := "They heard somebody\nhad a word."

@export_group("Marks on buildings")
## The picket sign on a building with something missing (pixels): its card, how far that
## is tilted, and its stick.
@export var picket_card := Vector2(82, 46)
## With what its homes lack in words, and how many stay away for it.
@export var picket_lacks := Vector2(196, 104)
@export var picket_lacking: Dictionary[String, String] = {"post": "mail", "laundry": "laundry"}
@export var picket_no := "no %s"
@export var picket_away := "%d {person} stay%s away"
@export var picket_tilt := -4.0
@export var picket_stick := 72.0
@export var picket_wood := Color("c9a26b")
@export var picket_paper := Color("fbf8f0")
@export var picket_font := 16
@export var picket_closed := "CLOSED"
@export var picket_empty := "PLAN US"
## And beside the plate with the house's number; the same in one line.
@export var picket_plan := Vector2(140, 46)
## Its stick grows at most by so much where the house in front hides the roof.
@export var picket_reach := 160.0
## So many metres round the middle of the roof of another house of yours it keeps clear.
@export var picket_off_roof := 2.5
@export var picket_plan_fold := "%d  PLAN US"
## The written sign of a house in a free block that asks for you: how far over the head of
## the neighbour who holds it.
@export var ask_words := "A whole house\nfor you. Furnish it?"
@export var ask_card_room := Vector2(34, 14)   # round the words
## The key of that house hangs on the edge of its sign, so high, and so far from the corner; the same on
## one line. It stands for a house given to you, and for nothing else.
@export var ask_key: Texture2D = preload("res://assets/ui/brass-key.svg")
@export var ask_key_tall := 62.0
@export var ask_key_in := 34.0
@export var ask_key_fold := 54.0
@export var ask_up := 4.0
@export var ask_font := 28
## Folded, on one line: its letters, and the room round them.
@export var ask_fold_font := 24
@export var ask_fold_room := Vector2(24, 12)
## Under the hand it lies so far over the card with the house.
@export var ask_over := 30.0
@export var ask_ink := Color("1f3f8a")
## A house with a sign of its own: how big that is, how near the camera has to be for a picket to say more
## than its picture, and how much of the sign's foot lies over the hands.
@export var sign_near := Vector2(256, 160)
@export var sign_words_until := 120.0
## Folded and from farther than that a house that asks shows only its key, on a paper this large. An empty lawn has
## this mark on one so large.
@export var ask_words_until := 170.0
@export var ask_key_paper := Vector2(46, 56)
@export var ask_small := Vector2(48, 40)
@export var ask_mark := "?"
@export var sign_grip := 0.09
## On the sign of a house with something missing, under the hand.
@export var picket_look := "LOOK INSIDE"
## Where builders are at work: how large it is and what it says.
@export var picket_built := Vector2(132, 54)
@export var picket_rooms := "%d of %d"
@export var picket_next := "next: $%d"
@export var picket_next_paper := "next: %d{paper}"
## The one for all empty jobs: how high a line is and what is round them, how many other rooms want people too, and
## it stays at its house until another would bring so many times as much.
@export var picket_jobs_line := 23.0
@export var picket_jobs_pad := 10.0
@export var picket_jobs_other := "so does another shop"
@export var picket_jobs_others := "so do %d other shops"
@export var picket_jobs_stay := 1.3
@export var ring_radius := 21.0
@export var ring_width := 5.0
@export var ring_gap := 6.0
@export var ring_string := 14.0
@export var ring_words := "Training a %s, %d s"
## The push pin over a Rep's head (pixels wide).
@export var head_pin := 20.0
## A name lies this far under its owner's feet (pixels).
@export var scrap_below := 8.0
## The sign over a Fixer on his way to an office: glove and arrow, and under them how long he walks; over his head.
@export var way_sign := Vector2(152, 84)
@export var way_sign_up := 22.0
@export var way_there := "there in %d s"
## Under one who was thrown.
@export var lies_words := "He gets up in %d s"
## Beside it on his first walk that takes so many seconds, once in a game.
@export var way_carry := "Carry him: faster"
@export var way_carry_from := 20.0
## Notes that rise from the city: seconds on screen (and more for every letter), the last
## of them fading, pixels a second they rise, and where a long one wraps.
@export var float_seconds := 1.5
## A house that came over is alone for so long, before the scrap says so.
@export var join_alone := 1.5
@export var note_joined := "%s came over!"
@export var note_taken := "Joined you!"
@export var float_per_letter := 0.04
@export var float_fade := 0.5
@export var float_rise := 26.0
@export var float_widest := 320.0

@export_group("Somebody on the hand")
## The way he walks when it lets go (WayAhead): dots so wide and so far apart on the street, in metres, and
## what stands beside the house he goes to and on the others.
@export var way_dot := 1.1
@export var way_apart := 2.2
@export var way_lift := 0.12
## Seen from farther than this (metres) the dots grow, so that the way can still be read.
@export var way_near := 110.0
@export var way_color := Color("ffd400")
@export var way_go := "Let go: he walks there"
@export var way_signs := "%d houses sign"
@export var way_signs_one := "1 house signs"
## This near the headquarters (metres) he stays.
@export var way_home_reach := 3.0

@export_group("PLAN US at the edge")
## Seconds the house to plan next has been out of sight before its sign comes to the edge.
@export var plan_edge_after := 15.0
@export var plan_edge_size := Vector2(178, 36)

@export_group("World marks")
## Dashed outlines round a building: line width, dash, and how far off its walls (pixels).
@export var mark_width := 3.5
@export var mark_dash := 11.0
@export var mark_margin := 7.0
## Every line round a house (HouseLine): in pieces so long, and where another house stands before it so thin and dashed.
@export var line_piece := 26.0
@export var line_thin := 2.5
## When more of it than this is hidden, what is written about it stands over the part one can see.
@export_range(0.0, 1.0) var line_hidden := 0.25
## How strong the line under the dashes is.
@export_range(0.0, 1.0) var mark_under := 0.5
## The brass tack that pins the menu's sign.
@export var target_texture: Texture2D
## The sign over an inspector (InspectorSigns) wears what he does, by Inspector.Wear: out in the
## street and at a door; and the one over the clerk who appeals.
@export var signs: Array[Texture2D] = []
@export var signs_at_door: Array[Texture2D] = []
@export var clerk_sign: Texture2D
## Their heads alone, on City Hall's slips.
@export var heads: Array[Texture2D] = []
## Whoever hangs from the hand (Hanging): as each of them looks there, how high he is drawn, the seconds until he
## is that large, until he has his own size again as he flies or comes down, and how fast he kicks.
@export var hanging: Array[Texture2D] = [
	preload("res://assets/ui/hanging/hat.svg"), preload("res://assets/ui/hanging/helmet.svg"),
	preload("res://assets/ui/hanging/dented.svg"), preload("res://assets/ui/hanging/bare.svg"),
	preload("res://assets/ui/hanging/neighbour.svg"),
]
@export var hanging_clerk: Texture2D = preload("res://assets/ui/hanging/clerk.svg")
@export var hanging_rep: Texture2D = preload("res://assets/ui/hanging/rep.svg")
@export var hanging_fixer: Texture2D = preload("res://assets/ui/hanging/fixer.svg")
@export var hang_high := 112.0
@export var hang_grows := 0.12
@export var hang_flies := 0.8
@export var hang_lands := 0.3
@export var hang_kicks := 9.0
## The sign is a handle: how large it is drawn, stick and all, how much of it the hand can
## grab, how far over his head it stands and how near the screen's edge it stops.
@export var alert_size := Vector2(77, 109)
@export var alert_grab := Vector2(77, 77)
@export var alert_above := 4.0
## At the edge of the screen: the head on it, and the chevron that leads to him.
@export var far_head := Vector2(50.0, 50.0)
@export var far_chevron := Vector2(8.0, 10.0)
## How many more are past the same edge, at its corner.
@export var far_more := Vector2(34.0, 24.0)
## It slides along the edge off what can be pressed, so far at a time and so often to either side.
@export var far_step := 24.0
@export var far_tries := 24
@export var far_edge := 7.0
## The pole of a sign that stands beside another.
@export var alert_pole := 5.0
@export var sign_pole := Color("f4f1e8")
@export var alert_edge := 40.0
## Of one who sleeps: the frame round his sign, and the plate with his clock; and how far a sign leans
## when the god yawns.
@export var sign_frame := 5.0
@export var sleep_plate := Vector2(66.0, 25.0)
@export var sign_leans := 0.3
@export var sleep_head := Vector2(56.0, 56.0)
@export var sleep_hat_at := Vector2(3.0, 11.0)
## The white ring on the ground round him: how wide in pixels, and its line.
@export var alert_ring := 34.0
@export var alert_ring_width := 4.0
## Yellow and so wide round whoever a press would take.
@export var caught_ring_width := 7.0
## What falls off a sign, how large, how fast it starts and turns (radians a second); a sign
## falling over; how fast both get faster (pixels a second, each second) and are gone.
@export var hat_off: Texture2D
@export var helmet_off: Texture2D
@export var hat_off_size := Vector2(50, 30)
@export var hat_off_speed := Vector2(90, -260)
@export var hat_off_turns := 7.0
@export var sign_falls := 2.2
@export var fall_speed_up := 900.0
@export var fall_seconds := 0.9
## Beside the typed name of one who passes for a neighbour.
@export var moustache: Texture2D
@export var moustache_size := Vector2(40, 16)

## The card of those whose signs would lie on each other (NearCards): the place of a head and the head on it, how much higher
## that stands under the hand, the red edge, the gap where the next ones are after another house, the glove's column, the
## stick to a ring and the dot at its end; the doorway behind whoever is at a door. Two who share one part only when
## they are so much farther from each other.
@export var near_cell := Vector2(48.0, 62.0)
@export var near_head := Vector2(48.0, 48.0)
@export var near_rise := 7.0
@export var near_edge := 5.0
@export var near_break := 12.0
@export var near_glove := 34.0
@export var near_stick := 12.0
@export var near_dot := 4.5
@export var near_doorway := Color("4d5566")
@export var near_stays := 16.0
## Whoever gives up on the way is nobody's worry: his paper, his head on it, and the ring round him.
@export var gone_paper := Color("c9c6bf")
@export var gone_head := Color(0.62, 0.62, 0.62, 0.75)
@export var gone_ring := 16.0

@export_group("From high up")
## Where a metre in the middle of the view is fewer pixels than this the player looks from high up, where a man's sign
## would be larger than the house under it (DeskFrame.is_high); and from this many on not any more.
@export var high_from := 5.0
@export var high_until := 5.6
## A man of City Hall's is only his head there (HeadCards): how large, the card's foot, the stick to his ring and its
## width, the ring; and men so near each other share one card (all in pixels).
@export var high_head := 36.0
@export var high_foot := 7.0
@export var high_stick := 12.0
@export var high_pole := 4.0
@export var high_ring := 26.0
@export var high_near := 60.0
## The paper round the number of a house that waits to be planned.
@export var high_plate := 5.0
## The plate under a head from high up.
@export var head_plate := Vector2(24.0, 19.0)
## The ring round the player's own people, the card of their Fixer and its foot.
@export var own_ring := Color("d9a63a")
@export var own_foot := Color("2b2320")

@export_group("City Hall's tape")
@export var red_tape := Color("c2281f")
## The scrap on its loose end: how high, how far over the edge of the roof and beside it, the
## glove, the name, and what stands before the loss.
@export var tape_tall := 62.0
@export var tape_up := 58.0
## Between two scraps (pixels), and how long after the hand has let a tape go the house's own tag stays away.
@export var tape_between := 12.0
@export var tape_rest := 1.0
@export var tape_aside := 96.0
@export var tape_hand := 34.0
@export var tape_name_font := 19
@export var tape_shut := "shut: taped "
## The loose end: at least and at most so wide, made of so many pieces, waving so far (widths) and
## so fast. The hand is on it, or on the strips, this near.
@export var tape_thin := 9.0
@export var tape_thick := 24.0
@export var tape_points := 14
@export var tape_wave := 0.55
@export var tape_wave_speed := 3.2
@export var tape_near := 12.0
## The strips in the hand, and how they flutter away.
@export var tape_loose := Vector2(120, 62)
@export var tape_loose_wide := 20.0
@export var tape_drift := 70.0
@export var tape_falls := 260.0

@export_group("Audit forms")
@export var form_size := Vector2(316, 66)
## The head at the left.
@export var form_face := Vector2(44, 48)
## After a click on one the camera is where it took it while it is this near (metres).
@export var form_shown_near := 6.0
## Pixels between forms, and how fast they slide.
@export var form_gap := 8.0
## In the room editor: how far down the first one begins.
@export var form_planner_top := 8.0
## The gold plate with a house's number.
@export var plate_size := Vector2(36, 25)
@export var plate_font := 20
@export var form_slide := 9.0
## The one paper of two or more men: free at its edges, the head, the line about what each takes, a line for
## each man, and how far down in one its letters stand (pixels).
@export var men_pad := 10.0
@export var men_face := Vector2(30, 32)
@export var men_head := 32.0
@export var men_line := 30.0
@export var men_base := 21.0
## Men after the same house, no more than so many seconds apart, share one.
@export var form_many := "x%d"
@export var form_together := 1.5
## The list closes up again so many seconds after the hand left it.
@export var form_still := 1.0
## The yellow edge of the one under the hand (pixels).
@export var form_edge := 4.0

@export_group("Exposure dial")
@export var dial_size := 164.0
@export var dial_margin := 14.0
@export var dial_rim := 5.0
@export var dial_face := Color("f6f0e2")
## The exposure is a red ring this wide round the words.
@export var dial_ring := 17.0
## How far the line across the ring reaches in where one more comes; how many come next, and when; and
## what the scrap says while there is nothing to hide.
@export var dial_mark := 26.0
## That line shows when the red is so near (a share of the ring), with the man who comes on it, so large.
@export var dial_near := 0.1
@export var dial_man := 28.0
@export var dial_word := "NOTICED"
@export var dial_next := "next: %d"
@export var dial_when := "in %s"
@export var dial_clock := "inspector %s"
@export var dial_scrap := Vector2(190, 32)
@export var dial_tag := "City Hall has noticed"
@export var dial_tag_one := "One inspector at a time now."
@export var dial_tag_more := "%s inspectors at a time now."
@export var dial_tag_next := " From the next mark on, %s."
@export var dial_tag_sooner := " From the next mark on, every %d seconds."
## What an action that crosses a mark brings, on its own slip.
@export var dial_from_then := "%s at a time from then on"
@export var dial_sooner := "Inspectors every %d s"
## A higher number drops into the middle from so high, in so many seconds.
@export var dial_drop := 40.0
@export var dial_drop_seconds := 0.4
@export var dial_tag_width := 330.0
## The part of the ring that would go is striped, and turns solid and back so many times a
## second; its stripes are so many degrees wide.
@export var dial_blinks := 1.6
@export var dial_stripe := 5.0
## Share of the ring it turns in a second after a jump.
@export var dial_turn := 0.5

@export_group("Minutes slip")
@export var peg_texture: Texture2D
@export var peg_size := Vector2(88, 30)
## Seconds the red pen takes to strike a done step through.
@export var strike_seconds := 0.5
## Seconds after a new step before the slip folds back to one line.
@export var collapse_seconds := 6.0
## The slip makes way for the house it is about: how fast, and how far from the bottom it stands then.
@export var slip_speed := 7.0
## It stays where it is while the mouse is so near: never away from under a click.
@export var slip_near := 60.0
@export var slip_foot := 60.0
@export var ways_seconds := 12.0   # and the one with the two ways to win a block


## What is saved up for, in words: "saving for an Office".
func saving_words(title: String) -> String:
	return saving_for % ["n" if title[0] in "AEIOU" else "", title]


## What thing `i` of the number strip is.
func words_for(i: int) -> String:
	return strip_words[i]


## The picture of `kind` (UiIcon.Kind).
func icon(kind: int) -> Texture2D:
	return icon_pictures[kind]


## What lies over the eyes of one who sleeps; null for one with nothing on his head.
func hat_over(wear: Inspector.Wear) -> Texture2D:
	match wear:
		Inspector.Wear.HAT: return hat_off
		Inspector.Wear.HELMET, Inspector.Wear.DENTED: return helmet_off
	return null


## "Two" for 2.
func number_word(n: int) -> String:
	return party_numbers[clampi(n, 0, party_numbers.size() - 1)]


## The colour of scrap `k` of the confetti for a block that came over, or was taken.
func scrap_color(k: int, free: bool) -> Color:
	return free_colors[k % free_colors.size()] if free else party_gold[k % party_gold.size()]


## The picture, the title and the line on the card of way `i` to win a block.
func way_picture(i: int) -> String:
	return ways_pictures[i]


func way_title(i: int) -> String:
	return ways_titles[i]


func last_way(i: int) -> String:
	return last_ways[i]


## What way `i` leaves you with in a block of so many `houses`.
func way_leaves(i: int, houses: int) -> String:
	return ways_leaves[i] % houses if ways_leaves[i].contains("%d") else ways_leaves[i]


func way_paper(i: int) -> Color:
	return ways_paper[i]


## The walls of the small houses, turn by turn.
func way_wall(k: int) -> Color:
	return ways_walls[k % ways_walls.size()]


func way_line(i: int) -> String:
	return ways_lines[i]


## The words under picture `k` of the help card.
func help_head(k: int) -> String:
	return help_heads[k]


func help_line(k: int) -> String:
	return help_lines[k]


## The colour of strip or pennant `n` of a free block.
func free_color(n: int) -> Color:
	return free_colors[n % free_colors.size()]


## The sign over an inspector who wears `wear`.
func sign_of(wear: Inspector.Wear, at_door: bool) -> Texture2D:
	return signs_at_door[wear] if at_door else signs[wear]


func hanging_of(wear: Inspector.Wear) -> Texture2D:
	return hanging[wear]


func head_of(wear: Inspector.Wear) -> Texture2D:
	return heads[wear]
