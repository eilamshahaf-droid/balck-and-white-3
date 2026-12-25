class_name RoofBand
extends Node3D
## The concert a free block gives on one of its roofs (StreetLife): somebody with a guitar, somebody with a horn, and somebody
## behind a dustbin. They play for good, in time with each other.

const Sfx := preload("res://scripts/sfx.gd")
const BODY := Vector2(0.35, 1.8)   # radius, height

@export var life: StreetLife
@export var decrees: Decrees
@export var rig: GodCamera
@export var props: CityProps

var _s: StreetLifeSettings
var _house: Node3D
var _stage: Node3D
var _players: Array[Node3D] = []   # what of them moves
var _sticks: Array[Node3D] = []
var _clock := 0.0


func _ready() -> void:
	_s = life.settings
	set_process(false)
	life.began.connect(func(block: int, thing: StreetLife.Thing, at_once: bool) -> void:
		if thing == StreetLife.Thing.BAND:
			_play(block, at_once))
	decrees.roof_moved.connect(func(building: Node3D, drop: float) -> void:
		if building == _house:
			_stand(drop))
	life.districts.house_moved.connect(func(index: int) -> void:
		if life.districts.buildings[index] == _house:
			_stand(0.0))
	rig.glass.seen_through.connect(func(building: Node3D, on: bool) -> void:
		if building == _house:
			_stage.visible = not on)


func _play(block: int, at_once: bool) -> void:
	_house = roof_in(block)
	props.make_room(life.districts.index_of(_house))
	_stage = Node3D.new()
	add_child(_stage)
	_stand(0.0)
	var seen := VisibleOnScreenNotifier3D.new()
	seen.aabb = AABB(Vector3(-4.0, 0.0, -2.5), Vector3(8.0, 4.0, 5.0))
	seen.screen_entered.connect(set_process.bind(true))
	seen.screen_exited.connect(set_process.bind(false))
	_stage.add_child(seen)
	for k in 3:
		var player := _player(k)
		player.position = Vector3((k - 1) * _s.band_apart, 0.0, 0.5 if k == 1 else 0.0)
		player.rotation.y = -0.25 * (k - 1)
		_stage.add_child(player)
		_players.append(player.get_child(0))
		if at_once:
			continue
		player.scale = Vector3.ONE * 0.01
		var tween := player.create_tween()
		tween.tween_interval(_s.band_step * k)
		tween.tween_callback(Sfx.play.bind(get_tree(), player.global_position, &"cafe_chair"))
		tween.tween_property(player, ^"scale", Vector3.ONE, _s.pop).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var spots: Array[Vector3] = []
	for player in _players:
		spots.append(player.global_position + Vector3.UP * 1.5)
	life.set_sight(block, Sight.new(_stage.global_position, spots, -_stage.global_basis.z, _s.band_from, _s.band_pitches))


## The house they play on: a low one near where the game began, whose roof is no office's.
func roof_in(block: int) -> Node3D:
	var districts := life.districts
	var home := districts.start_building().global_position
	var best: Node3D = districts.buildings[districts.office_of(block)]
	var least := INF
	for index in districts.block_members(block):
		var house := districts.buildings[index]
		var size := BuildingBox.size_of(house)
		if districts.is_office(index) or size.x < _s.band_apart * _s.band_size * 2.0 + 2.0:
			continue
		var bad := size.y * 2.0 + house.global_position.distance_to(home) * 0.5
		if bad < least:
			least = bad
			best = house
	return best


## At the front edge of the roof, `drop` metres under where that will be: the number and the flag are behind them.
func _stand(drop: float) -> void:
	var size := BuildingBox.size_of(_house)
	var at := Vector3(0.0, size.y / 2.0 - drop, -size.z / 2.0 + minf(_s.band_edge, size.z * 0.3))
	_stage.global_transform = _house.global_transform.translated_local(at).scaled_local(Vector3.ONE * _s.band_size)


func _process(delta: float) -> void:
	_clock += delta / _s.band_beat
	for k in _players.size():
		var hop := absf(sin(_clock * PI + k * 0.4))
		_players[k].position.y = hop * _s.band_hop
		_players[k].rotation.z = sin(_clock * PI * 0.5 + k) * 0.12
	for k in _sticks.size():
		_sticks[k].rotation.x = -0.9 * absf(sin(_clock * PI + k * PI / 2.0))


# --- Who plays what ---

func _player(k: int) -> Node3D:
	var out := Node3D.new()
	var who := Node3D.new()
	out.add_child(who)
	_put(who, SharedMeshes.capsule(BODY.x, BODY.y), _s.guest_color(k), Transform3D(Basis(), Vector3.UP * BODY.y / 2.0))
	match k:
		0:
			var held := Transform3D(Basis(Vector3.FORWARD, 0.9), Vector3(0.0, 0.95, -0.45))
			_put(who, SharedMeshes.box(Vector3(0.62, 0.8, 0.2)), _s.guitar, held)
			_put(who, SharedMeshes.box(Vector3(0.14, 1.1, 0.1)), _s.guitar.darkened(0.4), held.translated_local(Vector3.UP * 0.9))
			_put(who, SharedMeshes.box(Vector3(0.22, 0.22, 0.04)), _s.guitar.darkened(0.7), held.translated_local(Vector3.FORWARD * 0.1))
		1:
			var bin := SharedMeshes.cylinder(0.55, 0.45, 1.0)
			_put(out, bin, _s.dustbin, Transform3D(Basis(), Vector3(0.0, 0.5, -0.95)))
			for ring: float in [0.25, 0.75]:
				_put(out, SharedMeshes.cylinder(0.56, 0.56, 0.07), _s.dustbin.darkened(0.25), Transform3D(Basis(), Vector3(0.0, ring, -0.95)))
			for side: float in [-1.0, 1.0]:
				var stick := Node3D.new()
				stick.position = Vector3(side * 0.3, 1.15, -0.3)
				out.add_child(stick)
				_put(stick, SharedMeshes.box(Vector3(0.07, 0.07, 0.7)), _s.guitar, Transform3D(Basis(), Vector3(0.0, 0.0, -0.35)))
				_sticks.append(stick)
		2:
			var blows := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.35), Vector3(0.0, 1.5, -0.7))
			_put(who, SharedMeshes.cylinder(0.05, 0.07, 1.0), _s.horn, blows)
			_put(who, SharedMeshes.cylinder(0.36, 0.06, 0.4), _s.horn, blows.translated_local(Vector3.UP * 0.65))
			_put(who, SharedMeshes.box(Vector3(0.1, 0.5, 0.3)), _s.horn, blows.translated_local(Vector3(0.0, 0.0, 0.18)))
	return out


func _put(to: Node3D, mesh: Mesh, color: Color, at: Transform3D) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = CafeModels.paint(color)
	part.transform = at
	to.add_child(part)
