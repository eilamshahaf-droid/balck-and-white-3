class_name ShrineHouse
extends Node3D
## How the house somebody left you looks (GiftHouse, Shrine): the Artist's old chest of drawers with a
## window in each. When it comes the camera goes there once: its windows light up, its drawers slide open,
## and years of letters to a god fall out, which City Hall could never deliver. Some of them stay before the door. The bulbs
## in the top drawer and the cut-out hand on the roof say from far off that a yawn is ready.

const S: ShrineSettings = preload("res://data/shrine.tres")
const HOUSE := "res://assets/models/plots/shrine_house.glb"
const POST := "res://assets/models/plots/shrine_post.glb"
const SIGN := "res://assets/models/plots/shrine_sign.glb"
const MARKER: Font = preload("res://assets/fonts/PermanentMarker-Regular.woff2")
const TYPED: Font = preload("res://assets/fonts/CourierPrime-Bold.woff2")
const PIXELS := 96                       # the size letters are drawn at, whatever theirs in metres
const DRAWERS := 4
const DRAWER_HIGH := 3.25                # from one drawer to the next, from the lowest's floor on,
const DRAWER_FLOOR := 3.28
const LETTERS_IN := Vector3(0.0, 0.0, -2.7)   # and what lies in it is so far to the front
const NOTE_AT := Vector3(0.0, 3.05, -4.36)
const PINK_AT := 0.62                    # on the bundle
const GRAVITY := 9.0

@export var shrine: Shrine
@export var districts: Districts
@export var rig: GodCamera

var _house: Node3D
var _outside := Node3D.new()             # what goes when the camera looks through the house
var _drawers: Array[Array] = []          # the meshes that slide with each
var _glass: Array[StandardMaterial3D] = []
var _bulbs := StandardMaterial3D.new()
var _hands: Array[MeshInstance3D] = []   # the sign's: shut, open
var _heap: MeshInstance3D
var _full: Array[MeshInstance3D] = []    # what lies in the drawers while they are open
var _post := MultiMeshInstance3D.new()   # the letters in the air
var _at: Array[Transform3D] = []
var _speed := PackedVector3Array()
var _wind := false


func _ready() -> void:
	districts.gift_came.connect(_on_gift_came)
	shrine.changed.connect(_show_ready)
	rig.glass.seen_through.connect(func(building: Node3D, on: bool) -> void:
		if building == _house:
			_outside.visible = not on)
	set_process(false)


func _on_gift_came(index: int) -> void:
	_house = districts.buildings[index]
	_build()
	_show_ready()
	if FloatingNote.quiet or DisplayServer.get_name() == "headless":
		for floor_at in DRAWERS:
			_light(floor_at)
	else:
		_show_it()


# --- What stands there ---

## Its parts lie side by side under the building, where the camera's fade looks for them.
func _build() -> void:
	var down := Vector3(0.0, -BuildingBox.size_of(_house).y / 2.0, 0.0)
	_outside.position = down
	_house.add_child(_outside)
	var parts := _parts_of(HOUSE)
	var wood := _painted(parts[&"body"])
	for part: StringName in [&"body", &"note"]:
		_put(parts[part], wood, _house, down)
	for n in DRAWERS:
		var glass := StandardMaterial3D.new()
		glass.albedo_color = S.glass_dark
		_glass.append(glass)
		_drawers.append([_put(parts[StringName("drawer_%d" % n)], wood, _house, down),
				_put(parts[StringName("glass_%d" % n)], glass, _house, down)])
	_bulbs.albedo_color = S.bulbs_dull
	_bulbs.emission_enabled = true
	_bulbs.emission = S.bulbs_lit
	_bulbs.emission_energy_multiplier = 0.0
	_drawers[-1].append(_put(parts[&"bulbs"], _bulbs, _house, down))
	_write(S.note_words, MARKER, 0.62, Transform3D(Basis(Vector3.UP, PI), NOTE_AT))
	_hang_sign(Vector3(0.0, -down.y * 2.0, 0.0))
	_lay_post()


func _hang_sign(roof: Vector3) -> void:
	var parts := _parts_of(SIGN)
	var card := _painted(parts[&"stand"])
	_put(parts[&"stand"], card, _outside, roof)
	_put(parts[&"bulbs"], _bulbs, _outside, roof)
	for part: StringName in [&"hand_shut", &"hand_open"]:
		_hands.append(_put(parts[part], card, _outside, roof))


## What stays before the door for good: the bundle City Hall gave back, and a few letters.
func _lay_post() -> void:
	var parts := _parts_of(POST)
	var paper := _painted(parts[&"letter"])
	var turned := deg_to_rad(S.bundle_turned)
	var bundle := _put(parts[&"bundle"], paper, _outside, _ground(S.bundle_at))
	bundle.rotation.y = turned
	var pink := StandardMaterial3D.new()
	pink.albedo_color = S.note_pink
	var note := _put(parts[&"city_hall_note"], pink, _outside, _ground(S.bundle_at) + Vector3.UP * PINK_AT)
	note.rotation.y = turned
	note.scale = Vector3(S.note_scale, 1.0, S.note_scale)
	_write(S.post_words, TYPED, 0.46, Transform3D(Basis(Vector3.UP, PI + turned) * Basis(Vector3.RIGHT, -PI / 2.0),
			note.position + Vector3.UP * 0.12))
	for k in S.stay_at.size():
		_put(parts[&"letter"], paper, _outside, _ground(S.stay_at[k])).rotation.y = k * 2.1 + 0.4
	_heap = _put(parts[&"heap"], paper, _outside, _ground(S.heap_at))
	_heap.visible = false
	for n in range(1, DRAWERS):
		var full := _put(parts[&"drawerful"], paper, _outside, LETTERS_IN + Vector3.UP * (DRAWER_FLOOR + DRAWER_HIGH * (n - 1)))
		full.visible = false
		_full.append(full)
	_post.multimesh = MultiMesh.new()
	_post.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_post.multimesh.mesh = parts[&"letter"]
	_post.material_override = paper
	_post.top_level = true
	_post.visible = false
	add_child(_post)


## A place on the pavement: `at` metres along the front and before it.
func _ground(at: Vector2) -> Vector3:
	return Vector3(at.x, 0.02, -at.y)


func _parts_of(path: String) -> Dictionary[StringName, Mesh]:
	var out: Dictionary[StringName, Mesh] = {}
	var scene := (load(path) as PackedScene).instantiate()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		out[node.name] = node.mesh
	scene.free()
	return out


## Its picture on a plain material, which the art style can swap for its own.
func _painted(mesh: Mesh) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_texture = (mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture
	return look


func _put(mesh: Mesh, look: Material, on: Node3D, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = look
	part.position = at
	on.add_child(part)
	return part


func _write(words: String, font: Font, high: float, place: Transform3D) -> void:
	var label := Label3D.new()
	label.text = words
	label.font = font
	label.font_size = PIXELS
	label.pixel_size = high / PIXELS
	label.modulate = S.ink
	label.outline_size = 0
	label.double_sided = false
	label.line_spacing = -PIXELS * 0.15
	label.transform = place
	_outside.add_child(label)


# --- What it says ---

## A yawn is ready: the hand on the roof is open and all bulbs shine.
func _show_ready() -> void:
	if _house == null:
		return
	var ready_now := shrine.yawns() > 0
	_hands[0].visible = not ready_now
	_hands[1].visible = ready_now
	_bulbs.albedo_color = S.bulbs_lit if ready_now else S.bulbs_dull
	_bulbs.emission_energy_multiplier = S.bulbs_glow if ready_now else 0.0


func _light(n: int) -> void:
	_glass[n].albedo_color = S.glass_lit


# --- The first look at it ---

func _show_it() -> void:
	_fly_before()
	var first_look := create_tween()
	first_look.tween_interval(S.lights_at)
	for n in DRAWERS:
		first_look.tween_callback(_light.bind(n))
		first_look.tween_interval(S.light_each)
	first_look.tween_interval(maxf(S.opens_at - S.lights_at - S.light_each * DRAWERS, 0.0))
	first_look.tween_callback(_spill)
	first_look.tween_method(_pull, 0.0, 1.0, S.opens).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	first_look.tween_interval(S.closes_at - S.opens_at - S.opens)
	first_look.tween_callback(func() -> void: _wind = true)
	first_look.tween_method(_pull, 1.0, 0.0, S.closes).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	first_look.tween_callback(func() -> void:
		for full in _full:
			full.queue_free()
		_full.clear())
	first_look.parallel().tween_property(_heap, ^"scale", Vector3(0.6, 0.01, 0.6), S.closes)
	first_look.tween_interval(S.gone_at - S.closes_at - S.closes)
	first_look.tween_callback(func() -> void:
		_heap.queue_free()
		_post.queue_free()
		rig.glass.look_through_to(null)
		set_process(false))


## To where its front can be seen, whatever stands before it.
func _fly_before() -> void:
	var size := BuildingBox.size_of(_house)
	var front := -_house.global_basis.z
	var spots: Array[Vector3] = []
	for y: float in [-0.45, 0.0, 0.42]:
		for x: float in [-0.4, 0.0, 0.4]:
			spots.append(_house.to_global(Vector3(size.x * x, size.y * y, -size.z / 2.0 - 3.0)))
	var yaws: Array[float] = []
	for aside in S.asides:
		yaws.append(atan2(front.x, front.z) + deg_to_rad(aside))
	var pitches: Array[float] = []
	for pitch in S.pitches:
		pitches.append(deg_to_rad(pitch))
	rig.turn_to(rig.best_view(spots, _house.global_position, S.away, yaws, pitches, 3.0))
	rig.fly_to(_house.global_position, false, S.away)
	rig.glass.look_through_to(_house)


## All drawers so far out, 0 to 1.
func _pull(share: float) -> void:
	for n in DRAWERS:
		for part: MeshInstance3D in _drawers[n]:
			part.position.z = -S.pulled[n] * share
	for k in _full.size():
		_full[k].position.z = LETTERS_IN.z * minf(share * 2.0, 1.0) - S.pulled[k + 1] * share + 1.0


## The letters shoot out over the drawers' edges, and a heap grows under them.
func _spill() -> void:
	for full in _full:
		full.visible = true
	_heap.visible = true
	_heap.scale = Vector3(0.4, 0.02, 0.4)
	create_tween().tween_property(_heap, ^"scale", Vector3.ONE, 1.6).set_delay(0.7).set_trans(Tween.TRANS_SINE)
	var size := BuildingBox.size_of(_house)
	_post.multimesh.instance_count = S.letters
	for k in S.letters:
		var n := 1 + k % (DRAWERS - 1)
		var from := Vector3(randf_range(-0.4, 0.4) * size.x, DRAWER_FLOOR + DRAWER_HIGH * (n - 1) + 1.6 - size.y / 2.0,
				-size.z / 2.0 - 0.5)
		_at.append(Transform3D(_house.global_basis * Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, 0.0)),
				_house.to_global(from)))
		_speed.append(_house.global_basis * Vector3(randf_range(-1.6, 1.6), randf_range(1.0, 4.5), randf_range(-3.6, -1.0)))
	_post.visible = true
	set_process(true)


## They fall, lie where they fell, and at the end the wind has them.
func _process(delta: float) -> void:
	for k in _at.size():
		var lies := _at[k].origin.y <= 0.05 and not _wind
		if not lies:
			_speed[k] += (Vector3(2.0, 7.0 + k % 5, 1.5) if _wind else Vector3.DOWN * GRAVITY) * delta
			_at[k].origin += _speed[k] * delta
			_at[k].basis = Basis(Vector3(0.5, 0.3, 0.8).normalized(), delta * (2.0 + k % 4)) * _at[k].basis
			if _at[k].origin.y <= 0.05 and not _wind:
				_speed[k] = Vector3.ZERO
				_at[k] = Transform3D(Basis(Vector3.UP, k * 1.7), Vector3(_at[k].origin.x, 0.04 + 0.01 * (k % 9), _at[k].origin.z))
		_post.multimesh.set_instance_transform(k, _at[k])
