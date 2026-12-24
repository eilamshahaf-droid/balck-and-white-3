class_name SleepSlip
extends PinkSlip
## In place of the pink cards about them one lavender one for all inspectors who sleep (Yawns): how many, and
## for how long.


func _ready() -> void:
	super()
	theme_type_variation = &"GodForm"


## So `many` sleep for so many `seconds` more.
func update(many: int, seconds: float) -> void:
	_face.visible = false
	_plate.visible = false
	_write("%d asleep" % many, "", seconds)
