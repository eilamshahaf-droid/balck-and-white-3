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

@export_group("Desk")
## Seconds between updates of the numbers on screen.
@export var refresh := 0.25
## How much the paper dims while the game is paused (1 = not at all).
@export var pause_dim := 0.8
@export var version_alpha := 0.5
## The district card, bottom right, wraps its lines at this width.
@export var district_width := 380.0

@export_group("Tape strip")
@export var strip_position := Vector2(14, 8)
## How far under the strip's top the line about the miracle in the hand sits.
@export var held_below := 70.0
@export var icon_size := 22.0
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
	&"send": 0, &"fixer": 1, &"fixer_act_0": 2, &"fixer_act_1": 3, &"fixer_act_2": 4,
	&"fixer_act_3": 5,
	&"seller_more": 0, &"seller_less": 1,
	&"water": 0, &"money": 1, &"party": 2, &"frogs": 3,
}

@export_group("Cuff tag")
## Metres above the hand's origin where its cuff is.
@export var cuff_lift := 1.6
## Where the tag hangs from the cuff (pixels across and down).
@export var cuff_string := Vector2(46, 10)
## Pixels from the tag's end to its punched hole.
@export var cuff_hole_inset := 22.0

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
@export var form_width := 300.0
## Pixels between forms, and how fast they slide.
@export var form_gap := 8.0
@export var form_slide := 9.0

@export_group("Exposure dial")
@export var dial_size := 164.0
@export var dial_margin := 14.0
@export var dial_rim := 5.0
@export var dial_face := Color("f6f0e2")
## A wedge this see-through over the paper shows the exposure.
@export var dial_wedge_alpha := 0.8

@export_group("Minutes slip")
@export var peg_texture: Texture2D
@export var peg_size := Vector2(88, 30)
## Seconds the red pen takes to strike a done step through.
@export var strike_seconds := 0.5
## Seconds after a new step before the slip folds back to one line.
@export var collapse_seconds := 6.0
