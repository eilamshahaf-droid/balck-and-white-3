class_name SoundSettings
extends Resource
## Which recorded sound each event plays, and how loud. An event with no files here is
## made in code by Sfx (the old placeholders), so a missing sound is never silence.

## The folder the file names below are in.
@export var folder := "res://assets/audio/kenney/"
## Event -> file names; one is picked at random each time.
@export var files := {}
## Event -> volume in dB (0 when missing).
@export var volumes := {}
## How far the pitch of a sound may wander each time, both ways (0.08: 8%).
@export var pitch_spread := 0.08

@export_group("The desk's set")
## One line between the Sound Designer's set (true) and Kenney's sounds above (false).
## Its events win over the ones above; what it doesn't have (surfaces) plays as before.
@export var use_desk_set := true
@export var desk_folder := "res://assets/audio/desk/"
@export var desk_files := {}
@export var desk_volumes := {}
## Those of them whose pitch may wander a little.
@export var desk_spreads := {}

@export_group("In the world")
## Sounds in the world: how far they carry.
@export var unit_size := 25.0
@export var max_distance := 400.0

@export_group("The city in the background")
@export var ambience_db := -24.0
## The street swells and falls back over this many seconds, by this many dB.
@export var swell_seconds := 9.0
@export var swell_db := 5.0
## How deep the rumble is: 0 hiss, near 1 a low roar.
@export_range(0.0, 0.999) var ambience_smoothing := 0.985

@export_group("Hold music")
## They take turns; none: no music.
@export var songs: Array[AudioStream] = []
@export var song_db := -12.0
## A song plays this many times, fades out over some seconds, and the city hums alone
## for a while (at least, at most) before the next one.
@export var song_plays := 2
## Seconds of half a beat (70 a minute): what is a tune itself waits for the next one.
@export var song_step := 60.0 / 70.0 / 2.0
@export var song_fade := 4.0
## Seconds it takes to make room for an ending (`BackgroundSound.make_room`).
@export var song_makes_room := 0.8
## When the god yawns song and city stop in mid-bar, in so many seconds; the yawn comes so much later, and after
## so long they go on where they stopped, back in so many seconds.
@export var hush_down := 0.03
@export var hush_yawn_after := 0.1
@export var hush_for := 7.0
@export var hush_up := 2.0
@export var song_rest := Vector2(60.0, 90.0)

## Whoever comes down this fast is heard at full loudness (metres a second).
@export var thud_speed := 25.0

@export_group("The trial's events")
## Seconds: the stamp after an inspector starts looking around, a free block after its last
## building, City Hall's call after the first block, and between two calls for something
## missing.
@export var stamp_after := 1.5
@export var freed_after := 1.0
@export var notice_after := 5.0
## The coin comes when the rip of the tape is over.
@export var rip_seconds := 0.6
@export var need_every := 10.0
## The clerk's bell, so that it doesn't fall on the tune of a block.
@export var appeal_after := 6.0

@export_group("When money and paperwork make a sound")
## Money that goes or comes at once by at least this much clinks (a purchase, a gift),
## so the takings and the upkeep, a little each tick, stay quiet.
@export var coins_min := 5.0
## Coins for a room come so many seconds after it.
@export var coins_after_room := 0.08
## A room so soon after the last one is so much quieter (dB), up to so much; after a rest it is as loud as ever.
@export var row_gap := 0.8
@export var row_step := 1.5
@export var row_most := 4.5
@export var row_ends := 1.5
## What is missing calls no sooner than this after a room was placed.
@export var need_after_room := 1.5


## The files `event` plays one of, with their folder; none: Sfx makes the sound in code.
func paths_of(event: StringName) -> PackedStringArray:
	var ours := is_desk(event)
	var out := PackedStringArray()
	for file: String in (desk_files if ours else files).get(event, PackedStringArray()):
		out.append((desk_folder if ours else folder) + file)
	return out


func volume_of(event: StringName) -> float:
	return (desk_volumes if is_desk(event) else volumes).get(event, 0.0)


## The desk's sounds carry notes in the music's key, so their pitch never wanders, but for the few that don't.
func spread_of(event: StringName) -> float:
	return desk_spreads.get(event, 0.0) if is_desk(event) else pitch_spread


func is_desk(event: StringName) -> bool:
	return use_desk_set and desk_files.has(event)
