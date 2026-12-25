class_name EarlyRooms
extends Node
## From the second district on nobody starts with an empty house: a few rooms (StageProfile.early_rooms) stand in the
## headquarters already and cost nothing, where the player had them in the last one if they go there, and the rest of
## that headquarters (Carried.home) lies there in thin pencil until somebody asks for it (Pencil.remember).

const Sfx := preload("res://scripts/sfx.gd")
const S: AlongSettings = preload("res://data/along.tres")

@export var rooms: Rooms
@export var pencil: Pencil
@export var districts: Districts


## The Secretary was here before you (Along).
func stand() -> void:
	var stage := StageProfile.now()
	if stage.early_rooms.is_empty():
		return
	var home := districts.headquarters
	var last := _last_home()
	var was_muted := Sfx.muted   # they were put up before you came
	Sfx.muted = true
	for id in stage.early_rooms:
		var kind := rooms.settings.kind(id)
		var spot := rooms.first_place(home, kind)
		for room: Dictionary in last:
			if room.kind == id and rooms.why_not_stand(home, kind, room.origin) == "":
				spot = room.origin
				last.erase(room)
				break
		if spot.x >= 0:
			rooms.give(home, kind, spot)
	Sfx.muted = was_muted
	pencil.remember(home, last)
	Voice.say_as(self, &"secretary", S.came_early, Voice.When.IN_TURN, districts.buildings[home])


## The rooms of the headquarters in the district before, the oldest first.
func _last_home() -> Array:
	var last: Array = Carried.now().home.get("rooms", []).duplicate() if Carried.now() else []
	last.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.age > b.age)
	return last
