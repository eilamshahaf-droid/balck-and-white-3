class_name SleepSlip
extends PinkSlip
## In place of the pink cards about them one lavender one for all inspectors who sleep (Yawns): how many, and
## for how long.


func _init(hides_glove: bool) -> void:
	super(I.form_link, hides_glove)


func _ready() -> void:
	super()
	theme_type_variation = &"GodForm"


## So `many` sleep for so many `seconds` more.
func update(many: int, seconds: float) -> void:
	_face.visible = false
	_plate.visible = false
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_say(_title, "%d asleep" % many)
	_say(_clock_label, _clock(seconds))
	_fit()
