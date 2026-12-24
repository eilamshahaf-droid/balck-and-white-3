class_name Shouts
extends Node
## What somebody the hand throws shouts, and an inspector who has had enough says last: said on the line
## at the bottom (SaidLine). Never the same words twice in a row, nor twice from the same person.

const S: SaidSettings = preload("res://data/said.tres")
const I: InspectorSettings = preload("res://data/inspectors.tres")

@export var hand: GodHand
@export var inspectors: Inspectors

var _last := ""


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


## One of `lines` that `who` hasn't said yet and nobody said just now, if there is one.
func _pick(who: Node3D, lines: Array) -> void:
	var said: Array = who.get_meta(&"said", [])
	var open := lines.filter(func(one: String) -> bool: return one != _last and not said.has(one))
	if open.is_empty():
		return
	_last = open.pick_random()
	who.set_meta(&"said", said + [_last])
	Voice.say(who, _last, Voice.When.NOW)
