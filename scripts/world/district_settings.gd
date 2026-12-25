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
@export var held_line := "Held here: %s"
## The same on any other house of that block: the office, and what it holds.
@export var held_there := "%s: %s"
@export var offices_send := "One of %d offices that\nsend inspectors"
@export var offices_last := "The last office that\nsends inspectors"
@export var key_board_color := Color(0.45, 0.12, 0.12)
## The same once its block is taken, and once it is free.
@export var key_board_yours := Color("6b4210")
@export var key_board_free := Color("1c6f69")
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
## Under the hint, while the house it is about can't be seen: a click flies there.
@export var mission_show := "Show me"
@export var mission_item := "MINUTES · ITEM %d"
@export var mission_urgent := "MINUTES · ANY OTHER BUSINESS"
@export var mission_build := "[Mail room], [apartment], [office]"
@export var mission_build_hint := "Click PLAN US."
@export var mission_sign := "Your neighbours are joining you"
@export var mission_sign_hint := "Knock on the next door."
@export var mission_shops := "[Mail room], [apartment], [shop]"
@export var mission_shops_hint := "Shop workers must live in the same building."
@export var mission_more := "[Another apartment], [another shop]"
@export var mission_choose := "Choose a block to win over"
@export var mission_choose_hint := "Click a long red sign on a roof."
## The picture of one, on the slip.
@export var mission_office := Vector2(190, 116)
@export var mission_inspector := "An inspector. Throw him!"
## From the first won block on, when a throw is seen (Witnesses).
@export var mission_inspector_later := "An inspector. He's all yours."
@export var mission_inspector_hint := "Nobody comes over while he looks around."
## Once, after the first block: the other thing to do with him (Surprise).
@export var mission_surprise_hint := "Or set him down on City Hall's office."
@export var mission_win := "Two ways to win a block. Or both, on two blocks."
## After the first block won, freed or taken (its houses): the first room there.
@export var mission_asked := "One of them asks you in. Plan it."
@export var mission_furnish := "%s new houses. Furnish one."
@export var mission_furnish_hint := "Its office is yours already. The rest sign over."
@export var mission_last := "One more block and City Hall gives up."
@export var mission_last_house := "One more house."
@export var mission_last_name := "The last name waits for you."
## The blocks still closed have written what they want (Wishes): how many are still needed, over the pictures of
## the wishes; it comes first for so many seconds. Then what the block being won waits for, and that they have it.
@export var mission_wishes := "%s more, and City Hall gives up."
@export var mission_so_far := "%s to go."   # the Secretary, of the blocks
@export var mission_wishes_hint := "These want something:"
@export var mission_wishes_seconds := 25.0
@export var mission_waits := "%d of %d signed."
@export var mission_waits_hint := "The others want %s."
@export var mission_heard := "They heard %s."
@export var mission_heard_seconds := 8.0
## A block City Hall took back, where only the office is missing.
@export var mission_again := "Only a Fixer opens the %s again."
## While only one of the two ways is going on.
@export var mission_appeal := "City Hall wants %s back."
@export var mission_appeal_hint := "Click that house."
@export var mission_appeal_rep := "Your Rep will answer."
## Struck through and this under it, for so long, once the homes have.
@export var mission_answered := "They'd rather stay with you."
@export var mission_answered_seconds := 6.0
@export var mission_also_fixer := "Your Fixer can work on another block meanwhile."
@export var mission_also_secret := "A Fixer from a Secret Office can open another block meanwhile."
@export var mission_also_homes := "Your homes can win another block over meanwhile."
## When no small home fits any more, before and after the first block brought better ones.
@export var mission_full := "No room left. Add a floor."
@export var mission_full_better := "No room left. A laundry, then a better flat. Or add a floor."
## What the Secretary says by themselves, once: when there are Reps (after the first block it is StageProfile.goal_news).
@export var rep_news := "Two Reps at an open door, and the office is ours."
@export var paper_news := "House 2 needs a shop. We have paper."
@export var dearer_news := "The others saw that. Now they want more."
## And with so many inspectors out (or the clerk) and a yawn half lit, once in so many seconds.
@export var candles_news := "More people in the drawers would light more candles."
@export var candles_crowd := 2
@export var candles_again := 300.0
## With so many offices taken and one Fixer: when he would eat more paper than comes in, and when a second one
## can be had.
@export var fixers_from := 2
@export var desks_news := "There's work for two Fixers. Desks first."
@export var fixers_news := "There's work for two Fixers."
## Both blocks the homes pull at wait for their wish, and there is another one to turn to: from how far the link shows its office,
## and how steeply down (degrees).
@export var others_news := "Both are waiting for you. Others aren't."
@export var others_away := 70.0
@export var others_pitch := 52.0
## The pen was left in the petition for the first time (Pen).
@export var pen_news := "When the drawer is full, I'll sign."
## Said once with the picture of the wheel: men are out of sight on two sides, or so many are out and not all in
## sight, while the camera is nearer than so many metres.
@export var back_news := "Step back. You'll see all of them."
@export var back_wheel: Texture2D = preload("res://assets/ui/icons/wheel.svg")
@export var back_men := 3
@export var back_nearer := 170.0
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
## So many blocks won, and one with an empty plot within reach (the name of its office); it goes
## when that one is being won, or after a while (seconds).
@export var mission_plot := "%s has an empty lawn"
@export var mission_plot_hint := "Room for a park or a mall."
@export var mission_plot_from := 1
@export var mission_plot_seconds := 120.0
## The homes win one block and could win two; it goes when a house of each joined within so many
## seconds, or after a while, which starts again when the second is chosen.
## The papers are full for the first time: what they are good for, each a link with its price beside it.
@export var mission_grant := "Papers full."
@export var mission_use_sign := "Sign for a neighbour"
@export var mission_use_sign_price := "{paper}%d, or"
@export var mission_use_grant: Array[String] = ["Ask for a grant", "ask for a grant"]   # alone, and after that
@export var mission_use_grant_price := "{paper}%d {arrow} $%d"
## A Fixer without orders for so many seconds hears once, for so many, where he would be of most use.
@export var mission_idle := "The Fixer is reading the paper."
@export var mission_idle_hint := "He could sign %s house%s at the %s."
@export var mission_idle_after := 10.0
@export var mission_idle_seconds := 25.0
@export var mission_favour := "Somebody is waiting in your cellar."
@export var mission_favour_after := "\"Next time I need an office.\nThis one.\""
## The house somebody left you (Shrine), until the player was in it.
@export var mission_gift := "Somebody left you a house."
## After the first yawn, from the Secretary.
@export var mission_yawn := "Was that you?"
@export var mission_gift_link := "Look inside"
@export var mission_two := "Win two blocks at once"
@export var mission_two_hint := "Your homes can pull at a second block now."
@export var mission_two_both := "With pull enough both sign at the same time."
@export var mission_two_seconds := 90.0
@export var mission_two_within := 60.0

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
## The number of the house an inspector under the hand goes to, and how much larger it is.
@export var number_lit := Color.WHITE
@export var number_lit_edge := Color("c2281f")
@export var number_lit_size := 1.35
@export var headquarters_name := "Headquarters"
## What a house of yours is called: nobody remembers its street.
@export var house_name := "No. %d"
## Why a block no block of yours touches can't be won yet: which one lies between.
@export var not_yet := "Win the %s first"
## The tape on the ground round a block you hold.
@export var controlled_border_color := Color("e0ad3c")
## Round a free block every neighbour stuck a strip of tape: each the next of these, up to
## so many degrees off, every second one with white stripes. Round a block being won it is
## blank, and as much of it gets colours as has come over.
@export var free_colors := PackedColorArray([Color("2fa39a"), Color("7d5fb2"),
		Color("e8833a"), Color("58a9dc"), Color("6aa84f")])
@export var free_tilt := 5.0
@export var blank_tape := Color("f7f0dc")
## Round the blocks that would open the one under the hand.
@export var opens_tape := Color("ffe45c")
## The pennant on a roof that came over (metres): its pole, and its flag, long and high.
@export var pennant_pole := 7.0
@export var pennant_flag := Vector2(5.5, 3.2)
## It comes out last, once the windows are lit, in so many seconds.
@export var pennant_grows := 0.3
## The windows of a house that comes over (seconds): from one floor to the next, how long they
## stay lit, and how long they take to go out.
@export var join_light_step := 0.1
@export var join_light_holds := 3.0
## And those behind a floor that was sealed.
@export var floor_light_holds := 14.0
@export var join_light_fades := 1.5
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


## The office under the hand is one of `n` that send inspectors.
func offices_line(n: int) -> String:
	return offices_last if n < 2 else offices_send % n


## Line `k` of the Secretary's news; after the last comes the first.
func news(k: int) -> String:
	return secretary_news[k % secretary_news.size()]
