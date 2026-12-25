class_name SurpriseSettings
extends Resource
## An inspector set down at the door of a closed office inspects that (Surprise): how near, how long,
## what is said, and how the doors, the blinds and the papers about it look.

## So near to the door the hand has to be (metres).
@export var reach := 9.0
## and to one that can't take him, for it to say so. Let go no faster than this (metres a second) he is set down, not thrown.
@export var shut_reach := 15.0
@export var gentle := 6.0
## He looks at his list, shrugs and goes in: in so many seconds.
@export var goes_in := 1.5
@export var tick := 0.1
## Not before so many blocks are won; with the first inspector after that the slip speaks of it for so long.
@export var from_blocks := 1
@export var told_seconds := 25.0

## The first inspector after that passes such a door, if his way gets no more than so many times longer.
@export var longer_way := 1.5

@export_group("Words")
@export var line := "Surprise inspection."
## The next ones who pass for neighbours say.
@export var neighbour_lines: Array[String] = ["Careful, they know me in there.", "Wrong house. Right house. Wrong house."]
## What the door says before the first block is won.
@export var too_early := "Not without an appointment."
## and under it what to do about that.
@export var too_early_first := "First win a block here."
## What a door says that can't take him: somebody was there already, or its block can't be won yet.
@export var had_theirs := "They've had theirs."
@export var not_yet := "Not in this street yet."
## What he says on his feet at another house of that block, and how long its office is shown after that.
@export var not_mine := "Not my office."
@export var points_for := 2.0
## So many seconds after he was set down there.
@export var refuses_for := 3.0
@export var gain := "+1"
@export var gain_words := "signature"
@export var tag_title := "Set him down here"
@export var tag_words: Array[String] = ["They'll be busy with him.", "One house signs."]
## Over the house that signs.
@export var flag_words: Array[String] = ["the office", "is this way"]
@export_multiline var seen_note := "They saw who\nwent in there."
## So many seconds after its name.
@export var seen_after := 1.6
## What the tag of such an office says for good.
@export var used_words := "Being inspected"

@export_group("On the street")
@export var ajar := 0.5     # radians the door stands open while he is on the hand,
@export var wide := 1.6     # and while he is near
@export var list_size := Vector3(0.5, 0.62, 0.05)
@export var shrugs := 0.22   # metres
## The blinds come down one after the other, all of them within so many seconds.
@export var blind_step := 0.15
@export var blinds_within := 4.0
@export var blind_color := Color("cfc3a4")
@export var card_size := Vector3(1.1, 0.6, 0.06)
@export var card_up := 1.5
@export var card_tilt := 0.09

@export_group("Papers")
@export var scrap := Vector2(150, 54)
@export var under_door := 16.0
@export var no_font := 21
@export var door_free := 90.0   # pixels round the door that the yellow tag leaves
@export var quiet_seconds := 6.0   # nothing else is said at that office
@export var tag_room := Vector2(262, 92)
@export var door_drawn := Vector2(28, 42)
## Round the door on the slip.
@export var door_on_slip := Vector2(8, 12)
## With no such office on the screen: the flag at its edge that points to the nearest, and how long its tip is.
## Held on it, he is carried there.
@export var flag := Vector2(186, 60)
@export var flag_tip := 26.0
@export var flag_takes := 14.0   # pixels he has to be over its edge
@export var leaf := Color("8f1f22")
@export var inside := Color("ffe9a0")
@export var knob := Color("e0ad3c")
