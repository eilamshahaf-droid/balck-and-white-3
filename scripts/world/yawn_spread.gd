class_name YawnSpread
extends Node
## It is catching: after the god's yawn (Yawns) the neighbours in the circle yawn one after the other, from the
## middle outwards, and walk on. A few of them are heard. Whoever sleeps there snores, the nearest three loud
## enough.

const S: ShrineSettings = preload("res://data/shrine.tres")
const Sfx := preload("res://scripts/sfx.gd")

@export var yawns: Yawns
@export var camera: Camera3D

var _next: Array[Citizen] = []       # who yawns next, the last first
var _times := PackedFloat32Array()   # and when
var _heard := PackedByteArray()      # and whether one hears it
var _voices := PackedFloat32Array()  # until when somebody is heard
var _snores := {}                    # a sleeper -> when he snores next
var _playing := {}                   # a sleeper -> what plays it


func _ready() -> void:
	set_process(false)
	yawns.changed.connect(_on_changed)


func _on_changed() -> void:
	if yawns.state == Yawns.State.FALLING:
		_line_up()
	elif yawns.state == Yawns.State.NIGHT:
		_snores.clear()
		for who in yawns.sleepers:
			_snores[who] = maxf(yawns.clock, S.night_at) + S.snores_from + randf_range(0.0, S.snores_every.x)
	elif yawns.state == Yawns.State.NONE:
		for player: Variant in _playing.values():
			if is_instance_valid(player):
				(player as Node).queue_free()
		_playing.clear()
		_snores.clear()
	set_process(yawns.state in [Yawns.State.FALLING, Yawns.State.NIGHT])


## Everybody in the circle, and when each of them can't help it.
func _line_up() -> void:
	_next.clear()
	_times.clear()
	_heard.clear()
	_voices.clear()
	for who: Citizen in get_tree().get_nodes_in_group("citizens"):
		if yawns.reaches(who) and who.state == Citizen.State.WALKING:
			_next.append(who)
	_next.sort_custom(func(a: Citizen, b: Citizen) -> bool:
		return a.global_position.distance_squared_to(yawns.at) > b.global_position.distance_squared_to(yawns.at))
	var time := S.first_yawn
	var loud := maxi(ceili(float(_next.size()) / S.voices), 1)
	for k in _next.size():
		_times.append(time)
		_heard.append(int(k % loud == 0))
		time += randf_range(S.next_yawn.x, S.next_yawn.y) / loud


func _process(_delta: float) -> void:
	var now := yawns.clock
	while not _next.is_empty() and now >= _times[_times.size() - _next.size()]:
		var k := _times.size() - _next.size()
		var who: Variant = _next.pop_back()
		if is_instance_valid(who):
			(who as Citizen).yawn()
			if _heard[k] == 1:
				_give_voice(who as Citizen, now)
	for sleeper: Variant in _snores:
		if now >= _snores[sleeper]:
			_snores[sleeper] = now + randf_range(S.snores_every.x, S.snores_every.y)
			if is_instance_valid(sleeper) and _is_near(sleeper as Inspector):
				_playing[sleeper] = Sfx.play(get_tree(), (sleeper as Inspector).global_position, &"snore")


func _give_voice(who: Citizen, now: float) -> void:
	for k in range(_voices.size() - 1, -1, -1):
		if _voices[k] <= now:
			_voices.remove_at(k)
	if _voices.size() < S.voices_at_once:
		_voices.append(now + S.voice_seconds)
		Sfx.play(get_tree(), who.global_position, &"yawn")


## Is he one of the few sleepers nearest to the camera.
func _is_near(who: Inspector) -> bool:
	var nearer := 0
	var far := who.global_position.distance_squared_to(camera.global_position)
	for other: Variant in yawns.sleepers:
		if is_instance_valid(other) and (other as Inspector).global_position.distance_squared_to(camera.global_position) < far:
			nearer += 1
	return nearer < S.snorers
