class_name DistrictSettings
extends Resource
## Every tunable number for districts and for buildings changing sides
## (design doc: "השתלטות על רובע"). Open data/districts.tres in Godot and
## change values in the Inspector.

@export_group("Kinds")
## The GDD's seven stages: which archetypes live in each (ResidentArchetype.lives_in).
## A stage map names a kind per district (data/maps/<stage>/stage.json).
@export var kinds: PackedStringArray = [
	"Slums", "Workers", "Students", "Gentrification", "Nightlife", "Financial", "Old civic",
]
## How well off a district of each kind is, same order: scales dues and shop income and
## what it costs to buy people out. The Slums are poor; the Financial district is rich.
@export var wealth := PackedFloat32Array([0.4, 0.9, 1.0, 1.2, 1.0, 2.0, 1.5])
## What the block you start in is called.
@export var own_block := "Your block"

@export_group("Key buildings")
## The names on the offices of the closed blocks, in map order.
@export var key_names := PackedStringArray(["Bureau of Forms", "Permit Office",
		"Licence Desk", "Zoning Board", "Records Annex", "Noise Bureau", "Stamp Office",
		"Queue Management", "Parking Authority", "Department of Departments"])
## What each of them holds until its block is won, in the same order: the id of a kind of room,
## the Fixer's envelope, or nothing. (The empty ones: the two big blocks' plots.)
@export var holds := PackedStringArray(["cozy_apartment", "stationery", "medium_office", "", "",
		"clothing", "envelope"])
@export var held_line := "Held here: %s"
## With so many blocks won they let go of every room; the envelope stays where it is.
@export var holds_until := 4
@export var key_board_color := Color(0.45, 0.12, 0.12)
@export var key_board_width := 14.0
@export var key_board_height := 2.6
@export var key_label_font_size := 64
@export var key_label_color := Color(1.0, 0.95, 0.85)

@export_group("The stage")
## The opening scene on the first run: one panel per line, each with who speaks and
## what is seen (an empty direction shows nothing). Read through the accessors below.
@export var opening_speakers := PackedStringArray([
	"Narrator",
	"The Secretary, shouting from inside City Hall",
	"The Secretary, at home",
	"The Secretary, reading",
	"Narrator",
])
@export var opening_directions := PackedStringArray([
	"The camera drops through the clouds onto City Hall.",
	"",
	"He opens the closet. Inside is an altar in the shape of a hand.",
	"Light streams from the altar. There is a letter in the statue's hand.",
	"",
])
@export_multiline var opening_lines := PackedStringArray([
	"In the whole universe there is one thing that even God has no answer to...",
	"I asked for holiday days half a year ago! I won't work like this. I quit!",
	"God, I need a holiday. Destroy City Hall so I can finally go on mine.",
	"After considering your request, the necessary forms are missing. To produce them you will have to do as I say before we can approve the request.",
	"Bureaucracy. Even God cannot defeat it.",
])
@export var opening_next := "Next"
@export var opening_skip := "Skip"
@export var opening_done := "Take the first building"
## The world behind the opening is dimmed to this.
@export var opening_dim := Color(0.02, 0.03, 0.06, 0.88)
@export var opening_panel_color := Color(0.09, 0.1, 0.15, 0.97)
@export var opening_direction_color := Color(0.7, 0.72, 0.8)
@export_group("Missions: the card that says what to do next")
@export var mission_width := 380.0
@export var mission_item := "MINUTES · ITEM %d"
@export var mission_urgent := "MINUTES · ANY OTHER BUSINESS"
@export var mission_build := "[A mail room], [an apartment], [an office]"
@export var mission_build_hint := "Click PLAN US."
@export var mission_sign := "Your neighbours are joining you"
@export var mission_sign_hint := "Your hand on the door: twice as fast."
@export var mission_shops := "[A mail room], [an apartment], [a shop]"
@export var mission_shops_hint := "Click PLAN US. Shop workers must live in the same building."
@export var mission_more := "[Another apartment], [another shop]"
@export var mission_choose := "Choose a block to win over"
@export var mission_choose_hint := "Click an office with a red sign."
@export var mission_inspector := "An inspector. Throw him!"
@export var mission_inspector_hint := "Nobody comes over while he looks around."
@export var mission_win := "Two ways to win a block. Or both, on two blocks."
## After the first block won, freed or taken (its houses): the first room there.
@export var mission_asked := "One of them asks you in. Plan it."
@export var mission_asked_hint := "Click WOULD YOU DO OURS?"
@export var mission_furnish := "%s new houses. Furnish one."
@export var mission_furnish_hint := "Its office is yours already. The rest sign over."
@export var mission_blocks := "Win six blocks"
@export var mission_last := "One more block and City Hall gives up."
## The offices let go of every room; it stays for so many seconds.
@export var mission_lost := "City Hall has lost the list."
@export var mission_lost_hint := "Everything is out."
@export var mission_lost_seconds := 25.0
## While only one of the two ways is going on.
@export var mission_appeal := "City Hall wants %s back."
@export var mission_appeal_hint := "Click that house."
@export var mission_also_fixer := "Your Fixer can work on another block meanwhile."
@export var mission_also_secret := "A Fixer from a Secret Office can open another block meanwhile."
@export var mission_also_homes := "Your homes can win another block over meanwhile."
## When no small home fits any more, before and after the first block brought better ones.
@export var mission_full := "No room left. Add a floor."
@export var mission_full_better := "No room left. A laundry, then a better flat. Or add a floor."
## Seconds the Secretary says what is on the slip, when touched.
@export var mission_spoken := 5.0
## What they say by themselves, once: when there are Reps, and when the first block is won.
@export var rep_news := "Two Reps at an open door, and the office is ours."
@export var goal_news := "One. At six, City Hall gives up."
## What the Secretary has to say after what is on the slip, a line for every further click, in turn.
@export var secretary_news: Array[String] = [
	"Someone asked what we believe in. I said: lunch.",
	"The pigeons have applied for a licence. We are against it.",
	"I counted us. Then I counted again, for pleasure.",
	"City Hall wrote. I filed it under Z.",
	"A gentleman flew past at 10:14. He is in the minutes.",
	"The god looked at us today. I wrote down how long.",
]
## An office the Fixer has opened, until Reps are sent there or so many seconds are over.
@export var mission_open := "The %s is open."
@export var mission_open_hint := "%s Reps can take it."
@export var mission_open_none := "%s Reps can take it. Fit a Rep Center."
@export var mission_open_seconds := 60.0
## The first time a taken office stands open with nothing in it for a second Fixer, and there is
## money for him (dollars); it goes when he is trained, or after a while (seconds).
@export var mission_second := "A second Fixer fits in here."
@export var mission_second_hint := "Click the office. Give it a Secret Office."
@export var mission_second_from := 800.0
@export var mission_second_seconds := 120.0
## So many blocks won, and one with an empty plot within reach (the name of its office); it goes
## when that one is being won, or after a while (seconds).
@export var mission_plot := "There's an empty lawn at the %s"
@export var mission_plot_hint := "Win it and build there."
@export var mission_plot_from := 1
@export var mission_plot_seconds := 120.0
## The homes win one block and could win two; it goes when they do, or after a while (seconds).
@export var mission_two := "Win two blocks at once"
@export var mission_two_hint := "Your homes can pull at a second block now."
@export var mission_two_seconds := 90.0

@export_group("The end")
## Blocks that must be won before the last one gives up, and how many free or taken ones make
## the ending certain (Freedom or Control).
@export var blocks_to_win := 6
@export var free_to_win := 4
@export var taken_to_win := 3

@export_group("Look")
@export var tooltip_interval := 0.1                        # seconds between looks under the cursor
## Gold leaf on a building of yours: its edge (metres wide), and how solid the sheet is.
@export var roof_color := Color("e0ad3c")
@export var roof_edge := 0.7
@export_range(0.0, 1.0) var roof_sheet_alpha := 0.45
## The number painted on it: its height as a share of the roof's shorter side, its edge as one
## of the number, and the seconds it takes to turn to the camera's side.
@export var number_share := 0.62
@export var number_edge := 0.11
@export var number_color := Color("ffc93c")
@export var number_edge_color := Color("6b4210")
@export var number_free := Color("f7f0dc")
@export var number_free_edge := Color("1c6f69")
@export var number_turn := 0.25
@export var headquarters_name := "Headquarters, %s"
## The tape on the ground round a block you hold.
@export var controlled_border_color := Color("e0ad3c")
## Round a free block every neighbour stuck a strip of tape: each the next of these, up to
## so many degrees off, every second one with white stripes. Round a block being won it is
## blank, and as much of it gets colours as has come over.
@export var free_colors := PackedColorArray([Color("2fa39a"), Color("7d5fb2"),
		Color("e8833a"), Color("58a9dc"), Color("6aa84f")])
@export var free_tilt := 5.0
@export var blank_tape := Color("f7f0dc")
## The pennant on a roof that came over (metres): its pole, and its flag, long and high.
@export var pennant_pole := 7.0
@export var pennant_flag := Vector2(5.5, 3.2)
## The neighbour on the roof of a free house that asks for you (metres): how far to the front
## of it, how the arms stand (degrees from straight up), how far and how often a second they wave.
@export var asker_height := 4.4
@export var asker_lift := 0.6
@export var asker_front := 0.55
@export var asker_arm := -24.0
@export var asker_wave := 14.0
@export var asker_waves := 0.9
@export var asker_skin := Color("cf9f68")
@export var asker_shirt := Color("d9702c")
## Where more than one lives: how far to the side the others stand, and how tall they are.
@export var asker_apart := 2.6
@export var asker_smaller := 0.8
@export var asker_hat := Color("2b2724")
## The gold ring over the office of every block that counts for you (metres).
@export var halo_radius := 3.6
@export var halo_thickness := 0.5
@export var halo_lift := 9.0
@export var halo_glow := 0.35
@export var halo_color := Color("f2c14a")
@export var border_width := 1.2
## The strips round a free block are wider, and two dashes long.
@export var free_width := 2.3
@export var dash_length := 2.6
@export var dash_gap := 1.5
@export var unit_ring_margin := 1.5             # how far a unit's ring stands out from its walls
@export var unit_ring_join := 9.0               # buildings within twice this share one ring


# Accessors rather than indexing the arrays from a const preload: in the editor the
# parser folds a const resource's unsaved arrays to null and rejects the index.
## How well off a district of `kind` is.
func wealth_of_kind(kind: String) -> float:
	var d := kinds.find(kind)
	return wealth[d] if d >= 0 and d < wealth.size() else 1.0


func key_name(k: int) -> String:
	return key_names[k % key_names.size()] if k >= 0 else ""


## The id of the kind of room office `k` holds; empty for none.
func held_by(k: int) -> StringName:
	return StringName(holds[k]) if k >= 0 and k < holds.size() else &""


func free_color(k: int) -> Color:
	return free_colors[k % free_colors.size()]


func opening_count() -> int:
	return opening_lines.size()


func opening_speaker(i: int) -> String:
	return opening_speakers[i] if i < opening_speakers.size() else ""


func opening_direction(i: int) -> String:
	return opening_directions[i] if i < opening_directions.size() else ""


func opening_line(i: int) -> String:
	return opening_lines[i]


## Line `k` of the Secretary's news; after the last comes the first.
func news(k: int) -> String:
	return secretary_news[k % secretary_news.size()]
