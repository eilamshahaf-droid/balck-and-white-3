class_name RoomFinishes
extends Resource
## The wallpapers and floors on offer (data/room_finishes.tres; load with load(): its
## arrays are typed). The first of each is what a room has when nobody chose.

@export var papers: Array[RoomFinish] = []
@export var floors: Array[RoomFinish] = []


## The wallpaper called `id`; the first when there is none by that name.
func paper(id: StringName) -> RoomFinish:
	return _find(papers, id)


func ground(id: StringName) -> RoomFinish:
	return _find(floors, id)


func _find(list: Array[RoomFinish], id: StringName) -> RoomFinish:
	for finish in list:
		if finish.id == id:
			return finish
	return list[0]
