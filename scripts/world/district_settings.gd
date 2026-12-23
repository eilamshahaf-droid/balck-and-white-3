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
@export var mission_build := "Build a mail room, a small apartment and a small office"
@export var mission_build_hint := "Double click the headquarters (gold roof) and fit them in. People live in the apartment, need the mail room, and work in the office: it makes paperwork. Esc closes the plan."
@export var mission_sign := "Your neighbours are signing over"
@export var mission_sign_hint := "The nearest building signs first. Keep your hand on the door to hurry them: twice as fast."
@export var mission_shops := "Give the new building a mail room, a row apartment and two shops"
@export var mission_shops_hint := "Shops make money, and only people who live in the same building work in them. Double click a building with a gold roof to plan it."
@export var mission_choose := "Choose a block to win over"
@export var mission_choose_hint := "Hold the button on a closed block's office building (red sign). Your full homes add up to a pull, and its buildings come over one by one. Or send the Fixer there to take it."
@export var mission_inspector := "An inspector. Throw him!"
@export var mission_inspector_hint := "He wants paperwork, and nobody comes over while he looks around. Lift him and throw him far away: it buys time."
@export var mission_win := "Win your first block"
@export var mission_win_hint := "More homes bring them over. A Rep Center and a Secret Office take it."
## After every block won; the first time the note says why the pay stops.
@export var mission_blocks := "Blocks won: %d of %d"
@export var mission_blocks_hint := "The City has stopped the Secretary's holiday pay. Win the next block: its office needs a neighbour of yours or a free block next to it."
@export var mission_done := "All the blocks are won"
@export var mission_done_hint := "That is the end of this trial. Go on playing as long as you like."

@export_group("Look")
@export var tooltip_interval := 0.1                        # seconds between looks under the cursor
## Gold leaf on a building of yours: its edge (metres wide), and how solid the sheet is.
@export var roof_color := Color("e0ad3c")
@export var roof_edge := 0.7
@export_range(0.0, 1.0) var roof_sheet_alpha := 0.45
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
