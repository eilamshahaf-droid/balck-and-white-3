class_name Along
extends Node
## What else comes to a new district with the house (Carried), by how the one before ended. After Control: a
## Fixer, who needs no Secret Office and stays until the first block is won. After Freedom: the house next door
## has heard about you and asks you in at once (Districts.hear).

const S: AlongSettings = preload("res://data/along.tres")

@export var districts: Districts
@export var population: Population
@export var breaches: Breaches
@export var early: EarlyRooms

## The Fixer on loan, or null.
var fixer: Resident

var _leaves_in := INF


func _ready() -> void:
	districts.block_changed.connect(_on_block_changed)
	districts.layout_ready.connect(_set_down_plant)
	set_process(false)


func _process(delta: float) -> void:
	_leaves_in -= delta
	if _leaves_in > 0.0 or breaches.is_busy(fixer):
		return
	set_process(false)
	if is_instance_valid(fixer.body):
		Voice.say(fixer.body, S.fixer_leaves)
	population.dismiss(fixer)
	fixer = null


## A new city, and whatever house came stands (Saving, HouseArrival).
func arrive() -> void:
	early.stand()
	if Carried.now() == null:
		return
	if Carried.now().how == Carried.How.CONTROL:
		fixer = population.recruit(districts.start_building())
		population.convert_to(fixer, Resident.Rank.AGENT)
		population.bring_out(fixer)
		if is_instance_valid(fixer.body):
			Voice.say(fixer.body, S.fixer_words)
	else:
		districts.hear()


## No house came: the lot stays a yard, with the Secretary's potted plant in it.
func _set_down_plant() -> void:
	if Carried.now() == null or not Carried.now().house.is_empty():
		return
	var plant: Node3D = (load(S.plant) as PackedScene).instantiate()
	var at := StageProfile.now().lot_middle
	plant.scale = Vector3.ONE * S.plant_size
	districts.city.add_child(plant)
	plant.global_position = Vector3(at.x, 0.0, at.y)


func _on_block_changed(_block: int, state: Districts.State) -> void:
	if fixer and state in [Districts.State.TAKEN, Districts.State.FREE] and not is_processing():
		_leaves_in = S.fixer_stays
		set_process(true)


## What a saved city keeps of this (Saving); the house that asks Districts keeps.
func to_save() -> Dictionary:
	return {"fixer": fixer.id if fixer else -1, "leaves_in": _leaves_in}


## Back to a saved city: after Population.
func from_save(saved: Dictionary) -> void:
	var id: int = saved.get("fixer", -1)
	fixer = population.residents[id] if id >= 0 else null
	_leaves_in = saved.get("leaves_in", INF)
	set_process(fixer != null and _leaves_in < INF)
