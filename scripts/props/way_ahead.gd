class_name WayAhead
extends Node3D
## Where whoever hangs from the hand will walk when it lets go: a Rep to the nearest house he can work on,
## the Fixer to the office he was sent to or is held over, or like the man from the cellar (Favour) to the nearest
## he can go to. Yellow dots lie on the
## streets from under his feet to its door; WayPapers says the rest. On the headquarters he stays.

signal changed

const S: UiSettings = preload("res://data/ui.tres")
const SIDES := 10

@export var city: City
@export var hand: GodHand
@export var population: Population
@export var districts: Districts
@export var favour: Favour

## Where he goes, or null.
var to: Node3D
## Every house he could go to.
var among: Array[Node3D] = []

var _dots := MultiMeshInstance3D.new()
var _from := Vector3.INF   # where they were laid from
var _timer := 0.0


func _ready() -> void:
	var dot := CylinderMesh.new()
	dot.top_radius = S.way_dot / 2.0
	dot.bottom_radius = S.way_dot / 2.0
	dot.height = 0.02
	dot.radial_segments = SIDES
	dot.rings = 1
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = S.way_color
	dot.material = paint
	_dots.multimesh = MultiMesh.new()
	_dots.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_dots.multimesh.mesh = dot
	_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dots.add_to_group(&"no_toon")
	add_child(_dots)
	hand.lifted.connect(func(_body: Node3D) -> void: _look())
	hand.released.connect(func(_body: Node3D, _speed: float) -> void: _look())
	favour.changed.connect(_look)
	set_process(false)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_look()


## The places on foot from `from` to the door of `house`, along the streets.
func path(from: Vector3, house: Node3D) -> PackedVector3Array:
	var door := BuildingBox.door_of(house)
	var out := PackedVector3Array([Vector3(from.x, 0.0, from.z)])
	for n in city.route(city.nearest_node(from), city.nearest_node(door)):
		out.append(city.node_position(n))
	out.append(Vector3(door.x, 0.0, door.z))
	return out


## Is it a Fixer who hangs there, or the man from the cellar.
func is_fixer() -> bool:
	var who := _held()
	return favour.state == Favour.State.CARRIED or who != null and who.rank == Resident.Rank.AGENT


func _look() -> void:
	_timer = S.refresh
	var who := _held()
	var goes := favour.state == Favour.State.CARRIED or who != null and (who.preaches() or who.rank == Resident.Rank.AGENT)
	set_process(goes)
	var foot := hand.over()   # what the finger is on, however he swings
	among = ([] as Array[Node3D]) if not goes else population.work_of(who) if who else favour.offices()
	var next: Node3D = null
	if goes and not _is_at_home(foot):
		next = population.bound_for(who, foot, among) if who else Population.nearest_of(foot, among)
	if next != to or next and foot.distance_to(_from) > S.way_apart:
		_lay(foot, next)
	if next != to:
		to = next
		changed.emit()


func _held() -> Resident:
	var body := hand.held as Citizen
	return body.resident if body else null


func _is_at_home(foot: Vector3) -> bool:
	return Population.nearest_of(foot, [districts.start_building()], S.way_home_reach) != null


func _lay(foot: Vector3, house: Node3D) -> void:
	_from = foot
	var grown := maxf(1.0, get_viewport().get_camera_3d().global_position.distance_to(foot) / S.way_near)
	var spots := PackedVector3Array()
	if house:
		var way := path(foot, house)
		var ahead := 0.0
		for i in way.size() - 1:
			var length := way[i].distance_to(way[i + 1])
			while ahead < length:
				spots.append(way[i].lerp(way[i + 1], ahead / length))
				ahead += S.way_apart * grown
			ahead -= length
	_dots.multimesh.instance_count = spots.size()
	for i in spots.size():
		_dots.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(grown, 1.0, grown)), spots[i] + Vector3.UP * S.way_lift))
