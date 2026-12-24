class_name BusyOffices
extends Node3D
## What the street shows of a surprise inspection (Surprise): the office doors that stand ajar while an
## inspector is on the hand, the one that opens wide when he is near, and an office with somebody inside:
## its blinds come down, and a card hangs at its door until the block is won.

const BuildingVisual := preload("res://scripts/building_visual.gd")
const S: SurpriseSettings = preload("res://data/surprise.tres")

@export var surprise: Surprise
@export var districts: Districts

var _busy: Dictionary[int, Array] = {}      # an office -> its blinds and its card
var _falling: Dictionary[MultiMesh, float] = {}   # blinds -> seconds they have been coming down
var _open: Array[Node3D] = []
var _wide: Node3D


func _ready() -> void:
	surprise.changed.connect(_on_changed)
	surprise.goes_in.connect(func(office: Node3D) -> void:
		_door_of(office).stand(S.wide)
		get_tree().create_timer(S.goes_in, false).timeout.connect(_door_of(office).stand.bind(0.0)))
	surprise.went_in.connect(func(office: Node3D) -> void: _shut(districts.index_of(office), true))
	districts.block_changed.connect(_on_block_changed)
	set_process(false)


func _process(delta: float) -> void:
	for blinds: MultiMesh in _falling.keys():
		_falling[blinds] += delta
		var step := minf(S.blind_step, S.blinds_within / maxi(blinds.instance_count, 1))
		blinds.visible_instance_count = mini(ceili(_falling[blinds] / step), blinds.instance_count)
		if blinds.visible_instance_count == blinds.instance_count:
			_falling.erase(blinds)
	if not _open.is_empty():
		var near := surprise.near()
		if near != _wide:
			_wide = near
			for office in _open:
				_door_of(office).stand(S.wide if office == near else S.ajar)
	set_process(not _falling.is_empty() or not _open.is_empty())


func _on_changed() -> void:
	for office in _open:
		if not surprise.is_used(districts.index_of(office)):
			_door_of(office).stand(0.0)
	_open = surprise.offices().duplicate()
	_wide = null
	for office in _open:
		_door_of(office).stand(S.ajar)
	for key in surprise.used:   # a saved city
		if not _busy.has(key) and not surprise.is_going(key):
			_shut(key, false)
	set_process(true)


func _on_block_changed(block: int, state: Districts.State) -> void:
	var key := districts.office_of(block)
	if state == Districts.State.CLOSED or not _busy.has(key):
		return
	for node: Node3D in _busy[key]:
		node.queue_free()
	_busy.erase(key)


## The office is busy: nobody looks out any more.
func _shut(key: int, slowly: bool) -> void:
	if districts.state_of(districts.block_of(key)) != Districts.State.CLOSED:
		return
	var office := districts.buildings[key]
	var size := BuildingBox.size_of(office)
	var many := BuildingVisual.panes(size, hash(office.position), office.get_meta("surface") == &"glass", 1,
			BuildingVisual.floors_of(size) - 1)
	many.visible_instance_count = 0 if slowly else -1
	var blinds := MultiMeshInstance3D.new()
	blinds.multimesh = many
	blinds.material_override = _paint(S.blind_color)
	blinds.add_to_group(&"no_toon")
	blinds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	office.add_child(blinds)
	if slowly:
		_falling[many] = 0.0
		set_process(true)
	var card := MeshInstance3D.new()
	card.mesh = SharedMeshes.box(Vector3.ONE)
	card.material_override = _paint(Color.WHITE)
	card.scale = S.card_size
	card.rotation.z = S.card_tilt
	office.add_child(card)
	card.position = Vector3(0.0, S.card_up - size.y / 2.0, -size.z / 2.0 - 0.2)
	_busy[key] = [blinds, card]


func _paint(color: Color) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_color = color
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return out


func _door_of(office: Node3D) -> Door:
	return office.get_meta(&"door")
