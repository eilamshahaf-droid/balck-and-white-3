class_name Witnesses
extends Node
## Somebody saw that: once the first block is won, every man of City Hall's the hand throws opens the eye a little
## (Faith.exposure). Whoever walked nearest looks up, and says so with a scrap over his head. Carrying one off and
## setting him down is seen by nobody, and above `seen_until` they have seen it all.

const I: InspectorSettings = preload("res://data/inspectors.tres")
const ABOVE := Vector3(0.0, 2.6, 0.0)

@export var hand: GodHand
@export var districts: Districts
@export var faith: Faith
@export var population: Population


func _ready() -> void:
	hand.released.connect(_on_released)


func _on_released(body: Node3D, speed: float) -> void:
	if speed <= 0.0 or not body is Inspector or districts.settled_count() < I.seen_from_blocks or faith.exposure >= I.seen_until:
		return
	faith.add_exposure(I.seen_exposure)
	var from := Vector3(body.global_position.x, 0.0, body.global_position.z)
	var who := population.resident_near(from, I.seen_within)
	if who:
		who.body.notice(body.global_position)
		from = who.body.global_position
	FloatingNote.pop(self, from + ABOVE, I.seen_note, FloatingNote.Look.BAD)
