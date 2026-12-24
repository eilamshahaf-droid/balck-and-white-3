class_name ShrineSettings
extends Resource
## The house somebody left you, its candles (Shrine) and what they buy: a yawn (Yawns). The numbers,
## the words, and how all of it looks.

@export_group("The house comes")
## With so many blocks won, once nothing else has been going on for so many seconds.
@export var from_blocks := 1
@export var after_seconds := 2.5
@export var tick := 0.25

@export_group("Candles")
## Everybody who lives there lights so many a minute, once their home is full.
@export var a_minute_each := 1.0
@export var most := 60.0
## What a yawn costs.
@export var yawn_cost := 20.0
## From so many the statue looks different: its fingers open.
@export var looks_from := PackedFloat32Array([7.0, 14.0, 20.0])

@export_group("Its words")
@export var note_words := "Free to a\ngood god"
@export var post_words := "CITY HALL\nAddressee\nunknown."

@export var card_title := "The Shrine"
@export var card_words := "The people of this house\nlight a candle a minute, each."
@export var card_rate := "%d{person} → {candle}%d/min"
@export var rate_words := "{candle}%d/min"
## On the building's tag, when somebody lights candles there.
@export var tag_words := "{candle}%d a minute"

@export_group("On the strip")
@export var strip_rate := "+%d/min"
@export var strip_words := "Candles. %d make a yawn. You can keep %d."
## When the first is lit, for so many seconds under the strip.
@export var strip_news := "They light candles for you now.\nIt was never on any form."
@export var strip_news_seconds := 6.0

@export_group("The hand on the desk")
## The statue once more, at the lower left: so wide, but no more than this share of the screen.
@export var desk_hands: Array[Texture2D] = [preload("res://assets/ui/shrine/hand_0.png"), preload("res://assets/ui/shrine/hand_1.png"),
		preload("res://assets/ui/shrine/hand_2.png"), preload("res://assets/ui/shrine/hand_3.png")]
@export var desk_wide := 180.0
@export var desk_share := 0.1125
@export var desk_margin := Vector2(12.0, 8.0)
## The part of the picture that isn't clear paper round it.
@export var desk_part := Rect2(0.045, 0.05, 0.91, 0.93)
## Where the yawns lie in it, one, two or three: their middle and how wide, as shares of the picture.
@export var desk_one: Array[Vector3] = [Vector3(0.5, 0.56, 0.36)]
@export var desk_two: Array[Vector3] = [Vector3(0.39, 0.57, 0.27), Vector3(0.61, 0.57, 0.27)]
@export var desk_three: Array[Vector3] = [Vector3(0.5, 0.42, 0.25), Vector3(0.38, 0.6, 0.25), Vector3(0.62, 0.6, 0.25)]
@export var plate_words := "{candle}%d/%d"
@export var plate_title := "A yawn"
@export var plate_price := "{candle}%d"
@export var plate_most := "3 at most"
## Under the hand while there is none yet; a click there goes to the house.
@export var few_words := "%d more to go. Everybody in\nthe Shrine's house lights one\na minute."
## A yawn yawns once in so many seconds, for so long.
@export var yawns_every := 4.0
@export var yawns_for := 0.9

@export_group("The yawn")
## It reaches so far round the place, in metres, and whoever it puts to sleep sleeps for so long.
@export var reach := 36.0
@export var sleeps := 60.0
## An inspector who wakes goes home; else he walks on.
@export var wakes_home := true
## Seconds after it was let go: it lands and opens its mouth, the ring has run out and it is night
## (until then every clock stands still), the desk comes back.
@export var opens_mouth := 0.5
@export var night_at := 1.5
@export var desk_back := 3.0
## The desk lies down, and comes back, in so many seconds.
@export var hushes := 0.25

@export_group("The yawn in the hand")
@export var held_wide := 104.0
## Its middle from the fingertip.
@export var held_at := Vector2(-34.0, -40.0)
@export var glove_high := 150.0
@export var glove_turned := -0.42
@export var tag_at := Vector2(88.0, 66.0)
@export var sleep_title := "%d will sleep"
@export var sleep_lines := "for a minute,\nthen go home."
@export var sleep_line := "for a minute,\nthen goes home."
## The clerk with an appeal goes on when he wakes.
@export var sleep_clerk := "for a minute.\nTheir clocks stop."
## Beside the hand on the desk, before one is taken.
@export var yawn_words := "Inspectors sleep\nfor a minute,\nthen go home."
## Seconds the tag shakes when the hand lets go over nobody.
@export var tag_shakes := 0.5
@export var sleep_nobody := "Nobody here\nto put to sleep."
## With the hand on the tag of a yawn the place it would do most is shown, so strongly, and how many are there.
@export_range(0.0, 1.0) var offers := 0.7
@export var offer_words := "%d would sleep"
@export var offer_nobody := "Nobody to put\nto sleep."
@export var z_seconds := 1.6

@export_group("The moment")
@export var falls_from := 16.0
@export var ball_small := 3.0
@export var ball_wide := 14.0
@export var ball_grows := 0.35
@export var ball_goes := 0.45
@export var ring_wide := 1.3
## The town outside gets so much darker, and what is inside so much more lavender.
@export var aim_dark := Color(0.05, 0.05, 0.12, 0.42)
@export var aim_light := Color(0.62, 0.58, 0.95, 0.34)
@export var dot_wide := 0.42
@export var dot_gap := 1.9
@export var night_color := Color(0.055, 0.06, 0.19, 0.76)
@export var night_comes := 1.2
@export var night_goes := 0.9
## The windows go out in patches so large.
@export var night_patch := 5.0
## The moon hangs so high over the place, the stars beside it (metres to the side and up from there).
@export var moon_at := 36.0
## Lower where its face would be cut off: its top stays so many pixels under the picture's edge, down to so many metres.
@export var moon_under := 64.0
@export var moon_least := 20.0
@export var moon_size := 1.25
@export var stars := PackedVector2Array([Vector2(-32.0, -3.0), Vector2(-18.0, 4.0), Vector2(18.0, 5.0), Vector2(31.0, -5.0)])
@export var star_size := 1.2
@export var hangs_from := 60.0
@export var comes_down := 0.9
@export var pulled_up := 0.8
@export var thread := Color(0.353, 0.322, 0.565, 0.9)

@export_group("It is catching")
## After so many seconds the first neighbour yawns, then the next so much later, from the middle outwards.
@export var first_yawn := 1.2
@export var next_yawn := Vector2(0.15, 0.4)
@export var voices := 8
@export var voices_at_once := 3
@export var voice_seconds := 1.5
## Whoever sleeps snores from so many seconds on, every so often; only the nearest are heard.
@export var snores_from := 1.5
@export var snores_every := Vector2(3.4, 4.2)
@export var snorers := 3

@export_group("Afterwards")
## City Hall's form lies there for so long.
@export var form_seconds := 3.0
@export var form_size := Vector2(340.0, 124.0)
@export var form_turned := -0.03
@export var form_head := "CITY HALL · FORM 88"
@export var form_title := "Unlicensed weather"
@export var form_fee := "FEE: 40 papers"
@export var form_by := "COLLECTED BY: nobody signed up"
## After the first one the slip asks for so long.
@export var asks_seconds := 9.0

@export_group("Pictures")
@export var yawn: Texture2D = preload("res://assets/ui/shrine/yawn.png")
@export var yawn_wide: Texture2D = preload("res://assets/ui/shrine/yawn_wide.png")
## Its middle on the picture of the room, as shares of that, and its width as a share of the room's.
@export var yawn_in_room := Vector3(0.5, 0.73, 0.075)

@export_group("The first look at it")
## Seconds from when the camera sets out: the windows light up floor by floor, the drawers slide open,
## and shut again, and the wind takes the letters.
@export var lights_at := 2.2
@export var light_each := 0.3
@export var opens_at := 3.6
@export var opens := 0.7
@export var closes_at := 8.0
@export var closes := 0.6
@export var gone_at := 10.5
## How far each drawer slides out, in metres.
@export var pulled := PackedFloat32Array([0.15, 1.7, 0.6, 2.2])
@export var letters := 46
## How many of them stay on the pavement for good, and where: x along the front, y before it.
@export var stay_at := PackedVector2Array([Vector2(-3.9, 6.2), Vector2(-0.4, 8.0), Vector2(4.6, 6.9)])
@export var bundle_at := Vector2(2.4, 6.6)
@export var bundle_turned := 14.0
## City Hall's note on it is so many times as large as the model's.
@export var note_scale := 1.5
@export var heap_at := Vector2(-1.6, 7.6)
## From how far it is seen, and from which sides of its front (degrees), the one liked best first.
@export var away := 42.0
@export var asides := PackedFloat32Array([24.0, -24.0, 0.0, 45.0, -45.0])
@export var pitches := PackedFloat32Array([26.0, 36.0, 48.0])

@export_group("Its paint")
@export var glass_dark := Color(0.151, 0.195, 0.31)
@export var glass_lit := Color(0.95, 0.62, 0.16)
@export var bulbs_dull := Color(0.429, 0.4, 0.343)
@export var bulbs_lit := Color(1.0, 0.95, 0.7)
@export var bulbs_glow := 1.3
@export var note_pink := Color("f3b6c0")
@export var ink := Color("2a2320")


## Which of its four looks the statue has with so many `candles`: a fist, and at the last the open hand.
func look(candles: float) -> int:
	var out := 0
	for from in looks_from:
		out += int(candles >= from)
	return out


## The picture of the statue with look `i`.
func desk_hand(i: int) -> Texture2D:
	return desk_hands[i]


## Where `count` yawns lie in the hand on the desk.
func desk_places(count: int) -> Array[Vector3]:
	return [desk_one, desk_two, desk_three][clampi(count, 1, 3) - 1]


## How far it is into its minute, 0 to 1, as one of the moon's five shapes.
func moon(share: float) -> int:
	return clampi(floori(share * 5.0), 0, 4)


## Where star `i` hangs.
func star(i: int) -> Vector2:
	return stars[i]


func star_count() -> int:
	return stars.size()


## A yawn's picture after so many seconds: it opens its mouth now and then.
func picture_at(seconds: float) -> Texture2D:
	return yawn_wide if fmod(seconds, yawns_every) > yawns_every - yawns_for else yawn
