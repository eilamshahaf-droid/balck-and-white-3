extends Node
## What is heard behind everything (autoload `BackgroundSound`): the city's low hum, and
## the hold music: a song plays a few times, fades out, leaves the hum alone for a while, and
## then it is the next one's turn. It runs on from the title screen into the game and while the game is
## paused. Numbers and the songs in data/sounds.tres; the player's volume is the Music bus.

const Sfx := preload("res://scripts/sfx.gd")
const HUM_SECONDS := 6.0

var _s: SoundSettings
var _hum := AudioStreamPlayer.new()
var _music := AudioStreamPlayer.new()
var _clock := 0.0
var _song := -1
var _turn: Tween
var _level := 0.0   # of the song, in dB,
var _ducked := 0.0  # and how much lower it is while something speaks
var _duck: Tween


func _ready() -> void:
	add_child(_hum)
	add_child(_music)
	# Nobody hears a headless run, and a loop playing when a test quits leaks its stream.
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_s = Sfx.settings()
	_hum.stream = Sfx.ambience(HUM_SECONDS)
	_hum.play()
	for song in _s.songs:
		if song is AudioStreamOggVorbis:
			(song as AudioStreamOggVorbis).loop = true   # here, as .import files aren't kept in git
	_music.bus = &"Music"
	if not _s.songs.is_empty():
		_start_song()


func _exit_tree() -> void:
	for player: AudioStreamPlayer in [_hum, _music]:
		player.stop()
		player.stream = null


## The street swells and falls back, slowly.
func _process(delta: float) -> void:
	_clock += delta
	_hum.volume_db = _s.ambience_db + _s.swell_db * sin(TAU * _clock / _s.swell_seconds)
	_music.volume_db = _level + _ducked


## Seconds until the song's next half beat, so that a tune can start in time with it; none
## while it rests.
func until_beat() -> float:
	if not _music.playing or _s.song_step <= 0.0:
		return 0.0
	var now := _music.get_playback_position() + AudioServer.get_time_since_last_mix()
	return _s.song_step - fposmod(now, _s.song_step)


## A tune is about to close on a chord of its own: the song makes room, and the next one
## comes after the usual rest.
func make_room() -> void:
	if _music.playing:
		_fade_out(_s.song_makes_room)


## The song goes down while something speaks for so many seconds, and comes back.
func duck(seconds: float) -> void:
	if _s == null:
		return
	if _duck:
		_duck.kill()
	_duck = create_tween()
	_duck.tween_property(self, ^"_ducked", _s.duck_db, _s.duck_down)
	_duck.tween_interval(maxf(seconds - _s.duck_down, 0.0))
	_duck.tween_property(self, ^"_ducked", 0.0, _s.duck_up)


## Play the next song from the top; one tween carries it through its plays, its fade and its rest.
func _start_song() -> void:
	_song = (_song + 1) % _s.songs.size()
	_music.stream = _s.songs[_song]
	_level = _s.song_db
	_music.volume_db = _level + _ducked
	_music.play()
	_fade_out(_s.song_fade, _music.stream.get_length() * _s.song_plays - _s.song_fade)


func _fade_out(seconds: float, after := 0.0) -> void:
	if _turn:
		_turn.kill()
	_turn = create_tween()
	_turn.tween_interval(after)
	_turn.tween_property(self, ^"_level", _s.song_db - 40.0, seconds)
	_turn.tween_callback(_music.stop)
	_turn.tween_interval(randf_range(_s.song_rest.x, _s.song_rest.y))
	_turn.tween_callback(_start_song)
