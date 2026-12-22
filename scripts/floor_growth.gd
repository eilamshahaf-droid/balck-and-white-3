class_name FloorGrowth
extends Node3D
## New floors, on screen (docs/ART.md, "Adding a floor: the animation"): the building
## squats, its top is pushed up and the new floors come out of the seam under it,
## overshoot, hang and land. A child of the building while it plays; its own mesh is
## hidden meanwhile and three pieces of it move instead: the old floors, the new ones
## (which unfold from the seam) and the cap (the top floor and the roof).

## The roof is `drop` metres below its final place.
signal roof_moved(drop: float)

const S: GrowthSettings = preload("res://data/growth.tres")
const BuildingVisual := preload("res://scripts/building_visual.gd")

var _size := Vector3.ZERO
var _foot := 0.0          # the building's foot, from its middle
var _seam := 0.0          # metres above the foot where the new floors come out
var _rise := 0.0          # metres the roof goes up in all
var _floor := 0.0         # metres of one floor
var _overshoot := 1.0
var _whole: MeshInstance3D
var _panes: Callable      # makes the glass of the new floors
var _pieces := Node3D.new()
var _new: MeshInstance3D
var _cap: MeshInstance3D
var _riders := {}         # a sign on the roof (Node3D) -> its height when all is done
var _effects: GrowthEffects
var _clock := 0.0
var _pose := -1
var _drop := INF
var _dipped: Camera3D


## Before it enters the tree: the building's new `size`, its `old_height`, what its mesh
## was made from, and that mesh.
func setup(size: Vector3, old_height: float, look_seed: int, glass: bool,
		whole: MeshInstance3D) -> void:
	_size = size
	_foot = -size.y / 2.0
	_whole = whole
	var floors := BuildingVisual.floors_of(size)
	_floor = size.y / floors
	var added := clampi(roundi((size.y - old_height) / _floor), 1, floors - 1)
	# The cap is the top floor and the roof; a one-floor house has only its roof to give.
	var stay := maxi(floors - added - 1, 1)
	_seam = stay * _floor
	_rise = added * _floor
	_pieces.position.y = _foot
	add_child(_pieces)
	_piece(BuildingVisual.build_part(size, look_seed, glass, 0, stay, false))
	_new = _piece(BuildingVisual.build_part(size, look_seed, glass, stay, stay + added, false))
	_cap = _piece(BuildingVisual.build_part(size, look_seed, glass, stay + added, floors, true))
	_panes = BuildingVisual.panes.bind(size, look_seed, glass, stay, stay + added)
	_overshoot = randf_range(S.overshoot_spread.x, S.overshoot_spread.y)
	# A player who paused the game still sees what they paid for.
	process_mode = Node.PROCESS_MODE_ALWAYS


## Play from the first pose.
func start() -> void:
	_whole.visible = false
	for child in get_parent().get_children():
		if child.is_in_group(&"decree_decor"):
			_riders[child] = (child as Node3D).position.y
	_effects = GrowthEffects.new()
	_effects.setup(get_parent() as Node3D, _size, _foot + _seam, _rise, _panes)
	get_parent().get_parent().add_child(_effects)
	_show_pose()


## Everything in its final place, at once.
func finish() -> void:
	if not is_processing():
		return
	set_process(false)
	_undip()
	_whole.visible = true
	_pieces.visible = false
	for rider: Node3D in _riders:
		if is_instance_valid(rider):
			rider.position.y = _riders[rider]
	_tell(0.0)
	# The papers of a growth that another one cut short go with it.
	if is_instance_valid(_effects) and _clock < S.end_at:
		_effects.queue_free()


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= S.end_at:
		finish()
		queue_free()
		return
	var pose := floori(_clock * S.steps_per_second)
	if pose != _pose:
		_pose = pose
		_show_pose()


func _show_pose() -> void:
	# Half a hundredth on: the table's times are rounded, and a pose must land on its key.
	var t := maxi(_pose, 0) / S.steps_per_second + 0.0005
	var share := S.roof_at(t)
	var up := share * _rise
	if share > 0.95:   # near the top a share is of one floor, however many there are
		up = _rise + (share - 1.0) * _floor * (_overshoot if share > 1.0 else 1.0)
	var squash := S.squash_at(t)
	var wide := 1.0 + (1.0 - squash) * S.bulge
	_pieces.scale = Vector3(wide, squash, wide)
	_pieces.position.x = 0.0
	if t > S.shudder_from and t < S.shudder_to:
		_pieces.position.x = S.shudder if maxi(_pose, 0) % 2 == 0 else -S.shudder
	var unfold := up / _rise
	_new.visible = unfold > 0.0
	if _new.visible:
		_new.scale.y = unfold
		_new.position.y = _seam + unfold * (-_foot - _seam)
	_cap.position.y = -_foot - (_rise - up)
	# Where the roof really is, squash and all.
	var drop := _size.y - (_size.y - _rise + up) * squash
	for rider: Node3D in _riders:
		if is_instance_valid(rider):
			rider.position.y = _riders[rider] - drop
	_tell(drop)
	_dip(t)


func _tell(drop: float) -> void:
	if not is_equal_approx(drop, _drop):
		_drop = drop
		roof_moved.emit(drop)


## The camera drops a little for the one pose the roof lands on.
func _dip(t: float) -> void:
	_undip()
	if t >= S.land_at and t < S.land_at + 1.0 / S.steps_per_second:
		_dipped = get_viewport().get_camera_3d()
		if _dipped:
			_dipped.v_offset = -S.camera_dip


func _undip() -> void:
	if is_instance_valid(_dipped):
		_dipped.v_offset = 0.0
	_dipped = null


func _piece(mesh: MeshInstance3D) -> MeshInstance3D:
	mesh.position.y = -_foot
	_pieces.add_child(mesh)
	return mesh
