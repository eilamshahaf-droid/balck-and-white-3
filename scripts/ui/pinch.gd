class_name Pinch
extends RefCounted
## Two fingers on the screen, for whatever zooms: the city and the room designer.

var _fingers := {}   # finger -> where it is


## Take in `event`. What two fingers' distance changed by, as a zoom (less than 1 is nearer);
## 1 while nothing changed.
func feed(event: InputEvent) -> float:
	if event is InputEventScreenTouch:
		var tap := event as InputEventScreenTouch
		if tap.pressed:
			_fingers[tap.index] = tap.position
		else:
			_fingers.erase(tap.index)
	elif event is InputEventScreenDrag and is_on():
		var drag := event as InputEventScreenDrag
		var before := _spread()
		_fingers[drag.index] = drag.position
		return before / maxf(_spread(), 1.0)
	return 1.0


## Whether two fingers are down.
func is_on() -> bool:
	return _fingers.size() >= 2


## Between the two.
func middle() -> Vector2:
	var at := _fingers.values()
	return ((at[0] as Vector2) + (at[1] as Vector2)) / 2.0


func _spread() -> float:
	var at := _fingers.values()
	return maxf((at[0] as Vector2).distance_to(at[1]), 1.0)
