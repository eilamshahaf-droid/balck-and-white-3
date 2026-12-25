class_name Voice
extends RefCounted
## How anybody in the city says something: `say` hands it to the line at the bottom of the screen
## (SaidLine), under a key that says whose face and name go with it (SaidSettings).

enum When {
	IN_TURN,   ## waits for the line that stands there
	NOW,       ## answers the hand: cuts a line short that could have been read
	MUMBLED,   ## only when nobody speaks, and not again for a while
}

## SaidLine is in this group; a scene without it has nobody to hear.
const GROUP := &"said_line"

## Lines of a kind (by the first of them) that were heard since all of them were; kept from one city to the next.
static var _heard: Dictionary[String, Array] = {}


## One of `lines` nobody has said since all of them were heard, nor is in `said`; "" for none.
static func one_of(lines: Array, said: Array = []) -> String:
	if lines.is_empty():
		return ""
	var heard: Array = _heard.get_or_add(lines[0], [])
	if heard.size() >= lines.size():
		heard.assign([heard[-1]] if lines.size() > 1 else [])   # not that one twice in a row
	var open := lines.filter(func(one: String) -> bool: return not heard.has(one) and not said.has(one))
	if open.is_empty():
		return ""
	heard.append(open.pick_random())
	return heard[-1]


## `speaker` says `words`.
static func say(speaker: Node3D, words: String, when := When.IN_TURN) -> void:
	_hear(speaker, of(speaker), words, speaker, when)


## `speaker` says `words` about the house `about`: a click on the line opens it.
static func say_about(speaker: Node3D, words: String, about: Node3D) -> void:
	_hear(speaker, of(speaker), words, speaker, When.IN_TURN, about)


## `speaker` says `words` with `picture` beside them, which shows what to do.
static func say_shown(speaker: Node3D, words: String, picture: Texture2D) -> void:
	_hear(speaker, of(speaker), words, speaker, When.NOW, null, picture)


## Somebody who isn't in sight says it; `from` is any node of the scene.
static func say_as(from: Node, voice: StringName, words: String, when := When.IN_TURN, about: Node3D = null) -> void:
	_hear(from, voice, words, null, when, about)


## Whoever speaks is gone: his line goes with him.
static func fall_silent(from: Node) -> void:
	var line := from.get_tree().get_first_node_in_group(GROUP)
	if line:
		line.call(&"fall_silent")


static func _hear(from: Node, voice: StringName, words: String, speaker: Node3D, when: When,
		about: Node3D = null, picture: Texture2D = null) -> void:
	var line := from.get_tree().get_first_node_in_group(GROUP)
	if line and voice != &"" and not FloatingNote.quiet:
		line.call(&"take", voice, words, speaker, when, about, picture)   # by name: SaidLine knows the whole desk


## Whose face and lines `body` has; &"" for a thing that has nothing to say.
static func of(body: Node3D) -> StringName:
	if body is Clerk:
		return &"clerk"
	if body is Inspector:
		match (body as Inspector).wears():
			Inspector.Wear.HELMET:
				return &"helmet"
			Inspector.Wear.DENTED:
				return &"dented"
			Inspector.Wear.BARE:
				return &"bare"
			Inspector.Wear.NEIGHBOUR:
				return &"neighbour"
		return &"hat"
	if body is WindowAnswer:
		return &"window"
	if body is Taxi:
		return &"driver"
	if body is Citizen:
		match (body as Citizen).resident.rank:
			Resident.Rank.AGENT:
				return &"fixer"
			Resident.Rank.MISSIONARY:
				return &"rep"
			Resident.Rank.HIGH_PRIEST:
				return &"secretary"
	return &""
