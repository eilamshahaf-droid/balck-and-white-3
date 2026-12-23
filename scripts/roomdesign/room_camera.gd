class_name RoomCamera
extends Camera3D
## Looks at a room so that it just fills its place on the screen, from any side: the
## distance comes from the room's corners as they are seen, so there is no empty margin
## to guess. Turning goes round the room; the zoom goes nearer or farther than that.

const FAR := 400.0

## What has to be in sight (the room's corners), and where on the screen.
var corners := PackedVector3Array()
var place := Rect2()
var screen := Vector2.ONE
var yaw := 0.0
var pitch := 0.0
## 1: the room fills its place. Less is nearer.
var zoom := 1.0
## The part of its place a room leaves free.
var spare := 0.02

var _turning: Tween


func _ready() -> void:
	far = FAR


func look() -> void:
	if corners.is_empty() or not place.has_area():
		return
	var up := tan(deg_to_rad(fov) / 2.0)
	var inner := place.grow_individual(-place.size.x * spare / 2.0, -place.size.y * spare / 2.0,
			-place.size.x * spare / 2.0, -place.size.y * spare / 2.0)
	# The slopes of the place's four edges, as the eye sees them.
	var low := Vector2(inner.position.x / screen.x * 2.0 - 1.0, 1.0 - inner.end.y / screen.y * 2.0)
	var high := Vector2(inner.end.x / screen.x * 2.0 - 1.0, 1.0 - inner.position.y / screen.y * 2.0)
	var slopes := Vector2(up * screen.x / screen.y, up)
	low *= slopes
	high *= slopes
	var turned := Basis.from_euler(Vector3(-pitch, yaw, 0.0))
	var back := turned.inverse()
	var most := Vector2(-INF, -INF)
	var least := Vector2(INF, INF)
	for corner in corners:
		var p := back * corner
		most = most.max(Vector2(p.x, p.y) + high * p.z)
		least = least.min(Vector2(p.x, p.y) + low * p.z)
	var needed := (most - least) / (high - low)
	var away := maxf(needed.x, needed.y) * zoom
	var aside := (most - high * away + least - low * away) / 2.0
	transform = Transform3D(turned, turned * Vector3(aside.x, aside.y, away))


## Tip to `to` in `seconds`; `on_way` is told at every step.
func tip(to: float, seconds: float, on_way: Callable) -> void:
	if _turning:
		_turning.kill()
	_turning = create_tween().set_trans(Tween.TRANS_SINE)
	_turning.tween_method(func(now: float) -> void:
		pitch = now
		on_way.call(), pitch, to, seconds)


## The hand turns the room now.
func turn_by(by: Vector2, lowest: float, highest: float) -> void:
	if _turning:
		_turning.kill()
	yaw -= by.x
	pitch = clampf(pitch + by.y, lowest, highest)
