class_name FloatingNote
extends Label
## A scrap of tape that rises from something in the city and fades: how the player sees
## what just happened ("+ Rep", "Block complete!"). It stays the same size on screen.

const S: UiSettings = preload("res://data/ui.tres")
## The Control on the desk that holds the notes is in this group.
const LAYER := &"city_notes"

enum Look { GAIN, PLAIN, BAD }

const LOOKS: Dictionary = {Look.GAIN: &"NoteGain", Look.PLAIN: &"NoteScrap", Look.BAD: &"NoteBad"}

## No note is floated while this is on (Saving puts an old city back).
static var quiet := false

var _spot := Vector3.ZERO
var _age := 0.0
var _life := 0.0


## Float `line` over `spot` in the city; `from` is any node of the scene.
static func pop(from: Node, spot: Vector3, line: String, look := Look.PLAIN) -> void:
	var layer := from.get_tree().get_first_node_in_group(LAYER)
	if layer == null or quiet:
		return
	var note := FloatingNote.new()
	note.text = line
	note.theme_type_variation = LOOKS[look]
	note._spot = spot
	layer.add_child(note)


## How long a scrap with `words` is there: long enough to be read.
static func life_of(words: String) -> float:
	return S.float_seconds + words.length() * S.float_per_letter


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if get_minimum_size().x > S.float_widest:
		autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		custom_minimum_size.x = S.float_widest
	reset_size()
	_life = life_of(text)
	_follow()


func _process(delta: float) -> void:
	_age += delta
	if _age >= _life:
		queue_free()
		return
	modulate.a = clampf((_life - _age) / S.float_fade, 0.0, 1.0)
	_follow()


func _follow() -> void:
	var camera := get_viewport().get_camera_3d()
	visible = camera != null and not camera.is_position_behind(_spot)
	if visible:
		position = camera.unproject_position(_spot) \
				- Vector2(size.x / 2.0, size.y + S.float_rise * _age)
