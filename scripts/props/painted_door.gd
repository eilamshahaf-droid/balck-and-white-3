class_name PaintedDoor
extends Node3D
## A door somebody of a free block paints on the pavement (StreetLife). It leads nowhere.

const Sfx := preload("res://scripts/sfx.gd")
const LIFT := 0.13   # over the pavement and whatever is drawn on that
const STEP := 1.0    # metres between two places that are tried

@export var life: StreetLife

var _s: StreetLifeSettings


func _ready() -> void:
	_s = life.settings
	life.began.connect(func(block: int, thing: StreetLife.Thing, at_once: bool) -> void:
		if thing == StreetLife.Thing.DOOR:
			_paint(block, at_once))


func _paint(block: int, at_once: bool) -> void:
	var place := place_in(block)
	var door := StreetPieces.new(SharedMeshes.box(Vector3.ONE))
	door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # it is only paint
	add_child(door)
	door.global_transform = place
	var size := _s.painted_size
	var frame := _s.painted_frame
	# Its top is at -z, its hinges at -x. Each coat lies a little higher than the one before.
	_coat(door, Rect2(-size / 2.0 - Vector2.ONE * frame, size + Vector2(2.0, 1.0) * frame), 0, _s.painted_frame_color, 0.0)
	_coat(door, Rect2(-size / 2.0, size), 1, _s.painted_color, 0.5)
	var panel := Vector2(size.x * 0.62, size.y * 0.3)
	for k in 2:
		var at := Vector2(-panel.x / 2.0, -size.y * 0.4 + k * size.y * 0.42)
		_coat(door, Rect2(at, panel), 2, _s.painted_color.darkened(0.28), 1.0 + 0.3 * k)
		_coat(door, Rect2(at + Vector2.ONE * 0.09, panel - Vector2.ONE * 0.09), 3, _s.painted_color.lightened(0.12), 1.1 + 0.3 * k)
	_coat(door, Rect2(size.x * 0.36, size.y * 0.04, 0.16, 0.16), 4, _s.painted_knob, 1.8)
	door.come(at_once)
	if not at_once:
		for when: float in [0.0, 0.5, 1.8]:
			var tween := create_tween()
			tween.tween_interval(when)
			tween.tween_callback(Sfx.play.bind(get_tree(), place.origin, &"chalk"))
	var up := Vector3.UP * 0.2
	life.set_sight(block, Sight.new(place.origin, [place.origin + up, place * Vector3(0.0, 0.2, -size.y / 2.0),
			place * Vector3(0.0, 0.2, size.y / 2.0)], place.basis.z, _s.painted_from, _s.painted_pitches))


## The middle of it: on the pavement round the block, where neither a tree nor a real door is, the right way up for somebody who
## looks along the street from where the game began.
func place_in(block: int) -> Transform3D:
	var ground := BlockGround.new(life.districts, block, _s.painted_out)
	var home := life.districts.start_building().global_position
	var best := ground.place(ground.door + BuildingBox.size_of(ground.house).x / 2.0)
	var most := -INF
	for step in floori(ground.length / STEP):
		var there := ground.place(step * STEP)
		var is_free := true
		for along: float in [-1.0, 0.0, 1.0]:
			var at := there.origin + there.basis.x * along * _s.painted_size.y / 2.0
			is_free = is_free and there.basis.x.dot(ground.place(step * STEP + along * _s.painted_size.y / 2.0).basis.x) > 0.99 \
					and ground.has_room(Vector2(at.x, at.z), _s.painted_size.x / 2.0 + 0.2, _s.painted_size.x)
		if not is_free:
			continue
		# On the side towards home the houses don't hide it.
		var good := -there.basis.z.dot((home - there.origin).normalized()) * 2.0 - there.origin.distance_to(home) / 60.0
		if good > most:
			most = good
			best = there
	var foot := best.basis.x if best.basis.x.dot(home - best.origin) > 0.0 else -best.basis.x
	return Transform3D(Basis(Vector3.UP.cross(foot), Vector3.UP, foot), best.origin + Vector3.UP * LIFT)


func _coat(door: StreetPieces, r: Rect2, layer: int, color: Color, when: float) -> void:
	door.add(Transform3D(Basis.from_scale(Vector3(r.size.x, 0.02, r.size.y)),
			Vector3(r.get_center().x, layer * 0.02, r.get_center().y)), color, when)
