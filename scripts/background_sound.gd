extends Node
## What is heard behind everything (autoload `BackgroundSound`): the city's low hum, and
## the hold music: a song plays a few times, fades out, leaves the hum alone for a while, and
## then it is the next one's turn. It runs on from the title screen into the game and while the game is
## paused. Numbers and the songs in data/sounds.tres; the player's volume is the Music bus.

const Sfx := preload("res://scripts/sfx.gd")
const HUM_SECONDS := 6.0
const SILENT := -80.0       # dB,
const HALF_HEARD := -40.0   # and where it comes back from

var _s: SoundSettings
var _hum := AudioStreamPlayer.new()
var _music := AudioStreamPlayer.new()
var _clock := 0.0
var _song := -1
var _turn: Tween
var _level := 0.0   # of the song, in dB,
var _ducked := 0.0  # and how much lower everything is while the god yawns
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
	_hum.volume_db = _ducked + _s.ambience_db + _s.swell_db * sin(TAU * _clock / _s.swell_seconds)
	_music.volume_db = _level + _ducked


## Seconds until the song's next half beat, so that a tune can start in time with it; none
## while it rests.
func until_beat() -> float:
	if not _music.playing or _music.stream_paused or _s.song_step <= 0.0:
		return 0.0
	var now := _music.get_playback_position() + AudioServer.get_time_since_last_mix()
	return _s.song_step - fposmod(now, _s.song_step)


## A tune is about to close on a chord of its own: the song makes room, and the next one
## comes after the usual rest, which begins again if there is none.
func make_room() -> void:
	if _s:
		_fade_out(_s.song_makes_room)


## The city holds its breath, or goes on.
func still_hum(still: bool) -> void:
	if _s:
		_hum.stream_paused = still


## Everything here stops, and goes on from where it stopped a while later.
func hush() -> void:
	if _s == null:
		return
	if _duck:
		_duck.kill()
	_duck = create_tween()
	_duck.tween_property(self, ^"_ducked", SILENT, _s.hush_down)
	_duck.tween_callback(_stand.bind(true))
	_duck.tween_interval(_s.hush_for - _s.hush_down)
	_duck.tween_callback(_stand.bind(false))
	_duck.tween_property(self, ^"_ducked", 0.0, _s.hush_up).set_trans(Tween.TRANS_SINE).from(HALF_HEARD)


func is_hushed() -> bool:
	return _duck != null and _duck.is_running()


## The song waits in mid-bar, and its fade and rest with it.
func _stand(still: bool) -> void:
	_music.stream_paused = still
	_hum.stream_paused = still
	if _turn and _turn.is_valid():
		if still:
			_turn.pause()
		else:
			_turn.play()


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
