class_name AlongSettings
extends Resource
## The house that comes along to the next district (Carried): how it is chosen, who carries it and how, what is said, the
## card between the two cities and what else comes. Open data/along.tres in Godot and change values there.

@export_group("Choosing it")
@export var question := "One house comes along.\nWhich?"
## Under it, while there are more than have a photograph.
@export var question_more := "These, or point at any other."
@export var question_size := Vector2(480, 138)
@export var question_top := 72.0
@export var question_font := 38
## The line round the roof of each that can come, pixels.
@export var gold_line := 4.0
@export var stays := "Somebody has to stay."
## What its tag says: what it brings, the catch, and the button.
@export var brings := "%d{person}   {coin}$%.1f/s   {pull}%d"
@export var closed := "closed until you win a block there"
@export var take := "Take this one"
@export var light := "We travel light\ntake none"
@export var tag_size := Vector2(330, 152)
@export var tag_gap := 26.0
@export var stays_size := Vector2(270, 44)
@export var light_size := Vector2(200, 62)
## From the lower right corner of the screen.
@export var light_at := Vector2(24, 24)
## The photographs of those the player spent the most time on: how many, from the lower left corner, the picture's height in
## them, the roof's, and the note on the first.
@export var cards := 3
@export var cards_at := Vector2(28, 26)
@export var cards_gap := 18.0
@export var card_size := Vector2(228, 230)
## The yellow one grows by so much for its button.
@export var card_grows := 44.0
@export var card_photo := 150.0
@export var card_roof := 7.0
@export var card_roof_color := Color("3d2a24")
@export var card_sky := Color("bcd3e6")
@export var card_brings := "{person} %d   {pull} %d"
@export var card_longest := "you worked longest on it"
@export var card_note := Vector2(188, 28)
@export var card_tilts := PackedFloat32Array()
## Every house that can come lies in the picture, so many pixels from its edges and from the question, and no house with a
## photograph behind the photographs. The camera looks down
## one of these ways (degrees), from one of so many sides, and goes at most so far away.
@export var view_edges := Vector2(70, 40)
@export var view_pitches := PackedFloat32Array()
@export var view_turns := 16
@export var view_away := 170.0

## The hand can be off a house that long before it is put down.
@export var waits_for_hand := 0.35
## A room counts as so many seconds spent on its house.
@export var room_is_worth := 4.0

@export_group("Who carries")
## How tall they are, metres: a house has to rest on their hands.
@export var tall := 3.4
@export var before := 5
@export var behind := 3
@export var colors: Array[Color] = []
@export var rep_color := Color("4f9fd0")
@export var secretary_color := Color("7a4fae")
## Seconds until it is up, over the hand and to go.
@export var lifts := 0.3
@export var lets_down := 0.25
## Metres a second as they come, and for how long they are seen as they go.
@export var speed := 9.0
@export var walks := 4.4
## Metres along the street they get in that time.
@export var walks_to := 62.0
## Steps a second and how high; how far the house rocks (degrees) when nobody keeps time.
@export var steps := 2.6
@export var hop := 0.35
@export var rocks := 5.0
@export var rocks_every := 1.5
## Metres behind it: whoever brings the sofa and the lamp; before it: the Secretary.
@export var trail := 4.5
@export var ahead := 6.0
@export var shouts_free := "Left. Left! Your other left!"
@export var shouts_control := "Left. Left. Left."
## Degrees from the front of the house the camera may stand, how it looks down, and metres away.
@export var asides := PackedFloat32Array()
@export var pitches := PackedFloat32Array()
@export var watch_away := 64.0
## How much of its way the camera goes along.
@export_range(0.0, 1.0) var goes_along := 0.5
## The same for watching it come: over the roofs across the street.
@export var pitches_coming := PackedFloat32Array()
@export var coming_away := 55.0

@export_group("Setting it down")
@export var comes_from := 34.0
## How crooked it stands first (turned, and leaning; degrees), and seconds until two of them have it straight.
@export var crooked := 7.0
@export var leans := 4.0
@export var waits := 0.5
@export var straightens := 1.0
@export var goes_in := 1.1
@export var insisted := "They insisted."
@export var no_house := "Nobody knows whose it is. It followed you."
## Seconds after the loading card is gone.
@export var starts_after := 0.4

@export_group("Its licence")
@export var note := "LICENCE\nNOT VALID IN\nTHIS DISTRICT"
@export var note_color := Color("f0a3af")
@export var note_size := Vector2(3.4, 2.5)
@export var shutter_color := Color("9aa0a6")
## The paper across them that says when the shop opens, in two rows: how high, how tall its letters are at most, in metres.
@export var opens_color := Color("fffaf0")
@export var opens_high := 2.1
@export var opens_font := 0.95
@export var opens_tilt := -2.0
## Seconds the shutters take to go up, and the note to lie down.
@export var shutters_rise := 0.9
@export var note_falls := 0.5
## The house has been in the picture for so many seconds before they do, at least so many pixels high.
@export var seen_for := 1.0
@export var seen_large := 80.0

@export_group("What else comes")
## Whoever travels light has the Secretary's plant on the free lot: its model, and how many times as large.
@export_file("*.glb") var plant := "res://assets/models/kenney_furniture/pottedPlant.glb"
@export var plant_size := 9.0
## Control's Fixer, on the day he comes and when the first block is won; so many seconds later he is gone.
@export var fixer_words := "Until you find your own."
@export var fixer_leaves := "You'll manage."
@export var fixer_stays := 12.0
## Freedom's neighbours, on their sign.
@export var heard_words := "We heard about you.\nA whole house.\nFurnish it?"
## The Secretary, of the rooms that stand already (EarlyRooms).
@export var came_early := "I came early. Your rooms, as you had them."

@export_group("The road between")
@export var road_card := Vector2(1300, 290)
@export var road_tilt := -0.6
@export var road_seconds := 3.0
@export var road_color := Color("3a3f4f")
@export var road_line := Color("fffdf6")
@export var road_from := Color("2f9e94")
@export var road_to := Color("8f1d21")
## The house's walls and roof by the skin it has in the city (BuildingVisual).
@export var road_walls: Array[Color] = []
@export var road_roofs: Array[Color] = []
@export var road_pane := Color("fbd24a")
@export var road_awning := Color("23a06c")
