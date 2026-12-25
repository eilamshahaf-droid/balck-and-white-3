class_name Shouts
extends Node
## What somebody the hand lifts, throws or sets down says, an inspector who has had enough, and Reps and Fixers
## whose work at an office is over: said on the line
## at the bottom (SaidLine). Never the same words twice from the same person, nor again before all of their kind were heard.

const S: SaidSettings = preload("res://data/said.tres")
const I: InspectorSettings = preload("res://data/inspectors.tres")

@export var hand: GodHand
@export var inspectors: Inspectors
@export var breaches: Breaches
@export var campaigns: Campaigns
@export var districts: Districts


func _ready() -> void:
	hand.released.connect(_on_released)
	hand.lifted.connect(func(body: Node3D) -> void:
		if Voice.of(body) == &"neighbour":
			_pick(body, S.picked_up))
	breaches.left_alone.connect(func(_b: Node3D, who: Resident) -> void:
		if who and is_instance_valid(who.body):
			Voice.say(who.body, Voice.one_of(S.too_late)))
	campaigns.taken.connect(func(building: Node3D) -> void:
		if districts.is_key(districts.index_of(building)):
			Voice.say_as(self, &"rep", Voice.one_of(S.office_taken)))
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
	var said: Array = who.get_meta(&"said", [])
	var line := Voice.one_of(lines, said)
	if line == "":
		return
	who.set_meta(&"said", said + [line])
	Voice.say(who, line, Voice.When.NOW)
