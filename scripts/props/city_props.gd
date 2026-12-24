class_name CityProps
extends Node3D
## Dresses the city once it is built, with the Meshy models in
## assets/models/meshy/: air conditioners under windows, water tanks and
## cooling units on roofs (both drawn as MultiMeshes, a chunk of town each),
## and trash cans, bags, hydrants and benches on the sidewalks that the hand
## can pick up; the poor districts get dumpsters and heaps of bags instead. Roof
## props follow a building that grows new floors.
## StateProps (state_props.gd) adds the props that show who holds a building.

## Every prop is placed (StateProps waits for the window units).
signal dressed
## What hangs on `building` where paper covers it changed (`cover`).
signal covered(building: Node3D)

const SETTINGS_PATH := "res://data/city_props.tres"
const DecreeLooks := preload("res://scripts/decree_looks.gd")
const BuildingVisual := preload("res://scripts/building_visual.gd")
const LAYER_WORLD := 1
const LAYER_PROPS := 4
const BLOCKER_CELL := 4.0      # metres per cell of the door-and-tree lookup
const DOOR_CLEARANCE := 1.6    # keep the doorway free
const TREE_CLEARANCE := 0.9    # trunk radius plus a little air
const HIDDEN := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

## The city to dress. Props are placed when it is ready.
@export var city: Node3D
## Decrees reshape buildings; roof props follow.
@export var decrees: Decrees
## Says how poor each district is, for the sidewalks.
@export var districts: Districts
## It looks through buildings.
@export var rig: GodCamera

var _s: CityPropsSettings
var _rng := RandomNumberGenerator.new()
var _placements: Array[Placement] = []
var _roofs := {}        # building (Node3D) -> Array[Placement] on its roof
var _on_building := {}  # building (Node3D) -> Array[Placement] on its facades and roof
var _stood := {}       # building (Node3D) -> Transform3D, the world as it was seen from there when it was dressed
var _stripped := {}    # buildings whose windows are the player's own (used as a set)
var _papered := {}     # building (Node3D) -> Vector2, from and to what height paper covers it
var _ac_slots := {}     # building (Node3D) -> PackedInt32Array of slot_key()s with a unit
var _blockers := {}     # Vector2i cell -> PackedVector4Array (x, y, z, clearance)
var _walls: Array[Transform3D] = []   # the world as each building sees it
var _halves: Array[Vector2] = []      # half of each building's width and depth


## One facade or roof prop: where it goes and, once drawn, where it lives.
class Placement:
	var building: Node3D
	var kind: PropKind
	var transform: Transform3D
	var on_facade: bool
	var local := Transform3D()   # roof props: relative to the roof's centre
	var turn := 0.0              # roof props: how they are turned
	var room := Vector2.ZERO     # and how far from the centre they can stand
	var multimesh: MultiMesh
	var index := -1


func _ready() -> void:
	_s = load(SETTINGS_PATH)
	_rng.seed = 11
	if decrees:
		decrees.roof_moved.connect(_on_roof_moved)
	await city.ready
	_dress()
	rig.seen_through.connect(_on_seen_through)
	districts.house_moved.connect(_on_house_moved)


func _dress() -> void:
	_collect_blockers()
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Node3D
		var size := BuildingBox.size_of(building)
		_dress_facades(building, size)
		_dress_roof(building, size)
		_line_sidewalk(building, size)
		building.tree_exiting.connect(_on_building_gone.bind(building))
	_draw_placements()
	for building: Node3D in _papered:
		_hang(building)
	districts.building_changed.connect(func(index: int, _yours: bool) -> void: _make_room(index))
	districts.house_asked.connect(_make_room)
	if districts.buildings.is_empty():
		await districts.layout_ready
	for building in districts.planned_buildings():
		_make_room(districts.index_of(building))
	dressed.emit()


## The window grid of a facade (columns, floors): the same as building_visual.gd's,
## so props sit at real windows.
static func facade_grid(size: Vector3) -> Vector2i:
	return Vector2i(maxi(1, roundi(size.x / BuildingVisual.BAY)),
			maxi(1, roundi(size.y / DecreeLooks.FLOOR_HEIGHT)))


## One number per window: `side` is -1 or 1 (the -Z or +Z face).
static func slot_key(side: float, floor_index: int, column: int) -> int:
	return (floor_index * 256 + column) * 2 + (1 if side > 0.0 else 0)


## A frame on the wall at window (`floor_index`, `column`) of the `side` face (-1: the
## street's),
## `height` metres above that floor, facing out along +Z.
static func window_frame(building: Node3D, size: Vector3, side: float, floor_index: int,
		column: int, height: float) -> Transform3D:
	var grid := facade_grid(size)
	var x := -size.x / 2.0 + (column + 0.5) * size.x / grid.x
	var y := -size.y / 2.0 + floor_index * size.y / grid.y + height
	var facing := Basis(Vector3.UP, 0.0 if side > 0.0 else PI)
	return building.global_transform * Transform3D(facing, Vector3(x, y, side * size.z / 2.0))


## Paper goes round `building` between the heights `from` and `to` over the street (none when they are
## the same), and nothing hangs on the wall there.
func cover(building: Node3D, from: float, to: float) -> void:
	if from < to:
		_papered[building] = Vector2(from, to)
	else:
		_papered.erase(building)
	_hang(building)
	covered.emit(building)


## Nothing of the city's hangs under the windows of `building` any more, or again.
func strip(building: Node3D, on: bool) -> void:
	if on == is_stripped(building):
		return
	if on:
		_stripped[building] = true
	else:
		_stripped.erase(building)
	_hang(building)
	covered.emit(building)


func is_stripped(building: Node3D) -> bool:
	return _stripped.has(building)


## Is there paper on `building` where something `at` would hang.
func is_covered(building: Node3D, at: Vector3) -> bool:
	var paper: Vector2 = _papered.get(building, Vector2.ZERO)
	return at.y > paper.x - _s.paper_clear and at.y < paper.y + _s.paper_clear if paper.y > 0.0 else false


## The windows of `building` that have an air conditioner under them (slot_key()s).
func ac_slots(building: Node3D) -> PackedInt32Array:
	return _ac_slots.get(building, PackedInt32Array())


# --- Facades ---

func _dress_facades(building: Node3D, size: Vector3) -> void:
	if size.y > _s.facade_max_height or _s.facade_kinds.is_empty():
		return
	_stood[building] = building.global_transform.affine_inverse()
	var grid := facade_grid(size)
	var taken := PackedInt32Array()
	for side: float in [-1.0, 1.0]:
		for f in range(1, grid.y):   # the ground floor is shopfronts
			for c in grid.x:
				if _rng.randf() >= _s.facade_chance:
					continue
				var kind := _pick(_s.facade_kinds)
				var p := Placement.new()
				p.building = building
				p.kind = kind
				p.on_facade = true
				p.transform = window_frame(building, size, side, f, c, _s.sill_height) \
						* PropModel.of(kind).against_wall()
				_placements.append(p)
				taken.append(slot_key(side, f, c))
	_ac_slots[building] = taken


# --- Roofs ---

func _dress_roof(building: Node3D, size: Vector3) -> void:
	if _s.roof_kinds.is_empty() or _rng.randf() >= _s.roof_chance:
		return
	var free := Vector2(size.x, size.z) - Vector2.ONE * _s.roof_margin * 2.0
	var kind := _pick(_s.roof_kinds)
	var model := PropModel.of(kind)
	var turn := _rng.randi_range(0, 3) * PI / 2.0
	var footprint := Vector2(model.size.x, model.size.z)
	if is_equal_approx(fmod(turn, PI), PI / 2.0):
		footprint = Vector2(footprint.y, footprint.x)
	if footprint.x > free.x or footprint.y > free.y:
		return
	var room := (free - footprint) / 2.0
	var spot := Vector3(_rng.randf_range(-room.x, room.x), 0.0, _rng.randf_range(-room.y, room.y))
	var p := Placement.new()
	p.building = building
	p.kind = kind
	p.turn = turn
	p.room = room
	p.local = Transform3D(Basis(Vector3.UP, turn), spot) * model.offset
	p.transform = _roof_frame(building, size) * p.local
	_placements.append(p)
	_roofs[building] = [p]


## A house of yours has its number on the roof: what stands there goes to the back corner
## across from the flag.
func _make_room(index: int) -> void:
	var building := districts.buildings[index]
	for p: Placement in _roofs.get(building, []):
		var corner := p.room + Vector2.ONE * (_s.roof_margin - _s.roof_corner)
		p.local = Transform3D(Basis(Vector3.UP, p.turn), Vector3(-corner.x, 0.0, corner.y)) \
				* PropModel.of(p.kind).offset
		p.multimesh.set_instance_transform(p.index, _roof_frame(building, BuildingBox.size_of(building)) * p.local)


func _roof_frame(building: Node3D, size: Vector3) -> Transform3D:
	return building.global_transform.translated_local(Vector3.UP * size.y / 2.0)


## Roof props ride up with the roof while new floors push it.
func _on_roof_moved(building: Node3D, drop: float) -> void:
	if not _roofs.has(building):
		return
	var frame := _roof_frame(building, BuildingBox.size_of(building)).translated(Vector3.DOWN * drop)
	for p: Placement in _roofs[building]:
		p.multimesh.set_instance_transform(p.index, frame * p.local)


## A building the camera looks through is bare meanwhile.
func _on_seen_through(building: Node3D, on: bool) -> void:
	_hang(building, on)


## What hangs on a house goes with it while it is carried.
func _on_house_moved(index: int) -> void:
	var building := districts.buildings[index]
	for p: Placement in _on_building.get(building, []):
		if p.on_facade and not is_stripped(building):
			p.multimesh.set_instance_transform(p.index, building.global_transform * _stood[building] * p.transform)
	_on_roof_moved(building, 0.0)


## Put everything on `building` where it belongs, or with `bare` nowhere.
func _hang(building: Node3D, bare := false) -> void:
	for p: Placement in _on_building.get(building, []):
		var gone := bare or p.on_facade and (is_stripped(building) or is_covered(building, p.transform.origin))
		p.multimesh.set_instance_transform(p.index, HIDDEN if gone else p.transform)
	if not bare:
		_on_roof_moved(building, 0.0)


func _on_building_gone(building: Node3D) -> void:
	for p: Placement in _on_building.get(building, []):
		p.multimesh.set_instance_transform(p.index, HIDDEN)
	_on_building.erase(building)
	_roofs.erase(building)
	_ac_slots.erase(building)


# --- Sidewalks ---

func _line_sidewalk(building: Node3D, size: Vector3) -> void:
	var frame := building.global_transform.translated_local(Vector3.DOWN * size.y / 2.0)
	var poor := districts and districts.wealth_at(frame.origin) < _s.poor_wealth
	var kinds := _s.poor_street_kinds if poor else _s.street_kinds
	var spacing := _s.poor_street_spacing if poor else _s.street_spacing
	if kinds.is_empty():
		return
	var spawned: Array[StreetProp] = []
	for side: float in [-1.0, 1.0]:
		var x := -size.x / 2.0 + _rng.randf_range(0.5, spacing.x)
		while x < size.x / 2.0 - 1.0:
			var kind := _pick(kinds)
			var model := PropModel.of(kind)
			for n in _rng.randi_range(kind.cluster.x, kind.cluster.y):
				var out := side * (size.z / 2.0 + _s.wall_gap + model.size.z / 2.0)
				# Facing away from the wall, a little crooked, the way things get left.
				var turn := (0.0 if side > 0.0 else PI) + _rng.randf_range(-0.25, 0.25)
				var place := frame * Transform3D(Basis(Vector3.UP, turn),
						Vector3(x + model.size.x / 2.0, model.size.y / 2.0, out))
				if _is_clear(place, model.size):
					spawned.append(_spawn(kind, place))
				x += model.size.x + 0.15
			x += _rng.randf_range(spacing.x, spacing.y)
	# The next building's things keep off these, at a corner or across a narrow yard.
	for prop in spawned:
		_add_blocker(prop.global_position, prop.half_width())


func _spawn(kind: PropKind, place: Transform3D) -> StreetProp:
	var prop := StreetProp.new()
	prop.build(kind, _s, LAYER_PROPS, LAYER_WORLD | LAYER_PROPS)
	prop.transform = place
	add_child(prop)
	prop.sleeping = true
	return prop


func _collect_blockers() -> void:
	for building: Node3D in get_tree().get_nodes_in_group("buildings"):
		var size := BuildingBox.size_of(building)
		_walls.append(building.global_transform.affine_inverse())
		_halves.append(Vector2(size.x, size.z) / 2.0)
	for door: Node3D in get_tree().get_nodes_in_group("doors"):
		_add_blocker(door.global_position, DOOR_CLEARANCE)
	for node in get_tree().get_nodes_in_group("wind_reactive"):
		if node is SwayingTree:
			_add_blocker((node as Node3D).global_position, TREE_CLEARANCE)


func _add_blocker(p: Vector3, clearance: float) -> void:
	var cell := Vector2i(floori(p.x / BLOCKER_CELL), floori(p.z / BLOCKER_CELL))
	if not _blockers.has(cell):
		_blockers[cell] = PackedVector4Array()
	(_blockers[cell] as PackedVector4Array).append(Vector4(p.x, p.y, p.z, clearance))


## Whether something of `size` can stand at `place`: no door, tree, other prop or
## building there.
func _is_clear(place: Transform3D, size: Vector3) -> bool:
	var p := place.origin
	var half_width := size.x / 2.0
	var cell := Vector2i(floori(p.x / BLOCKER_CELL), floori(p.z / BLOCKER_CELL))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for b: Vector4 in _blockers.get(cell + Vector2i(dx, dz), PackedVector4Array()):
				if Vector2(b.x - p.x, b.z - p.z).length() < b.w + half_width:
					return false
	var ends: Array[Vector3] = [place * Vector3(-half_width, 0.0, 0.0),
			place * Vector3(half_width, 0.0, 0.0)]
	for i in _walls.size():
		for end in ends:
			var inside := (_walls[i] * end).abs()
			if inside.x < _halves[i].x + size.z / 2.0 and inside.z < _halves[i].y + size.z / 2.0:
				return false
	return true


# --- Drawing ---

## One MultiMesh per kind and chunk of town, so whole chunks off screen are skipped.
func _draw_placements() -> void:
	var groups := {}   # [kind, chunk] -> Array[Placement]
	for p in _placements:
		var o := p.transform.origin
		var key := [p.kind, Vector2i(floori(o.x / _s.chunk_size), floori(o.z / _s.chunk_size))]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(p)
	for key: Array in groups:
		var members: Array = groups[key]
		var kind: PropKind = key[0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = PropModel.of(kind).mesh
		mm.instance_count = members.size()
		for i in members.size():
			var p: Placement = members[i]
			mm.set_instance_transform(i, p.transform)
			p.multimesh = mm
			p.index = i
			if not _on_building.has(p.building):
				_on_building[p.building] = []
			(_on_building[p.building] as Array).append(p)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = PropModel.of(kind).material
		mmi.visibility_range_end = _s.visible_distance
		# Small units under windows: their shadows would be a few pixels, not worth a pass.
		if (members[0] as Placement).on_facade:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	_placements.clear()


func _pick(kinds: Array[PropKind]) -> PropKind:
	var total := 0.0
	for k in kinds:
		total += k.weight
	var roll := _rng.randf() * total
	for k in kinds:
		roll -= k.weight
		if roll <= 0.0:
			return k
	return kinds[kinds.size() - 1]
