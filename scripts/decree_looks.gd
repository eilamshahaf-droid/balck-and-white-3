extends RefCounted
## What the decrees do to a building's body and look: new floors, and a roof sign for
## a shop. Placeholder boxes and labels built in code, so real models can replace them
## here alone.
## Every look is rebuilt from the building's decree metas (see decrees.gd).

const BuildingVisual := preload("res://scripts/building_visual.gd")

const FLOOR_HEIGHT := BuildingVisual.BAY * BuildingVisual.MODULE_HEIGHT
const DECOR := &"decree_decor"   # on the roof, so FloorGrowth lifts it with the roof

const GROWTH := &"FloorGrowth"
const GOLD := Color(1.0, 0.8, 0.3)
const LABEL_PIXEL := 0.02   # metres per label pixel

static var _materials := {}


## Grow `building` by `floors` floors, feet still on the street. The box is the new size
## at once; the new floors push up out of the old roof on screen (FloorGrowth, returned
## before it starts). A growth still going on that building ends there and then.
static func grow(building: Node3D, floors: int) -> FloorGrowth:
	var old := _raise(building, floors)
	var size := BuildingBox.size_of(building)
	var growth := FloorGrowth.new()
	growth.name = GROWTH
	growth.setup(size, old.y, building.get_meta(BuildingVisual.SEED), _is_glass(building), _visual(building))
	building.add_child(growth)
	return growth


## Grow `building` with nothing to see (a saved city is put back).
static func raise(building: Node3D, floors: int) -> void:
	_raise(building, floors)


## Makes the box, the mesh and the decrees' looks `floors` taller; returns the old size.
static func _raise(building: Node3D, floors: int) -> Vector3:
	var running := building.get_node_or_null(NodePath(GROWTH)) as FloorGrowth
	if running:
		running.finish()
		running.free()   # not queued: the next one takes its name
	if not building.has_meta(BuildingVisual.SEED):
		building.set_meta(BuildingVisual.SEED, hash(building.position))  # the city's own seed, before the move
	var old := BuildingBox.size_of(building)
	var size := old + Vector3.UP * floors * FLOOR_HEIGHT
	_shape(building).size = size
	building.position.y += (size.y - old.y) / 2.0
	_rebuild_visual(building, size)
	redecorate(building)
	return old


## Its shop sign goes for a while, or comes back.
static func show_signs(building: Node3D, on: bool) -> void:
	for child in building.get_children():
		if child.is_in_group(DECOR):
			(child as Node3D).visible = on


## Rebuild every decree's look on `building` from its metas.
static func redecorate(building: Node3D) -> void:
	for child in building.get_children():
		if child.is_in_group(DECOR):
			child.free()
	var size := BuildingBox.size_of(building)
	var foot := -size.y / 2.0
	for side: float in [1.0, -1.0]:
		var yaw := 0.0 if side > 0.0 else PI
		var use: String = building.get_meta(&"decree_use", "")
		if use != "":
			# A rooftop sign, so the god can read it from up high.
			var name := use.to_upper()
			var fit := clampi(roundi(size.x * 0.9 / (name.length() * 0.6 * LABEL_PIXEL)), 40, 160)
			_label(building, name, Vector3(0, -foot + 3.0, size.z * 0.4 + side * 0.2), yaw, fit, GOLD)
	if building.get_meta(&"decree_use", "") != "":
		_box(building, Vector3(size.x * 0.9, 4.0, 0.3), Vector3(0, -foot + 3.0, size.z * 0.4), _mat(Color(0.2, 0.15, 0.25), false))


static func _rebuild_visual(building: Node3D, size: Vector3) -> void:
	var old := _visual(building)
	if old:
		old.free()
	building.add_child(BuildingVisual.build(size, building.get_meta(BuildingVisual.SEED), _is_glass(building)))


## The building's own mesh (not a decree's sign).
static func _visual(building: Node3D) -> MeshInstance3D:
	for child in building.get_children():
		if child is MeshInstance3D and not child.is_in_group(DECOR):
			return child
	return null


static func _is_glass(building: Node3D) -> bool:
	return building.get_meta(&"surface", &"concrete") == &"glass"


static func _shape(building: Node3D) -> BoxShape3D:
	for child in building.get_children():
		if child is CollisionShape3D and child.shape is BoxShape3D:
			return child.shape
	return null


static func _box(building: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	mesh.add_to_group(DECOR)
	building.add_child(mesh)


static func _label(building: Node3D, text: String, pos: Vector3, yaw: float, font_size: int, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = LABEL_PIXEL
	label.modulate = color
	label.outline_size = 12
	label.outline_modulate = Color(0.1, 0.07, 0.05)
	label.position = pos
	label.rotation.y = yaw
	label.double_sided = false
	label.add_to_group(DECOR)
	building.add_child(label)


static func _mat(color: Color, glow: bool) -> StandardMaterial3D:
	var key := [color, glow]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		if glow:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = 0.8
		_materials[key] = m
	return _materials[key]
