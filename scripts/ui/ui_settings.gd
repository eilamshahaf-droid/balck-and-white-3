class_name UiSettings
extends Resource
## The interface's numbers and colours (the UI brief "the god's desk"); its looks
## (paper, tape, fonts) are in data/ui_theme.tres.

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
@export var string_color := Color("f6f0e2")
@export var paper_shadow := Color(0.08, 0.05, 0.02, 0.35)

@export_group("Desk")
## Seconds between updates of the numbers on screen.
@export var refresh := 0.25
## How much the paper dims while the game is paused (1 = not at all).
@export var pause_dim := 0.8
@export var version_alpha := 0.5

@export_group("Tape strip")
@export var strip_position := Vector2(14, 8)
## How far under the strip's top the line about the miracle in the hand sits.
@export var held_below := 70.0
@export var icon_size := 22.0
## Pixels between one thing on the strip and the next.
@export var strip_gap := 28
## Pixels more between a number and its small text.
@export var number_gap := 5.0
@export var coin_texture: Texture2D
@export var pin_texture: Texture2D
@export var buildings_bar_width := 90.0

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
@export var tag_size := Vector2(230, 78)
## The arc the column of tags follows, round the fingertip (pixels).
@export var tag_arc_radius := 230.0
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
	&"rooms": 0, &"floors": 1, &"shop": 2, &"train_rep": 3, &"train_fixer": 4,
	&"loan": 5, &"bury": 6,
	&"send": 0, &"fixer": 1,
	&"seller_more": 0, &"seller_less": 1,
	&"water": 0, &"money": 1, &"party": 2, &"frogs": 3,
}

@export_group("Cuff tag")
## Metres above the hand's origin where its cuff is.
@export var cuff_lift := 1.6
## Where the tag hangs from the cuff (pixels across and down).
@export var cuff_string := Vector2(46, 10)
@export var cuff_height := 78.0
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
## Impression is drawn as pips up to this many, then as numbers.
@export var note_most_pips := 12
@export var note_pip := 5.0
@export var note_title := "Not yet."
@export var note_impression := "Impression here"
@export var note_enough := "A %s nearby would do it."
@export var note_helps := "A %s nearby would help."
@export var note_no_place := "It needs more of your buildings nearby."
@export var note_helper := "a %s here"
@export var note_helper_gain := "+%d impression"

@export_group("Papers")
@export var card := Color("f1dfb6")
@export var manila := Color("e3c27e")
@export var pink := Color("f4c9c4")
@export var gold := Color("e0ad3c")
@export var ticket_paper := Color("f3e7c4")

@export_group("Fixer's cards")
@export var fixer_width := 320.0
@export var fixer_height := 106.0
## Between two cards, and from the building to the column.
@export var fixer_gap := 18.0
@export var fixer_clear := 60.0
## The pink card over the key building he is at: its size, how much longer it is with a
## joke, how far over the building, and how high on the screen it may go.
@export var case_width := 330.0
@export var case_height := 116.0
@export var case_joke := 76.0
@export var case_gap := 14.0
@export var case_top := 70.0

@export_group("Office cards")
@export var card_dim := Color(0.06, 0.04, 0.02, 0.45)
@export var card_side := 170.0
@export var card_lift := 30.0
@export var card_no := "Not now"
## Seconds to sign (or to slide the report in), and for the paper to go.
@export var card_sign_seconds := 0.3
@export var card_go_seconds := 0.45
@export var loan_size := Vector2(560, 430)
@export var loan_header := "CITY PAWN & LOAN · I.O.U."
@export var loan_title := "$%d now"
@export var loan_words := "You owe [b]$%d[/b], paid back from [b]%d%% of your takings[/b].\nSigning costs [b]%d paperwork[/b]. One loan at a time."
@export var loan_sign_here := "Sign here"
@export var loan_signature := "G."
@export var loan_stub := "No. 0001 · KEEP THIS"
@export var loan_yes := "Sign for it"
## What hangs under the money on the strip until it is paid.
@export var loan_owed := "owe $%d"
@export var bury_size := Vector2(580, 400)
@export var bury_title := "Bury the File"
@export var bury_report := "REPORT ON THE COMMITTEE"
@export var bury_words := "It goes to the bottom of a very deep drawer.\n[b]Exposure %d%% → %d%%[/b] · costs [b]%d paperwork[/b]\nThe next time costs %d: deep drawers fill up."
@export var bury_yes := "Bury it"

@export_group("District file")
@export var file_tab := Vector2(490, 46)
@export var file_open_height := 344.0
## From the right edge and from the bottom, clear of the hint tape.
@export var file_margin := Vector2(40, 52)
## Seconds the folder takes to come up.
@export var file_seconds := 0.25
@export var squared_paper := Color("f8f4e8")
@export var squared_line := Color("cfe0cf")
@export var seal_texture: Texture2D
@export var file_keys := "Key buildings"
@export var file_keys_held := "%d of %d yours"
@export var file_people := "People with you"
@export var file_control := "Control"
@export var file_freedom := "Freedom"
@export var file_needs := "%s: %s"
@export var file_of_people := " of people"
@export var file_won := "yours"
@export var file_met := "done"

@export_group("Certificate")
## How far and how dark the city behind it goes.
@export var won_blur := 5.0
@export var won_dim := Color(0.06, 0.04, 0.02, 0.6)
@export var won_edge := Color("8a6a2e")
@export var won_paper := Color("fffaf0")
@export var won_paper_edge := Color("efe4c9")
## Seconds the certificate takes to land, and those until its seal, the minutes and the
## button have followed it.
@export var won_land_seconds := 0.45
@export var won_step_seconds := 0.3
## The paper dots out of the hole punch: how many, how big, and how long they fall.
@export var won_dots := 60
@export var won_dot_size := 6.0
@export var won_dot_seconds := 2.2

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

@export_group("City labels")
## The strip of tape over a building being taken, and how high over its roof it hangs.
@export var strip_tape := Vector2(178, 38)
@export var strip_string := 58.0
@export var strip_small := Vector2(64, 9)
## A building nobody works on shows its bar from this share of its meter.
@export var strip_least := 0.05
@export var strip_pin := 17.0
@export var strip_most_pins := 3
@export var scrap_height := 24.0
@export var strip_fast := "twice as fast"
@export var strip_wants_you := "send a Rep"
@export var ticket_size := Vector2(206, 82)
@export var ticket_title := "Training a %s"
@export var ticket_line := "%d%% · %d s left"
## The push pin over a Rep's head (pixels wide).
@export var head_pin := 20.0
## A name lies this far under its owner's feet (pixels).
@export var scrap_below := 8.0
## What somebody says hangs this high over the ground (metres), and that much higher (pixels).
@export var speech_lift := 2.3
@export var speech_gap := 8.0
## Notes that rise from the city: seconds on screen (and more for every letter), the last
## of them fading, pixels a second they rise, and where a long one wraps.
@export var float_seconds := 1.5
@export var float_per_letter := 0.04
@export var float_fade := 0.5
@export var float_rise := 26.0
@export var float_widest := 320.0

@export_group("World marks")
## Dashed outlines round a building: line width, dash, and how far off its walls (pixels).
@export var mark_width := 3.5
@export var mark_dash := 11.0
@export var mark_margin := 7.0
## How strong the line under the dashes is.
@export_range(0.0, 1.0) var mark_under := 0.5
@export var mark_helper := Color("fffdf4")
@export var mark_helper_dash := 4.0
@export var target_texture: Texture2D
@export var target_size := Vector2(30, 44)
## The red tag over an inspector, how far over his head it hangs, and how near the
## screen's edge it stops.
@export var alert_size := Vector2(32, 38)
@export var alert_above := 34.0
@export var alert_edge := 30.0

@export_group("Audit forms")
@export var form_width := 316.0
## Pixels between forms, and how fast they slide.
@export var form_gap := 8.0
@export var form_slide := 9.0

@export_group("Exposure dial")
@export var dial_size := 164.0
@export var dial_margin := 14.0
@export var dial_rim := 5.0
@export var dial_face := Color("f6f0e2")
## The exposure is a red ring this wide round the words.
@export var dial_ring := 17.0
## Share of the ring it turns in a second after a jump.
@export var dial_turn := 0.5

@export_group("Minutes slip")
@export var peg_texture: Texture2D
@export var peg_size := Vector2(88, 30)
## Seconds the red pen takes to strike a done step through.
@export var strike_seconds := 0.5
## Seconds after a new step before the slip folds back to one line.
@export var collapse_seconds := 6.0
