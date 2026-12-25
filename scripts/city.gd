class_name City
extends Node3D
## The city of the current stage, built from its map (CityPlan, made in the Map Lab:
## data/maps/<stage>/map.json): streets, buildings grouped into the units the player
## takes, trees, taxis to throw around, litter and pigeons, and the street graph
## residents walk (see people/population.gd). What lies beyond the map is surroundings.gd.

const GROUND_MARGIN := Vector2(8.0, 8.0)   # asphalt past the edge of the map

# Physics layers: 1 = world, 2 = citizens, 3 = props, 4 = critters (pigeons).
const TAXI_TRIES := 6   # spots looked at for each parked taxi
const LAYER_WORLD := 1
const LAYER_CITIZENS := 2
const LAYER_PROPS := 4
const LAYER_CRITTERS := 8

const S: CitySettings = preload("res://data/city.tres")
const L: LightingSettings = preload("res://data/lighting.tres")
const TaxiScript := preload("res://scripts/taxi.gd")
const LitterScript := preload("res://scripts/litter.gd")
const PigeonScript := preload("res://scripts/pigeon.gd")
const PROPS_SETTINGS := "res://data/city_props.tres"   # load() at run time: typed PropKind arrays

## Debug view: tint residents by their hidden belief.
var show_belief := false

var rng := RandomNumberGenerator.new()
var env: Environment
var sun: DirectionalLight3D
var half_size := Vector2.ZERO
## The stage's map.
var plan: CityPlan
## Every building's node, by CityPlan building index.
var building_nodes: Array[StaticBody3D] = []
var _sky_mat: ProceduralSkyMaterial
var _builder: PlanBuilder
var _addresses := {}   # building index -> its address, once asked for


func _ready() -> void:
	rng.seed = 3
	plan = CityPlan.load_file(StageProfile.now().map_path)
	if StageProfile.now().gift_house:
		StageProfile.now().gift_house.add_to(plan)
	if Carried.now():
		Carried.now().add_to(plan)
	half_size = plan.size / 2.0
	add_child(MeshBatches.new())
	_build_environment()
	_builder = PlanBuilder.new(self, plan, S)
	_build_ground()
	_builder.build(LAYER_WORLD, LAYER_PROPS)
	building_nodes = _builder.building_nodes
	_spawn_taxis()
	_spawn_litter()
	_spawn_pigeons()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B:
		show_belief = not show_belief


## The address of building `index`: a house number along the street its front is on.
func address_of(index: int) -> String:
	if plan.buildings[index].address != "":
		return plan.buildings[index].address
	if not _addresses.has(index):
		var building := building_nodes[index]
		var front := building.global_transform * Vector3(0.0, 0.0,
				-BuildingBox.size_of(building).z / 2.0)
		var spot := plan.on_road(Vector2(front.x, front.z))
		var number := 2 * floori(spot.along / S.house_number_metres) + (1 if spot.left else 2)
		_addresses[index] = "%d %s" % [number, S.street_names[spot.road % S.street_names.size()]]
	return _addresses[index]


# --- The street graph (used by citizens) ---

## Where walking node `n` stands, on the ground.
## The name of the district that is played.
func district_name() -> String:
	return plan.districts[plan.start_district].name


func node_position(n: int) -> Vector3:
	var p := plan.nodes[n]
	return Vector3(p.x, 0.0, p.y)


## The walking node nearest `p`.
func nearest_node(p: Vector3) -> int:
	return plan.nearest_node(Vector2(p.x, p.z))


## The one farthest from `p`: a long way home.
func farthest_node(p: Vector3) -> int:
	var best := 0
	for n in plan.nodes.size():
		if node_position(n).distance_squared_to(p) > node_position(best).distance_squared_to(p):
			best = n
	return best


## A node next to `n` along a street, other than `back` when there is a choice.
func random_neighbor(n: int, back := -1) -> int:
	var options := plan.neighbours[n]
	if options.is_empty():
		return n
	if options.size() == 1:
		return options[0]
	var pick := options[rng.randi_range(0, options.size() - 1)]
	while pick == back:
		pick = options[rng.randi_range(0, options.size() - 1)]
	return pick


## The nodes of the shortest walk along the streets from node `from` to node `to`, both
## included (fewest corners); just the two when the streets don't join them.
func route(from: int, to: int) -> PackedInt32Array:
	var came := PackedInt32Array()
	came.resize(plan.nodes.size())
	came.fill(-1)
	came[from] = from
	var todo := PackedInt32Array([from])
	var at := 0
	while at < todo.size() and came[to] < 0:
		var n := todo[at]
		at += 1
		for next in plan.neighbours[n]:
			if came[next] < 0:
				came[next] = n
				todo.append(next)
	if came[to] < 0:
		return PackedInt32Array([from, to])
	var out := PackedInt32Array([to])
	while out[out.size() - 1] != from:
		out.append(came[out[out.size() - 1]])
	out.reverse()
	return out


## Metres from node `from` along the streets to `goal`, a place beside one.
func way_length(from: int, goal: Vector3) -> float:
	var metres := 0.0
	var at := node_position(from)
	for n in route(from, nearest_node(goal)):
		metres += at.distance_to(node_position(n))
		at = node_position(n)
	return metres + at.distance_to(Vector3(goal.x, 0.0, goal.z))


func random_node() -> int:
	return rng.randi_range(0, plan.nodes.size() - 1)


# --- Construction ---

func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	_sky_mat = sky_mat
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = L.tonemap as Environment.ToneMapper
	env.tonemap_exposure = L.exposure
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-50), deg_to_rad(35), 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 500.0
	add_child(sun)
	set_daylight(1.0)


## 0 = night, 1 = full day.
func set_daylight(t: float) -> void:
	var horizon := L.night_sky_horizon.lerp(L.sky_horizon, t)
	_sky_mat.sky_top_color = L.night_sky_top.lerp(L.sky_top, t)
	_sky_mat.sky_horizon_color = horizon
	# Below the horizon the sky matches the fog, so the land melts into it with no edge.
	_sky_mat.ground_horizon_color = horizon
	_sky_mat.ground_bottom_color = horizon
	env.fog_light_color = horizon
	env.ambient_light_energy = lerpf(L.night_ambient_energy, L.ambient_energy, t)
	sun.light_energy = lerpf(L.night_sun_energy, L.sun_energy, t)
	sun.light_color = L.night_sun_color.lerp(L.sun_color, t)


func _build_ground() -> void:
	var size := Vector3((half_size.x + GROUND_MARGIN.x) * 2.0, 0.5, (half_size.y + GROUND_MARGIN.y) * 2.0)
	_make_box(size, Vector3(0, -0.25, 0), _mat(S.asphalt_color), true).set_meta("surface", &"asphalt")


## Taxis parked along the wider streets, nose along the street, on their side of it.
func _spawn_taxis() -> void:
	var taxi_kind := (load(PROPS_SETTINGS) as CityPropsSettings).taxi
	var wide: Array[CityPlan.Road] = []
	for road in plan.roads:
		if road.tier != &"street":
			wide.append(road)
	if wide.is_empty():
		wide = plan.roads
	var parked: Array[Vector2] = []
	for n in S.taxi_count * TAXI_TRIES:
		if parked.size() == S.taxi_count:
			break
		var road: CityPlan.Road = wide[rng.randi_range(0, wide.size() - 1)]
		var i := rng.randi_range(0, road.points.size() - 2)
		var a := road.points[i]
		var b := road.points[i + 1]
		var along := (b - a).normalized()
		var p := a.lerp(b, rng.randf()) + Vector2(-along.y, along.x) * S.taxi_lane * (1.0 if rng.randf() < 0.5 else -1.0)
		if parked.any(func(q: Vector2) -> bool: return q.distance_to(p) < S.taxi_apart):
			continue
		parked.append(p)
		var taxi: RigidBody3D = TaxiScript.new()
		taxi.collision_layer = LAYER_PROPS
		taxi.collision_mask = LAYER_WORLD | LAYER_PROPS
		taxi.build(taxi_kind)
		taxi.position = Vector3(p.x, 1.0, p.y)
		taxi.rotation.y = atan2(along.x, along.y)   # its nose is at +z
		add_child(taxi)


func _spawn_litter() -> void:
	var paper := _mat(Color(0.85, 0.84, 0.78))
	for n in S.litter_count:
		var sheet: RigidBody3D = LitterScript.new()
		sheet.collision_layer = LAYER_PROPS
		sheet.collision_mask = LAYER_WORLD | LAYER_PROPS
		sheet.build(paper)
		var corner := node_position(random_node())
		sheet.position = corner + Vector3(rng.randf_range(-3, 3), 0.4, rng.randf_range(-3, 3))
		sheet.rotation.y = rng.randf() * TAU
		add_child(sheet)


func _spawn_pigeons() -> void:
	var grey := _mat(Color(0.5, 0.52, 0.58))
	for f in S.pigeon_flocks:
		var center := node_position(random_node())
		for n in rng.randi_range(4, 7):
			var bird: Area3D = PigeonScript.new()
			bird.collision_layer = LAYER_CRITTERS
			bird.collision_mask = 0
			bird.city = self
			bird.build(grey)
			bird.position = center + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
			bird.rotation.y = rng.randf() * TAU
			add_child(bird)


func _make_box(size: Vector3, pos: Vector3, material: Material, collide: bool) -> Node3D:
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.material_override = material
	if not collide:
		mesh.position = pos
		add_child(mesh)
		return mesh
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.add_child(mesh)
	add_child(body)
	return body


func _mat(color: Color) -> StandardMaterial3D:
	return _builder.material(color)
