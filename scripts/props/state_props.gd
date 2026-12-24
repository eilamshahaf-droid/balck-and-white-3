class_name StateProps
extends Node3D
## Shows who holds every building, with Meshy props on top of the building
## (never in place of it), changed live as the building changes hands:
## - yours: the cult's purple banner down the front and its flag on the roof;
## - everybody's: a few flower boxes, more in rich districts; laundry lines in poor ones.
## Each kind is a MultiMesh per chunk of town that is rewritten when one of
## its buildings changes, which happens a few times a minute at most.

const SETTINGS_PATH := "res://data/city_props.tres"

## The props already on the city: their window grid, and which windows have an
## air conditioner (no flower box goes there).
@export var city_props: CityProps
## Who holds each building; its signals redress a building.
@export var districts: Districts
## New floors change a building's look.
@export var decrees: Decrees

var _s: CityPropsSettings
var _pools := {}      # [PropKind, Vector2i chunk] -> Pool
var _dressed := {}    # building (Node3D) -> Array[Pool] it has props in
var _bare := {}       # buildings the camera looks through (used as a set)
var _rolled: Dictionary[Node3D, float] = {}   # building -> how far the banner on its front is up


## One kind of prop in one chunk of town.
class Pool:
	var kind: PropKind
	var multimesh := MultiMesh.new()
	var by_building := {}   # building (Node3D) -> Array[Transform3D]


func _ready() -> void:
	_s = load(SETTINGS_PATH)
	await city_props.dressed
	districts.building_changed.connect(_on_building_changed)
	city_props.rig.glass.seen_through.connect(_on_seen_through)
	city_props.covered.connect(refresh)
	districts.house_moved.connect(func(index: int) -> void: refresh(districts.buildings[index]))
	if decrees:
		decrees.roof_moved.connect(_on_roof_moved)
	var touched := {}
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Node3D
		building.tree_exiting.connect(_on_building_gone.bind(building))
		_dress(building, touched)
	_redraw(touched)


## Takes `building`'s props off and puts on the ones for how it is now.
func refresh(building: Node3D) -> void:
	var touched := {}
	_dress(building, touched)
	_redraw(touched)


func _on_building_changed(index: int, _yours: bool) -> void:
	var building := districts.buildings[index]
	if building:
		refresh(building)


## A building the camera looks through is bare meanwhile.
func _on_seen_through(building: Node3D, on: bool) -> void:
	if on:
		_bare[building] = true
	else:
		_bare.erase(building)
	refresh(building)


## The flag and the banner under the roof ride up with it while new floors push it; once
## it is there, the new windows get their props too.
func _on_roof_moved(building: Node3D, drop: float) -> void:
	if is_zero_approx(drop):
		refresh(building)
		return
	if not districts.wears_yours(districts.index_of(building)):
		return
	var touched := {}
	for kind: PropKind in [_s.flag, _s.banner]:
		for pool: Pool in _dressed.get(building, []):
			if pool.kind == kind:
				pool.by_building[building] = []
				touched[pool] = true
	var size := BuildingBox.size_of(building)
	_banner(building, size, touched, drop)
	_flag(building, size, touched, drop)
	_redraw(touched)


func _on_building_gone(building: Node3D) -> void:
	var touched := {}
	_undress(building, touched)
	_redraw(touched)


# --- Choosing the props ---

func _dress(building: Node3D, touched: Dictionary) -> void:
	_undress(building, touched)
	if _bare.has(building) or districts.is_gift(districts.index_of(building)):
		return
	var size := BuildingBox.size_of(building)
	var wealth := districts.wealth_at(building.global_position)
	# The same building always draws the same windows.
	var rng := RandomNumberGenerator.new()
	rng.seed = building.get_instance_id()
	if wealth < _s.poor_wealth:
		_on_windows(building, size, _s.laundry, _s.laundry_chance, rng, _s.laundry_height, touched)
	else:
		_on_windows(building, size, _s.flower_box, _s.flower_chance * wealth, rng, _s.sill_height,
				touched)
	if districts.wears_yours(districts.index_of(building)):
		_banner(building, size, touched)
		_flag(building, size, touched)


## `kind` under `chance` of the windows above the ground floor that have no air
## conditioner, `height` metres above each floor.
func _on_windows(building: Node3D, size: Vector3, kind: PropKind, chance: float,
		rng: RandomNumberGenerator, height: float, touched: Dictionary) -> void:
	if size.y > _s.facade_max_height or city_props.is_stripped(building):
		return
	var grid := CityProps.facade_grid(size)
	var units := city_props.ac_slots(building)
	var wall := PropModel.of(kind).against_wall()
	for side: float in [-1.0, 1.0]:
		for f in range(1, grid.y):
			for c in grid.x:
				if rng.randf() >= chance or CityProps.slot_key(side, f, c) in units:
					continue
				var frame := CityProps.window_frame(building, size, side, f, c, height)
				if not city_props.is_covered(building, frame.origin):
					_add(building, kind, frame * wall, touched)


## The banner on the front of `building` rolls up, by `share`, or down again.
func roll_up(building: Node3D, share: float) -> void:
	if share > 0.0:
		_rolled[building] = share
	else:
		_rolled.erase(building)
	if districts.wears_yours(districts.index_of(building)):
		_on_roof_moved(building, 0.001)


func _banner(building: Node3D, size: Vector3, touched: Dictionary, drop := 0.0) -> void:
	# On the line between the first two bays, where no window prop or facade
	# stripe sits; down from just under the roof.
	var model := PropModel.of(_s.banner)
	var grid := CityProps.facade_grid(size)
	var x := -size.x / 2.0 + size.x / grid.x if grid.x > 1 else 0.0
	var top := size.y / 2.0 - drop - _s.banner_drop - model.size.y
	for side: float in [-1.0, 1.0]:
		var facing := Basis(Vector3.UP, 0.0 if side > 0.0 else PI)
		var left: float = 1.0 - _rolled.get(building, 0.0) if side < 0.0 else 1.0
		if left < 0.05:
			continue
		var at := Transform3D(facing.scaled(Vector3(1.0, left, 1.0)), Vector3(x, top + model.size.y * (1.0 - left), side * size.z / 2.0))
		_add(building, _s.banner, building.global_transform * at * model.against_wall(), touched)


func _flag(building: Node3D, size: Vector3, touched: Dictionary, drop := 0.0) -> void:
	# In a corner of the roof, clear of a penthouse and a rooftop use sign.
	var model := PropModel.of(_s.flag)
	var inset := _s.roof_margin + model.size.x / 2.0
	var corner := Vector3(size.x / 2.0 - inset, size.y / 2.0 - drop, -size.z / 2.0 + inset)
	_add(building, _s.flag, building.global_transform.translated_local(corner) * model.offset, touched)


# --- Drawing ---

func _add(building: Node3D, kind: PropKind, place: Transform3D, touched: Dictionary) -> void:
	var o := place.origin
	var key := [kind, Vector2i(floori(o.x / _s.chunk_size), floori(o.z / _s.chunk_size))]
	var pool: Pool = _pools.get(key)
	if pool == null:
		pool = _new_pool(kind)
		_pools[key] = pool
	if not pool.by_building.has(building):
		pool.by_building[building] = []
		if not _dressed.has(building):
			_dressed[building] = []
		(_dressed[building] as Array).append(pool)
	(pool.by_building[building] as Array).append(place)
	touched[pool] = true


func _undress(building: Node3D, touched: Dictionary) -> void:
	for pool: Pool in _dressed.get(building, []):
		pool.by_building.erase(building)
		touched[pool] = true
	_dressed.erase(building)


func _new_pool(kind: PropKind) -> Pool:
	var pool := Pool.new()
	pool.kind = kind
	pool.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	pool.multimesh.mesh = PropModel.of(kind).mesh
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = pool.multimesh
	mmi.material_override = PropModel.of(kind).material
	mmi.visibility_range_end = _s.visible_distance
	add_child(mmi)
	return pool


func _redraw(touched: Dictionary) -> void:
	for pool: Pool in touched:
		var mm := pool.multimesh
		var count := 0
		for transforms: Array in pool.by_building.values():
			count += transforms.size()
		if count > mm.instance_count:
			mm.instance_count = maxi(count, mm.instance_count * 2)   # clears the old ones
		mm.visible_instance_count = count
		var i := 0
		for transforms: Array in pool.by_building.values():
			for t: Transform3D in transforms:
				mm.set_instance_transform(i, t)
				i += 1
