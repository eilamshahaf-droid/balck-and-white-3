class_name TitleSettings
extends Resource
## The title screen's words and looks: Form 1-A on a clipboard (the menu), Form 1-B
## (the settings) and the memo with the credits. Its papers and fonts are in
## data/ui_theme.tres and assets/ui/title/.

## Where the player's settings are kept between visits (the browser keeps user:// too).
@export var settings_path := "user://settings.cfg"

@export_group("Form 1-A")
@export var menu_header := "CITY HALL · FORM 1-A · APPLICATION FOR A CITY"
@export var tagline := "a god against the bureaucracy"
@export var question := "PURPOSE OF REQUEST (TICK ONE BOX)"
## Each row's name and the hint beside it.
## How high the small line under New Game is, in pixels.
@export var small_row := 34.0
@export var second_asking := "Second district"
@export var rows := {
	&"continue": ["Continue", "%d min in"],
	&"new_game": ["New Game", "begin a new term"],
	&"second": ["Start in the second district", ""],
	&"designer": ["Room Designer", "furnish your cubicle"],
	&"settings": ["Settings", "adjust your complaint"],
	&"credits": ["Credits", "who filed this"],
	&"quit": ["Quit", "withdraw the request"],
	&"volume": ["Sound volume", "how loud the city complains"],
	&"music": ["Music", "please hold"],
	&"fullscreen": ["Full screen", "the whole desk"],
	&"art_style": ["Miniature look", "blur, toy colours (V)"],
}
@export var note_header := "NOTE FROM THE SECRETARY"
## In its place when the saved city can't be opened any more (%s: the version it is from).
@export_multiline var note_refused := "Your city was filed on form %s. City Hall no longer accepts it. I am sorry. I liked that city."
@export var continue_refused := "filed on an old form"
## How high a slot of the row of blocks is on the Continue line.
@export var row_height := 10.0
## New Game over a saved city.
@export_multiline var note_asking := "Starting over puts the old city in the bin. I have not emptied the bin yet."
@export var keep_city := "Keep my city"
@export var start_over := "Start over"
@export_multiline var note := "This is a trial of the new rules. Your city is filed by itself, in a drawer of its own. Please do not tick more than one box."

@export_group("Form 1-B")
@export var settings_header := "CITY HALL · FORM 1-B · ADJUSTMENT OF COMPLAINT"
@export var settings_title := "Settings"
@export var settings_line := "the page under Form 1-A"
@export var settings_keys := "W A S D move · Q E turn · R F tilt\nV this look"
@export var back := "← Back"

@export_group("Credits")
@export var credits_header := "MEMO · WHO FILED THIS"
@export var credits_line := "P.S. No forms were harmed. Several were misfiled."
## One line each; a model under CC-BY must be credited here once it ships in the game
## (the Artist keeps the list in art/kits/CREDITS.md).
@export var credits := PackedStringArray([
	"Made by Eilam, with Claude",
	"Furniture and city modules: Kenney (kenney.nl), CC0",
	"More sounds: Kenney's Interface Sounds, RPG Audio and Impact Sounds (kenney.nl), CC0",
	"Hold music and the desk's sounds: made with ElevenLabs, and samples from VSCO 2 Community Edition and Freesound (CC0)",
	"The god's glove: from the WebXR hand model, Copyright (c) 2019 Amazon, MIT licence",
	"Props: made with Meshy",
	"Fonts: Special Elite and Permanent Marker (Apache 2.0), Courier Prime and Caveat (SIL OFL 1.1)",
	"Engine: Godot (godotengine.org), MIT licence",
])

@export_group("Loading")
@export var loading_header := "CITY HALL · YOUR APPLICATION"
@export var loading_title := "Processing..."
@export var loading_from := "FROM THE SECRETARY"
@export var loading_time := "Processing time: 6 to 8 weeks"
@export var loading_fetches := "The furniture is on its way: %d%%"
## One at random. Only what is true in the game today.
@export var loading_tips := PackedStringArray([
	"Inspectors can be picked up. They do not like it, but they cannot file a complaint about something that has no form.",
	"People work where they live. A shop with no homes above it is a very quiet shop.",
	"A building under your hand comes round twice as fast. Nobody knows why. There is no form for it.",
])
@export var loading_backdrop: Texture2D
@export var loading_card := Vector2(760, 400)
## Pixels the card sits above the middle of the screen, and its writing's left margin.
@export var loading_lift := 20.0
@export var loading_margin := 90.0
@export var loading_box := 40.0
@export var loading_paper := Color("faf3e6")
@export var loading_rule := Color("e2655a")
@export var blue_pen := Color("1f3f8a")
## Milliseconds of loading between two pictures, pictures of the new scene drawn behind
## the card (the first ones compile the shaders), and the seconds the card takes to go.
@export var loading_slice := 40
@export var loading_frames := 6
@export var loading_fade := 0.2

@export_group("A head start")
## While the player is at the title (HeadStart): a file only the later pack has, the seconds between
## two looks at how much of that is here and before it is asked for again when it didn't come, and
## those after which the game's files are loaded.
@export_file var later_file := "res://assets/models/meshy/ac_window.glb"
@export var later_look := 0.1
@export var later_again := 3.0
@export var head_start_after := 0.5

@export_group("Look")
@export var backdrop: Texture2D
@export var clipboard: Texture2D
@export var logo: Texture2D
@export var tack: Texture2D
## The clipboard on screen: where the board's corner is, the picture's size, its tilt.
@export var board_position := Vector2(70, 34)
@export var board_size := Vector2(690, 890)
@export var board_tilt := -1.5
## The writing on the sheet, from the board's corner.
@export var sheet := Rect2(64, 112, 492, 680)
@export var version_at := Rect2(190, 68, 240, 24)
@export var memo_position := Vector2(820, 100)
@export var memo_width := 640.0
@export var memo_tilt := 1.5

@export_group("Rows")
@export var ink := Color("24201c")
@export var rule_color := Color("9bb7d4")
@export var box_color := Color("fffaf0")
@export var highlighter := Color(1.0, 0.894, 0.361, 0.6)
@export var pencil := Color(0.169, 0.227, 0.549, 0.55)
@export var red_pen := Color("c8372d")
@export var hint_idle := 0.6
## Seconds the faint pencil tick takes to appear, and the red one to be drawn.
@export var pencil_seconds := 0.08
@export var tick_seconds := 0.15

@export_group("Rulers")
@export var ruler_color := Color("f2d36b")
@export var ruler_edge := Color("7a5a12")
@export var ruler_ink := Color("3a2a10")
@export var ruler_height := 30.0
