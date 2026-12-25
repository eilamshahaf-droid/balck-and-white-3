extends RefCounted
## Builds a building's look from Kenney's CC0 "Modular Buildings" kit
## (assets/models/kenney_modular): one facade module per floor and per bay on
## every outer wall, a shopfront ground floor and a flat roof, all merged into
## a single mesh so the camera fade and the fire can treat it like the old box.
## The models are used exactly as they come from the kit for now.

const KIT := "res://assets/models/kenney_modular/"
const MODULE_HEIGHT := 0.62
const BAY := 5.0              # target metres per module across a facade (floor ≈ 3.1 m)

const GROUND := ["building-door", "building-window-large-middle", "building-window-door-window", "building-window-awnings", "building-door-window"]
const UPPER := ["building-window", "building-windows", "building-window-sill", "building-windows-sills", "building-window-wide", "building-windows-round", "building-window-wide-sill"]
const GLASS := ["building-window-large-middle"]
const TOP := ["building-windows-high-top-square", "building-windows-high-top-round"]
const ROOF := "roof-flat-center"
const SEED := &"visual_seed"   # meta of a building whose walls no longer follow from where it stands: their seed
const SKINS := ["Textures/colormap.png", "Textures/variation-a.png", "Textures/variation-b.png"]

const GLASS_U := 0.72         # where the kit's colour map keeps the window glass
const PANE_GAP := 0.012       # a lit pane stands this far (module units) off the real one

# The kit's windows, in modules: one is this wide, alone or in a pair, whose middles are so far from the module's;
# and from where to where they go.
const ALONE := 0.3125
const PAIR := 0.3125
const WIDE := 0.75
const PAIR_AT := 0.21875
const LOW := 0.12
const HIGH := 0.5


class Pane:
	var at := Vector3.ZERO
	var size := Vector2.ONE


static var _meshes := {}
static var _skins := []


## A mesh that fills `size` (centred on the origin, like a BoxMesh of that size).
## Tall glass towers get large windows on every floor. The look has its own
## random seed so it never changes the city's layout.
static func build(size: Vector3, seed_value: int, glass: bool) -> MeshInstance3D:
	return build_part(size, seed_value, glass, 0, floors_of(size), true)


## How many floors a building of `size` shows.
static func floors_of(size: Vector3) -> int:
	return maxi(1, roundi(size.y / (BAY * MODULE_HEIGHT)))


## How far the roof that is drawn stands over the top of the building's box.
static func roof_over(size: Vector3) -> float:
	return _mesh(ROOF).get_aabb().end.y * size.x / maxi(1, roundi(size.x / BAY))


## The floors `from` up to (not with) `to` of the same mesh, in the same place, with or
## without the roof: the pieces a growing building is animated in (FloorGrowth).
static func build_part(size: Vector3, seed_value: int, glass: bool, from: int, to: int,
		roof: bool) -> MeshInstance3D:
	var look := _look(size, seed_value, glass)
	var cols := maxi(1, roundi(size.x / BAY))
	var rows := maxi(1, roundi(size.z / BAY))
	var floors := floors_of(size)
	var cell := Vector3(size.x / cols, size.y / floors / MODULE_HEIGHT, size.z / rows)
	var ground: String = look[0]
	var upper: String = look[1]
	var top: String = look[2]

	var st := SurfaceTool.new()
	var origin := -size / 2.0
	for f in range(from, to):
		var module := ground if f == 0 else (top if f == floors - 1 else upper)
		for at in _long_walls(size, f):
			st.append_from(_mesh(module), 0, at)
		for at in _end_walls(size, f):
			st.append_from(_mesh(upper if f > 0 else module), 0, at)
	if roof:
		for c in cols:
			for r in rows:
				var p := Vector3((c + 0.5) * size.x / cols, size.y, (r + 0.5) * size.z / rows)
				st.append_from(_mesh(ROOF), 0, _module_at(origin + p, 0.0, Vector3(cell.x, cell.x, cell.z)))

	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = _skin(look[3])
	return mesh


## Which of the SKINS such a building has.
static func skin_of(size: Vector3, seed_value: int, glass: bool) -> int:
	return _look(size, seed_value, glass)[3]


## What the seed picks for it: the modules of its ground floor, of those over it and of the top one, and its skin.
static func _look(size: Vector3, seed_value: int, glass: bool) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ground := _pick(GROUND, rng)
	var upper := _pick(GLASS if glass else UPPER, rng)
	var top := _pick(TOP, rng) if floors_of(size) > 3 and not glass else upper
	return [ground, upper, top, rng.randi_range(0, SKINS.size() - 1)]


## The glass alone of the windows on the floors `from` up to (not with) `to`, none of them
## the ground or top floor, a little in front of the real glass: one pane mesh and where
## each of them stands, floor after floor (`GrowthEffects` lights them).
static func panes(size: Vector3, seed_value: int, glass: bool, from: int, to: int) -> MultiMesh:
	var spots: Array[Transform3D] = []
	for f in range(from, to):
		spots.append_array(_long_walls(size, f))
		spots.append_array(_end_walls(size, f))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = _glass_of(_look(size, seed_value, glass)[1])
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
	return many


## The windows of floor `f` on the wall to the street (-z), from -x to x: the middle of the lower edge of each on
## the wall, and how wide and high it is.
static func windows(size: Vector3, seed_value: int, glass: bool, f: int) -> Array[Pane]:
	var look := _look(size, seed_value, glass)
	var floors := floors_of(size)
	var module: String = look[2] if f == floors - 1 else look[1]
	var is_pair := module.begins_with("building-windows")
	var low := 0.0 if module.contains("large") or module.contains("high") else LOW
	var wide := PAIR if is_pair else ALONE
	if module.contains("wide"):
		wide = WIDE
	elif module.contains("large"):
		wide = 1.0
	var bay := size.x / maxi(1, roundi(size.x / BAY))
	var high := size.y / floors / MODULE_HEIGHT
	var out: Array[Pane] = []
	for c in roundi(size.x / bay):
		for side: float in ([-1.0, 1.0] if is_pair else [0.0]):
			var one := Pane.new()
			one.at = Vector3((c + 0.5 + side * PAIR_AT) * bay - size.x / 2.0, (f * MODULE_HEIGHT + low) * high - size.y / 2.0, -size.z / 2.0)
			one.size = Vector2(wide * bay, (HIGH - low) * high)
			out.append(one)
	return out


static func _glass_of(module: String) -> ArrayMesh:
	var arrays := _mesh(module).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var out := PackedVector3Array()
	for i in range(0, corners.size(), 3):
		if absf(uvs[corners[i]].x - GLASS_U) > 0.02:
			continue
		for k in 3:
			out.append(points[corners[i + k]] + normals[corners[i + k]] * PANE_GAP)
	var made := []
	made.resize(Mesh.ARRAY_MAX)
	made[Mesh.ARRAY_VERTEX] = out
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made)
	return mesh


## Where the wall modules of floor `f` stand along the two long walls (facing the
## streets, +z and -z).
static func _long_walls(size: Vector3, f: int) -> Array[Transform3D]:
	var cols := maxi(1, roundi(size.x / BAY))
	var rows := maxi(1, roundi(size.z / BAY))
	var cell := Vector3(size.x / cols, size.y / floors_of(size) / MODULE_HEIGHT, size.z / rows)
	var y := f * MODULE_HEIGHT * cell.y - size.y / 2.0
	var spots: Array[Transform3D] = []
	for c in cols:
		var x := (c + 0.5) * cell.x - size.x / 2.0
		spots.append(_module_at(Vector3(x, y, 0.5 * cell.z - size.z / 2.0), PI, cell))   # the street is at -z
		if rows > 1:
			spots.append(_module_at(Vector3(x, y, size.z / 2.0 - 0.5 * cell.z), 0.0, cell))
	return spots


## The same for the short ends (+x, -x), whose corner cubes the long walls already have.
static func _end_walls(size: Vector3, f: int) -> Array[Transform3D]:
	var cols := maxi(1, roundi(size.x / BAY))
	var rows := maxi(1, roundi(size.z / BAY))
	var cell := Vector3(size.z / rows, size.y / floors_of(size) / MODULE_HEIGHT, size.x / cols)
	var y := f * MODULE_HEIGHT * cell.y - size.y / 2.0
	var spots: Array[Transform3D] = []
	for r in range(1, rows - 1):
		var z := (r + 0.5) * cell.x - size.z / 2.0
		spots.append(_module_at(Vector3(size.x / 2.0 - 0.5 * cell.z, y, z), PI / 2.0, cell))
		spots.append(_module_at(Vector3(0.5 * cell.z - size.x / 2.0, y, z), -PI / 2.0, cell))
	return spots


static func _module_at(at: Vector3, yaw: float, scale: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(scale), at)


static func _mesh(module: String) -> Mesh:
	if not _meshes.has(module):
		var scene: Node = load(KIT + module + ".glb").instantiate()
		var m: MeshInstance3D = scene.find_children("*", "MeshInstance3D")[0]
		_meshes[module] = m.mesh
		scene.free()
	return _meshes[module]


static func _skin(i: int) -> StandardMaterial3D:
	if _skins.is_empty():
		var base: StandardMaterial3D = _mesh(ROOF).surface_get_material(0)
		for path in SKINS:
			var m: StandardMaterial3D = base.duplicate()
			m.albedo_texture = load(KIT + path)
			m.albedo_color = Color(0.82, 0.8, 0.8)  # the kit is bright; tone it to the city light
			m.roughness = 0.9
			_skins.append(m)
	return _skins[i]


static func _pick(list: Array, rng: RandomNumberGenerator) -> String:
	return list[rng.randi_range(0, list.size() - 1)]
