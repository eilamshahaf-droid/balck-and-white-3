class_name Shouts
extends Node
## What somebody the hand throws shouts, and an inspector who has had enough says last: said on the line
## at the bottom (SaidLine). Never the same words twice from the same person, nor again before all of their kind were heard.

const S: SaidSettings = preload("res://data/said.tres")
const I: InspectorSettings = preload("res://data/inspectors.tres")

@export var hand: GodHand
@export var inspectors: Inspectors

## Lines of a kind (by the first of them) that were heard since all of them were; kept from one city to the next.
static var _heard: Dictionary[String, Array] = {}


func _ready() -> void:
	hand.released.connect(_on_released)
	inspectors.sent_home.connect(func(who: Inspector) -> void: Voice.say(who, I.home_words, Voice.When.NOW))
	inspectors.sat_on_roof.connect(func(who: Inspector) -> void: Voice.say(who, I.roof_words, Voice.When.NOW))
	inspectors.shift_over.connect(func(who: Inspector) -> void: Voice.say(who, I.shift_words))


func _on_released(body: Node3D, speed: float) -> void:
	if speed > 0.0:
		_pick(body, S.shouts_of(Voice.of(body)))
	elif body is Clerk or body is Inspector and inspectors.out.has(body):   # else he has gone in somewhere (Surprise)
		_pick(body, S.put_down)


## One of `lines` that `who` hasn't said yet and nobody else since all of them were heard, if there is one.
func _pick(who: Node3D, lines: Array) -> void:
	if lines.is_empty():
		return
	var said: Array = who.get_meta(&"said", [])
	var heard: Array = _heard.get_or_add(lines[0], [])
	if heard.size() >= lines.size():
		heard.assign([heard[-1]] if lines.size() > 1 else [])   # not that one twice in a row
	var open := lines.filter(func(one: String) -> bool: return not heard.has(one) and not said.has(one))
	if open.is_empty():
		return
	var line: String = open.pick_random()
	heard.append(line)
	who.set_meta(&"said", said + [line])
	Voice.say(who, line, Voice.When.NOW)
