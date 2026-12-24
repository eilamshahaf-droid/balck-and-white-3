class_name QuietWatch
extends Node
## Sees that nothing has happened for a while: nothing bought, drawn, won or thrown, and nobody
## about to sign. Then the Secretary raises a hand (PeopleMarks writes "ask me" under them), and
## touched they say what the slip does, in full (MissionCard).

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

var _quiet := 0.0
var _waits := 0.0      # seconds until they may ask again
var _asks_for := 0.0   # seconds the hand stays up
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
	if not economy.in_city or frame.is_open() or districts.is_won():
		_quiet = 0.0
		return
	_quiet += delta
	if _quiet >= S.quiet_seconds and _waits <= 0.0 and not bars.is_nearly_done() and is_instance_valid(population.priest.body):
		_raise(population.priest.body)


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
