class_name LastDoor
extends Node3D
## The door of the second district's last office (`LastSeal`), over the one that is painted on the house: a pane
## of glass lit from inside, and behind it the shadow of the official, his paper across it with the
## writing backwards, and the wax flat against the glass. Beside it a window, for when nobody helps him.
## Local +z looks at the street, x to the right as seen from there, and its foot is the origin.

const L: LastSealSettings = preload("res://data/last_seal.tres")
const F: FarewellSettings = preload("res://data/farewell.tres")
const A: SealSettings = preload("res://data/seals.tres")
const LAYER := 0.012   # metres between one thing behind the glass and the next
const WRITING := preload("res://assets/fonts/SpecialElite-Regular.woff2")

static var _flat := {}   # Color -> StandardMaterial3D, the same in any light

var _leaf := Node3D.new()   # hinged at the left
var _behind := Node3D.new()   # what is to see in the glass
var _shadow := Node3D.new()
var _arm := Node3D.new()
var _paper := Node3D.new()
var _wax := Node3D.new()
var _shutters: Array[Node3D] = []
var _swing: Tween
var _jump: Tween


func _init() -> void:
	_frame(self, Rect2(-L.door.x / 2.0, 0.0, L.door.x, L.door.y), true)
	_leaf.position = Vector3(-L.door.x / 2.0, 0.0, 0.08)
	add_child(_leaf)
	_build_leaf()
	_build_glass()
	_build_window()
	_paper.visible = false
	_wax.visible = false
	_shadow.visible = false


## The crack on the handle's side, where the paper is, in the world.
func crack() -> Vector3:
	return _leaf.to_global(Vector3(L.door.x, L.strip_at, L.thick))


## Is the place `at` of the world, before the door, on it.
func has_place(at: Vector3) -> bool:
	var here := to_local(at)
	return absf(here.x) < L.door.x / 2.0 and here.y > 0.0 and here.y < L.door.y


func open(on: bool) -> void:
	if _swing:
		_swing.kill()
	_swing = create_tween()
	_swing.tween_property(_leaf, ^"rotation:y", -L.open_angle if on else 0.0, L.opens if on else L.shuts) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if on else Tween.EASE_IN)


## His shadow comes to the glass, and pulls the paper across it.
func show_shadow() -> void:
	_shadow.visible = true
	_shadow.position.x = -0.9
	create_tween().tween_property(_shadow, ^"position:x", 0.0, L.paper_after)


func pull_paper(seconds: float) -> void:
	_paper.visible = true
	_paper.scale.x = 0.01
	create_tween().tween_property(_paper, ^"scale:x", 1.0, seconds).set_trans(Tween.TRANS_SINE)


func press_wax() -> void:
	_wax.visible = true
	_wax.scale = Vector3.ONE * 1.35
	create_tween().tween_property(_wax, ^"scale", Vector3.ONE, 0.12)


## It jumps in its frame; with `knocks` his arm hits it.
func jump(knocks: bool) -> void:
	if _jump:
		_jump.kill()
	_jump = create_tween()
	_jump.tween_property(_leaf, ^"position:z", 0.08 + L.jumps, 0.04)
	_jump.parallel().tween_property(_leaf, ^"rotation:z", 0.014, 0.04)
	_jump.tween_property(_leaf, ^"position:z", 0.08, 0.1)
	_jump.parallel().tween_property(_leaf, ^"rotation:z", 0.0, 0.1)
	if knocks:
		_arm.rotation.z = 0.0
		create_tween().tween_property(_arm, ^"rotation:z", 0.7, 0.16)


## The wax is too big for the crack, and the hand pulls on: 1 is all it takes.
func bend(strain: float) -> void:
	_wax.visible = strain == 0.0   # it is in the crack
	_leaf.rotation = Vector3(0.0, -L.bends * strain, -L.bends * 0.3 * strain)


## All of it is out: only the glass is left, and his shadow with nothing before it.
func let_out() -> void:
	_paper.visible = false
	_wax.visible = false
	var spring := create_tween()
	spring.tween_property(_leaf, ^"rotation", Vector3.ZERO, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func clear_glass() -> void:
	_behind.visible = false


func open_window() -> void:
	for k in _shutters.size():
		create_tween().tween_property(_shutters[k], ^"rotation:y", -L.open_angle if k == 0 else L.open_angle, L.shutters_open)


## Where somebody stands who looks out of the window: his feet, inside.
func window_foot() -> Vector3:
	return Vector3(L.window_at.x, L.window_at.y - L.window.y / 2.0, 0.0)


# --- How it is made ---

## Light behind an opening `r`, and wood round it; with a door no sill.
func _frame(on: Node3D, r: Rect2, is_door: bool) -> void:
	_glow(on, Vector3(r.size.x, r.size.y, 0.04), Vector3(r.get_center().x, r.get_center().y, 0.0), F.door_color)
	var w := L.frame_wide
	for side: float in [-1.0, 1.0]:
		_wood(on, Vector3(w, r.size.y + w, 0.22), Vector3(r.get_center().x + side * (r.size.x + w) / 2.0, r.get_center().y + w / 2.0, 0.05), L.wood_dark)
	_wood(on, Vector3(r.size.x, w, 0.22), Vector3(r.get_center().x, r.end.y + w / 2.0, 0.05), L.wood_dark)
	if not is_door:
		_wood(on, Vector3(r.size.x + w * 3.0, w * 0.8, 0.4), Vector3(r.get_center().x, r.position.y - w * 0.4, 0.1), L.wood_dark)


func _build_leaf() -> void:
	var g := L.glass
	var top := g.end.y
	var middle := L.thick / 2.0
	_wood(_leaf, Vector3(g.position.x, L.door.y, L.thick), Vector3(g.position.x / 2.0, L.door.y / 2.0, middle), L.wood)
	var right := L.door.x - g.end.x
	_wood(_leaf, Vector3(right, L.door.y, L.thick), Vector3(L.door.x - right / 2.0, L.door.y / 2.0, middle), L.wood)
	_wood(_leaf, Vector3(g.size.x, L.door.y - top, L.thick), Vector3(g.get_center().x, (L.door.y + top) / 2.0, middle), L.wood)
	_wood(_leaf, Vector3(g.size.x, g.position.y, L.thick), Vector3(g.get_center().x, g.position.y / 2.0, middle), L.wood)
	_wood(_leaf, Vector3(g.size.x * 0.86, g.position.y * 0.62, 0.03), Vector3(g.get_center().x, g.position.y * 0.5, L.thick + 0.01), L.wood_dark)
	var knob := _wood(_leaf, Vector3.ONE * 0.09, Vector3(L.door.x - right * 0.45, g.position.y - 0.1, L.thick + 0.07), L.brass)
	knob.mesh = SharedMeshes.unit_sphere(12, 8)


func _build_glass() -> void:
	var g := L.glass
	_glow(_leaf, Vector3(g.size.x, g.size.y, 0.02), Vector3(g.get_center().x, g.get_center().y, 0.01), F.door_color)
	_leaf.add_child(_behind)
	_behind.position = Vector3(0.0, 0.0, 0.02)
	_behind.add_child(_shadow)
	var x := g.get_center().x - 0.1
	_glow(_shadow, Vector3(0.95, 1.2, 0.002), Vector3(x, g.position.y + 0.2, LAYER), L.shadow)
	_glow(_shadow, Vector3(0.62, 0.62, 0.002), Vector3(x, g.position.y + 1.05, LAYER), L.shadow)
	_glow(_shadow, Vector3(1.06, 0.13, 0.002), Vector3(x, g.position.y + 1.4, LAYER), L.shadow)
	_glow(_shadow, Vector3(0.6, 0.4, 0.002), Vector3(x, g.position.y + 1.6, LAYER), L.shadow)
	_shadow.add_child(_arm)
	_arm.position = Vector3(x + 0.4, g.position.y + 0.55, LAYER)
	_glow(_arm, Vector3(0.2, 0.7, 0.002), Vector3(0.18, 0.3, 0.0), L.shadow).rotation.z = -0.5
	_glow(_arm, Vector3(0.28, 0.28, 0.002), Vector3(0.36, 0.62, 0.0), L.shadow)
	_behind.add_child(_paper)
	_paper.position = Vector3(g.position.x, L.strip_at, LAYER * 2.0)
	_glow(_paper, Vector3(g.size.x, L.strip_high, 0.002), Vector3(g.size.x / 2.0, 0.0, 0.0), L.paper)
	for side: float in [-1.0, 1.0]:
		_glow(_paper, Vector3(g.size.x, 0.03, 0.002), Vector3(g.size.x / 2.0, side * L.strip_high / 2.0, 0.001), L.paper_edge)
	var words := Label3D.new()
	words.text = L.words
	words.font = WRITING
	words.font_size = 64
	words.pixel_size = 0.0052
	words.modulate = L.ink
	words.outline_size = 0
	words.shaded = false
	words.position = Vector3(g.size.x * 0.4, 0.0, LAYER)
	words.rotation.y = PI   # it is meant to be read from in there
	_paper.add_child(words)
	_behind.add_child(_wax)
	_wax.position = Vector3(g.end.x - L.wax * 0.95, L.strip_at, LAYER * 4.0)
	_disc(_wax, L.wax, A.wax_planner, 0.0)
	_disc(_wax, L.wax * 0.68, A.wax_planner_dark, LAYER)
	for part: Rect2 in [Rect2(-0.4, -0.32, 0.8, 0.08), Rect2(-0.32, -0.2, 0.1, 0.36), Rect2(-0.05, -0.2, 0.1, 0.36),
			Rect2(0.22, -0.2, 0.1, 0.36), Rect2(-0.4, 0.2, 0.8, 0.1), Rect2(-0.2, 0.32, 0.4, 0.08)]:
		_glow(_wax, Vector3(part.size.x, part.size.y, 0.05) * L.wax, Vector3(part.get_center().x, part.get_center().y, 0.0) * L.wax
				+ Vector3(0.0, 0.0, LAYER * 2.0), A.wax_planner_light)


func _build_window() -> void:
	var r := Rect2(L.window_at - L.window / 2.0, L.window)
	_frame(self, r, false)
	for side: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(r.get_center().x + side * r.size.x / 2.0, r.position.y, 0.08)
		add_child(hinge)
		var wide := r.size.x / 2.0
		_wood(hinge, Vector3(wide, r.size.y, 0.05), Vector3(-side * wide / 2.0, r.size.y / 2.0, 0.0), L.wood)
		for face: float in [-1.0, 1.0]:
			_glow(hinge, Vector3(wide * 0.74, r.size.y * 0.86, 0.01), Vector3(-side * wide / 2.0, r.size.y / 2.0, face * 0.03), L.window_glass)
		_shutters.append(hinge)


static func _wood(on: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	return InspectorLooks.box(on, size, at, color)


## The same in any light: it is lit from behind.
static func _glow(on: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	if not _flat.has(color):
		var made := StandardMaterial3D.new()
		made.albedo_color = color
		made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flat[color] = made
	var out := MeshInstance3D.new()
	out.add_to_group(&"no_toon")
	out.mesh = SharedMeshes.box(Vector3.ONE)
	out.material_override = _flat[color]
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.scale = size
	out.position = at
	on.add_child(out)
	return out


static func _disc(on: Node3D, wide: float, color: Color, up: float) -> void:
	var out := _glow(on, Vector3(wide, 0.01, wide), Vector3(0.0, 0.0, up), color)
	out.mesh = SharedMeshes.disc()
	out.rotation.x = PI / 2.0
