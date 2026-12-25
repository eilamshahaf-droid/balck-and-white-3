class_name PaintedDoor
extends Node3D
## A door somebody of a free block paints on the pavement (StreetLife). It leads nowhere.

const Sfx := preload("res://scripts/sfx.gd")
const PICTURE := preload("res://assets/textures/street/door.webp")
const SHADER := preload("res://shaders/chalk.gdshader")   # it paints from one side to the other, too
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
	var sheet := PlaneMesh.new()
	sheet.size = _s.painted_size
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter(&"sheet", PICTURE)
	paint.set_shader_parameter(&"cells", Vector2.ONE)
	paint.set_shader_parameter(&"rich", 1.0)
	paint.set_shader_parameter(&"strength", 1.0)
	var door := MultiMeshInstance3D.new()
	door.multimesh = MultiMesh.new()
	door.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	door.multimesh.use_custom_data = true
	door.multimesh.mesh = sheet
	door.multimesh.instance_count = 1
	door.material_override = paint
	door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.multimesh.set_instance_transform(0, Transform3D())
	add_child(door)
	door.global_transform = place
	var draw := func(share: float) -> void: door.multimesh.set_instance_custom_data(0, Color(0.0, share, 0.0))
	draw.call(1.0 if at_once else 0.0)
	if not at_once:
		create_tween().tween_method(draw, 0.0, 1.0, _s.painted_seconds)
		Sfx.play(get_tree(), place.origin, &"door_drawn")
		create_tween().tween_callback(Sfx.play.bind(get_tree(), place.origin, &"door_stuck")).set_delay(_s.painted_seconds + 0.2)
	var up := Vector3.UP * 0.2
	life.set_sight(block, Sight.new(place.origin, [place.origin + up, place * Vector3(0.0, 0.2, -sheet.size.y / 2.0),
			place * Vector3(0.0, 0.2, sheet.size.y / 2.0)], place.basis.z, _s.painted_from, _s.painted_pitches))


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
