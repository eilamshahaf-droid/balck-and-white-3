class_name Leavings
extends Node3D
## What inspectors leave on the street. One who has had enough: a pink note that says the case
## is closed, and his hat. They stay there; when there are too many the oldest goes. One who
## came as a neighbour loses pink sheets out of his case all the way, and those blow away.

const I: InspectorSettings = preload("res://data/inspectors.tres")
const STAMP_FONT: Font = preload("res://assets/fonts/SpecialElite-Regular.woff2")
const HAND_FONT: Font = preload("res://assets/fonts/PermanentMarker-Regular.woff2")
const FONT_PIXELS := 40
const NOTE_MASS := 0.2
const THICK := 0.24   # so that it lies over the street, which is a little higher than its floor

@export var inspectors: Inspectors

var _things: Array[LostThing] = []
var _sheets: Array[Node3D] = []   # pink ones on the street now
var _paper := StandardMaterial3D.new()


func _ready() -> void:
	_paper.albedo_color = I.closed_paper
	inspectors.sent_home.connect(func(who: Inspector) -> void: who.got_up.connect(_on_got_up.bind(who)))
	inspectors.sent.connect(func(who: Inspector, _from: Node3D) -> void: who.sheet_lost.connect(_drop_sheet))


func _on_got_up(who: Inspector) -> void:
	_keep(who.lose_hat())
	var size := Vector3(I.closed_size.x, THICK, I.closed_size.y)
	var sheet := MeshInstance3D.new()
	sheet.mesh = SharedMeshes.box(Vector3.ONE)
	sheet.material_override = _paper
	sheet.scale = size
	var note := LostThing.new(size, sheet, NOTE_MASS)
	_write(note, I.closed_stamp, STAMP_FONT, I.closed_red, -0.3, 0.75)
	_write(note, I.closed_words, HAND_FONT, I.grave_ink, 0.14, 0.8)
	add_child(note)
	# Readable from where the player looks.
	var camera := get_viewport().get_camera_3d()
	var turn := camera.global_rotation.y if camera else 0.0
	note.global_position = who.global_position + Vector3(I.closed_beside, THICK, 0.0).rotated(Vector3.UP, turn)
	note.rotation.y = turn + I.closed_tilt
	_keep(note)


## A pink sheet sails from `from` to the street.
func _drop_sheet(from: Vector3) -> void:
	var sheet := MeshInstance3D.new()
	sheet.mesh = SharedMeshes.box(Vector3.ONE)
	sheet.material_override = _paper
	sheet.scale = Vector3(I.sheet_size.x, 0.03, I.sheet_size.y)
	add_child(sheet)
	_sheets.append(sheet)
	sheet.tree_exiting.connect(func() -> void: _sheets.erase(sheet))
	sheet.global_position = from
	sheet.rotation = Vector3(0.6, randf() * TAU, 0.4)
	var down := Vector3(from.x + randf_range(-0.8, 0.8), THICK, from.z + randf_range(-0.8, 0.8))
	var way := create_tween()
	way.tween_property(sheet, ^"position", down, I.sheet_falls).set_trans(Tween.TRANS_SINE)
	way.parallel().tween_property(sheet, ^"rotation", Vector3(0.0, sheet.rotation.y + 1.5, 0.0), I.sheet_falls)
	way.tween_interval(I.sheet_stays)
	way.tween_property(sheet, ^"scale", Vector3.ONE * 0.01, I.sheet_falls)
	way.tween_callback(sheet.queue_free)


## Where the pink sheet nearest to `to` lies; Vector3.INF when there is none.
func nearest_sheet(to: Vector3) -> Vector3:
	var best := Vector3.INF
	for sheet in _sheets:
		if sheet.global_position.distance_to(to) < best.distance_to(to):
			best = sheet.global_position
	return best


func _keep(thing: LostThing) -> void:
	thing.leave()
	# Untyped: one that fell off the world is freed already.
	_things.assign(_things.filter(func(t: Variant) -> bool: return is_instance_valid(t)))
	_things.append(thing)
	if _things.size() > I.closed_most:
		_things.pop_front().queue_free()


## `words` over `share` of the width of `note`, their middle so far down it (-0.5 to 0.5).
func _write(note: LostThing, words: String, font: Font, color: Color, down: float, share: float) -> void:
	var label := Label3D.new()
	label.text = words
	label.font = font
	label.font_size = FONT_PIXELS
	label.outline_size = 0
	label.modulate = color
	label.shaded = false
	label.double_sided = false
	label.pixel_size = I.closed_size.x * share / font.get_multiline_string_size(words,
			HORIZONTAL_ALIGNMENT_CENTER, -1.0, FONT_PIXELS).x
	label.rotation.x = -PI / 2.0
	label.position = Vector3(0.0, THICK / 2.0 + 0.02, I.closed_size.y * down)
	note.add_child(label)
