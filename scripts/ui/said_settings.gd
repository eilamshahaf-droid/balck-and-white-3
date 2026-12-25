class_name SaidSettings
extends Resource
## Who speaks in the city and how (SaidLine): faces, names, what they shout (Shouts), and how long
## and where a line stands. Load it with `load()` or ask through the functions.

## A voice is a key: how an inspector looks, or who somebody is.
@export var faces: Dictionary[StringName, Texture2D] = {}
@export var names := {
	&"hat": "AN INSPECTOR", &"helmet": "AN INSPECTOR", &"dented": "AN INSPECTOR", &"bare": "AN INSPECTOR",
	&"neighbour": "A \"NEIGHBOUR\"", &"clerk": "THE CLERK", &"fixer": "THE FIXER", &"rep": "A REP",
	&"secretary": "THE SECRETARY", &"driver": "A TAXI",
	&"city_hall": "CITY HALL", &"window": "A NEIGHBOUR",
}

@export_group("Shouts")
## What people the hand throws shout, and an inspector set down gently says.
@export var shouts := {
	&"hat": ["In writing, please!", "This is going in the report!", "My hat!",
			"I have an appointment!", "Is this your building?"],
	&"helmet": ["In writing, please!", "This is going in the report!", "I have an appointment!",
			"Is this your building?"],
	&"neighbour": ["I live here!"],
	&"fixer": ["I know a man for this, too.", "I was never here."],
	&"rep": ["On my way!", "Is there a chair?", "I brought leaflets.", "I practised in the lift."],
	&"secretary": ["That is not in the minutes."],
	&"driver": ["Meter's running!"],
}
## Whoever has no lines of his own shouts like the first, or with something on his head like the second.
@export var shouts_like := {&"bare": &"helmet", &"dented": &"helmet"}
@export var put_down: Array[String] = ["Hm. Noted.", "Thank you. That's not on the form.", "I'll need you to do that again."]
## Each of these is heard so often; after that he only notes it down.
@export var put_down_most := 2
## The hand picks up somebody who passes for a neighbour.
@export var picked_up: Array[String] = ["I live here. Somewhere.", "Lovely weather for a resident.", "Ask anyone. Not him.",
		"I have a cat. It's at the office."]
## The Reps have taken an office.
@export var office_taken: Array[String] = ["Two of us and one door.", "It was open. In a way."]
## The Fixer, where the neighbours were first.
@export var too_late: Array[String] = ["I was nearly in. They were nicer.", "All that for nothing. I liked the stairs.",
		"They asked. I never thought of asking."]

@export_group("Seconds")
## A line stays so long, and so much longer for each word.
@export var stays := 4.0
@export var per_word := 0.3
## Whoever answers the hand may cut a line short once it stood so long for each of its words.
@export var read_word := 0.25
@export var hops := 0.25
@export var goes := 0.2
## The next one waits so long for its turn, an answer to the hand so long; then it is dropped.
@export var waits := 15.0
## Who only has something to tell: with City Hall's men all over the place these wait so long, so many of them.
@export var chatters: Array[StringName] = [&"secretary", &"city_hall"]
@export var later_waits := 90.0
@export var later_most := 2
@export var answers_wait := 3.0
## What somebody mumbles at a door is said again only after so long.
@export var mumbles_again := 90.0

@export_group("Paper")
## Over the lower edge of the screen, and over a hint that stands there.
@export var foot := 20.0
## Under a line about a house that a click opens.
@export var opens := "Open that house"
## And under one about a place to be seen (Sight).
@export var looks := "Show me"
@export var widest := 452.0   # of the words
@export var face_size := 58.0
@export var margin := Vector2(14, 10)
@export var gap := 16.0
@export var name_font := 16
@export var font := 23
@export var line_high := 28.0
@export var paper := Color("fffdf6")
## The picture beside a line that shows what to do (`Voice.say_shown`): how high it is, and how far from the words.
@export var shown_high := 62.0
@export var shown_gap := 20.0

@export_group("Speech mark")
@export var mark_size := Vector2(48, 30)
@export var mark_tail := 12.0
## Beside the head of whoever has no sign over him, metres over his feet.
@export var mark_lift := 2.3


func face(voice: StringName) -> Texture2D:
	return faces.get(voice)


func name_of(voice: StringName) -> String:
	return names[voice]


## The lines `voice` shouts when thrown.
func shouts_of(voice: StringName) -> Array:
	return shouts.get(shouts_like.get(voice, voice), [])
