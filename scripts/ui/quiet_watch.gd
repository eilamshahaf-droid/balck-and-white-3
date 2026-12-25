class_name QuietWatch
extends Node
## Sees that nothing has happened for a while: nothing bought, drawn, won or thrown, and nobody
## about to sign. Then the Secretary raises a hand (PeopleMarks writes "ask me" under them), and
## touched they say what the slip does, in full (MissionCard). Where the player wouldn't see that
## they go to the headquarters' door first.

const S: UiSettings = preload("res://data/ui.tres")

@export var population: Population
@export var economy: Economy
@export var treasury: Treasury
@export var pencil: Pencil
@export var pull: Pull
@export var breaches: Breaches
@export var inspectors: Inspectors
@export var districts: Districts
@export var bars: TakeoverBars
@export var frame: DeskFrame
@export var camera: GodCamera

var _quiet := 0.0
var _waits := 0.0      # seconds until they may ask again
var _asks_for := 0.0   # seconds the hand stays up
var _comes := 0.0      # seconds they may still take to the door
var _arm: Node3D
var _clock := 0.0


func _ready() -> void:
	treasury.spent.connect(func(_amount: float) -> void: _hear())
	inspectors.thrown.connect(func(_who: Inspector) -> void: _hear())
	districts.block_changed.connect(func(_block: int, _state: Districts.State) -> void: _hear())
	breaches.action_started.connect(func(_building: Node3D, _action: FixerAction) -> void: _hear())
	pencil.changed.connect(_hear)
	pull.targets_changed.connect(_hear)
	population.secretary_asked.connect(_hear)


## Is the Secretary's hand up.
func is_asking() -> bool:
	return _asks_for > 0.0


func _hear() -> void:
	_quiet = 0.0
	if _comes > 0.0:
		_comes = 0.0
		if is_instance_valid(population.priest.body):
			population.priest.body.end_errand()
	if _asks_for > 0.0:
		_put_down()
		_waits = 0.0


func _process(delta: float) -> void:
	_waits -= delta
	if _asks_for > 0.0:
		_asks_for -= delta
		_clock += delta
		if _asks_for <= 0.0 or not is_instance_valid(_arm):
			_put_down()
		else:
			_arm.rotation.z = deg_to_rad(S.quiet_arm + S.quiet_wave * sin(_clock * TAU * S.quiet_waves))
		return
	if not economy.in_city or frame.is_open() or frame.is_rush() or districts.is_won():
		_quiet = 0.0
		return
	if _comes > 0.0:
		_come(delta)
		return
	_quiet += delta
	if _quiet >= S.quiet_seconds and _waits <= 0.0 and not bars.is_nearly_done() and is_instance_valid(population.priest.body):
		var who := population.priest.body
		if _is_in_sight(who) or not who.can_answer():
			_raise(who)
		else:
			var home := districts.start_building()
			_comes = S.quiet_way
			who.send_on_errand(BuildingBox.door_of(home), home.global_position, S.quiet_asks, "")


## On their way to the headquarters: the hand goes up there, or where they are seen before that.
func _come(delta: float) -> void:
	_comes -= delta
	var who := population.priest.body
	if not is_instance_valid(who) or not who.on_errand:   # the hand took them
		_comes = 0.0
		_quiet = 0.0
	elif _comes <= 0.0 or who.errand_arrived or _is_in_sight(who):
		_comes = 0.0
		_raise(who)


func _is_in_sight(who: Citizen) -> bool:
	var at := who.global_position
	return at.distance_to(camera.pivot) < S.quiet_near and not camera.camera.is_position_behind(at) \
			and camera.get_viewport().get_visible_rect().has_point(camera.camera.unproject_position(at))


func _raise(who: Citizen) -> void:
	_asks_for = S.quiet_asks
	_clock = 0.0
	_arm = Node3D.new()
	_arm.position = S.quiet_shoulder
	who.add_child(_arm)
	var sleeve := StandardMaterial3D.new()
	sleeve.albedo_color = who.resident.color
	var skin := StandardMaterial3D.new()
	skin.albedo_color = S.quiet_skin
	var long := S.quiet_arm_long
	_part(SharedMeshes.cylinder(long * 0.12, long * 0.14, long), sleeve, Vector3.UP * long / 2.0)
	_part(SharedMeshes.unit_sphere(), skin, Vector3.UP * long).scale = Vector3.ONE * long * 0.17


func _part(mesh: Mesh, paint: Material, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint
	part.position = at
	_arm.add_child(part)
	return part


func _put_down() -> void:
	_asks_for = 0.0
	_waits = S.quiet_again
	_quiet = 0.0
	if is_instance_valid(_arm):
		_arm.queue_free()
	_arm = null
