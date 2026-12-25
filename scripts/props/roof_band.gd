class_name RoofBand
extends Node3D
## The concert a free block gives on one of its roofs (StreetLife), on a gramophone record whose spindle is the flag:
## somebody with a guitar, somebody with a trumpet, and somebody behind a dustbin. They play one song,
## and again for whoever flies there or comes near after a while.

const Sfx := preload("res://scripts/sfx.gd")
const BuildingVisual := preload("res://scripts/building_visual.gd")
const RECORD := 6.24   # metres across,
const THICK := 0.18    # and high
const LOOKS_EVERY := 2.0   # seconds
## Who comes, one after another, and where they stand on it.
const PLAYERS: Dictionary[StringName, Vector3] = {
	&"guitarist": Vector3(1.35, THICK, 0.5),
	&"trumpeter": Vector3(-1.35, THICK, 0.4),
	&"drummer": Vector3(0.0, THICK, -0.7),
}

@export var life: StreetLife
@export var decrees: Decrees
@export var rig: GodCamera
@export var props: CityProps

var _s: StreetLifeSettings
var _house: Node3D
var _stage: Node3D
var _players: Array[Node3D] = []
var _clock := 0.0        # seconds since the song began; less than 0 before it
var _rested := 0.0       # and since the last one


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
	var record := StreetModels.part(&"band", &"stage", true)
	_stage.add_child(record)
	_pop(record, 0.0, at_once)
	for who in PLAYERS:
		var player := StreetModels.part(&"band", who, true)
		player.position = PLAYERS[who]
		player.rotation.y = PI
		_stage.add_child(player)
		_players.append(player)
		_pop(player, _s.band_waits + _s.band_step * (_players.size() - 1), at_once)
	var spots: Array[Vector3] = []
	for player in _players:
		spots.append(player.global_position + Vector3.UP * 1.5)
	var sight := Sight.new(_stage.global_position, spots, -_stage.global_basis.z, _s.band_from, _s.band_pitches)
	life.set_sight(block, sight)
	sight.looked.connect(_begin_song)
	var watch := Timer.new()
	watch.timeout.connect(_look_about)
	add_child(watch)
	watch.start(LOOKS_EVERY)
	if not at_once:
		_begin_song()


## Whoever comes near hears it again, but not all the time.
func _look_about() -> void:
	_rested += LOOKS_EVERY
	if _rested >= _s.band_rests and rig.camera.global_position.distance_to(_stage.global_position) < _s.band_near:
		_begin_song()


func _begin_song() -> void:
	if is_processing():
		return
	_rested = 0.0
	_clock = -_s.band_waits
	BackgroundSound.make_room()
	set_process(true)


## It is there `later` seconds from now. Only the first is heard: the others come in while it still sounds.
func _pop(thing: Node3D, later: float, at_once: bool) -> void:
	if at_once:
		return
	thing.scale = Vector3.ONE * 0.01
	var tween := thing.create_tween()
	tween.tween_interval(later)
	if later == 0.0:
		tween.tween_callback(Sfx.play.bind(get_tree(), thing.global_position, &"cafe_chair"))
	tween.tween_property(thing, ^"scale", Vector3.ONE, _s.pop).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The house they play on: a low one near where the game began, with room for the record and no office's.
func roof_in(block: int) -> Node3D:
	var districts := life.districts
	var home := districts.start_building().global_position
	var best: Node3D = districts.buildings[districts.office_of(block)]
	var least := INF
	for index in districts.block_members(block):
		var house := districts.buildings[index]
		var size := BuildingBox.size_of(house)
		if districts.is_office(index):
			continue
		var bad := maxf(RECORD - minf(size.x, size.z), 0.0) * 8.0 + size.y * 2.0 + house.global_position.distance_to(home) * 0.5
		if bad < least:
			least = bad
			best = house
	return best


## In the middle of the roof, `drop` metres under where that will be.
func _stand(drop: float) -> void:
	var size := BuildingBox.size_of(_house)
	var big := minf(minf(size.x, size.z) * _s.band_room / RECORD, _s.band_size)
	_stage.global_transform = _house.global_transform.translated_local(
			Vector3.UP * (size.y / 2.0 + BuildingVisual.roof_over(size) - drop)).scaled_local(Vector3.ONE * big)


## Each moves from where it comes in.
func _process(delta: float) -> void:
	if _clock < 0.0 and _clock + delta >= 0.0:
		Sfx.play(get_tree(), _stage.global_position, &"roof_band")
	_clock += delta
	var beat := _clock / _s.band_beat
	for k in _players.size():
		var plays := float(_clock > _s.band_step * k and _clock < _s.band_song)
		_players[k].position.y = THICK + absf(sin(beat * PI)) * _s.band_hop * plays
		_players[k].rotation.z = sin(beat * PI * 0.5 + k) * 0.12 * plays
	if _clock >= _s.band_song:
		_rested = 0.0
		set_process(false)
