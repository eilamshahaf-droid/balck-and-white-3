class_name EdictPictures
extends StudioPictures
## Photographs of the decrees for their cards (EdictCards): a bit of street before a house with the thing in it, once for
## every size it comes in.

const GIANT := 0.36
const WALL := Vector3(26.0, 18.0, 1.0)
const WALK := Vector3(26.0, 0.1, 5.0)
const WINDOW := Vector3(1.5, 2.2, 0.1)

var settings: EdictSettings


func _init(s: EdictSettings) -> void:
	super(s.picture, s.picture_road, s.picture_ambient, s.picture_sun)
	settings = s


func _ready() -> void:
	super()
	_light.add_to_group(&"no_toon")   # over the shoulder of whoever looks: the city's would come from behind the house
	_light.rotation_degrees = Vector3(settings.picture_sun_from.x, settings.picture_sun_from.y, 0.0)
	_light.shadow_enabled = true
	_light.directional_shadow_max_distance = 60.0


## `edict` as it is the `level`th time. Null while it is being taken.
func picture(edict: Edicts.Edict, level: int) -> Texture2D:
	return _ask([edict, level])


func _build(what: Variant, stage: Node3D) -> void:
	_put(stage, SharedMeshes.box(WALL), _flat(settings.picture_wall), Vector3(0.0, WALL.y / 2.0, WALL.z / 2.0))
	_put(stage, SharedMeshes.box(WALK), _flat(settings.picture_walk), Vector3(0.0, -WALK.y / 2.0, -WALK.z / 2.0))
	var level: int = what[1]
	var is_giant: bool = what[0] == Edicts.Edict.STATUE and level == Edicts.LEVELS
	var far := GIANT if is_giant else 1.0   # the house is small beside it
	for x in range(-roundi(3.0 / far), roundi(3.0 / far) + 1):
		for y in roundi(4.0 / far):
			_put(stage, SharedMeshes.box(WINDOW * far), _flat(settings.picture_window), Vector3(x * 3.2, 5.6 + y * 3.6, 0.0) * far)
	_put(stage, SharedMeshes.box(Door.SIZE * far), _flat(Color(0.3, 0.2, 0.14)), Vector3(0.0, Door.SIZE.y / 2.0, 0.0) * far)
	var at := Vector3(0.0, 2.6, -1.0)
	var from := Vector3(-0.5, 0.35, -1.0).normalized() * 17.0
	match what[0]:
		Edicts.Edict.STATUE:
			var places: Array[Vector3] = [Vector3(0.6, 0.0, -2.6)]
			if level == 2:
				places.assign([Vector3(3.6, 0.0, -2.0), Vector3(0.4, 0.0, -2.0), Vector3(-2.8, 0.0, -2.0)])
			for place in places:
				var statue := EdictThing.statue(settings, level - 1, EdictThing.How.ALONE, level == 2 and place == places[1])
				_show(stage, statue, place)
				statue.scale = Vector3.ONE * settings.statue_high[0] / settings.statue_high[level - 1]
		Edicts.Edict.STAMP:
			_show(stage, EdictThing.stamp(settings, settings.stamp_office, EdictThing.How.ALONE, true), Vector3(0.0, 5.6, -0.3))
			at.y = 4.0 if level == 1 else 3.6
			if level > 1:
				_show(stage, EdictThing.stamp(settings, settings.stamp_door, EdictThing.How.ALONE), Vector3(0.0, 1.5, -0.15))
			if level > 2:
				for x: float in [-3.4, 0.0, 3.4]:
					_show(stage, EdictThing.stamp(settings, settings.stamp_ground, EdictThing.How.ALONE), Vector3(x, 0.12, -2.4), Vector3(PI / 2.0, 0.0, 0.0))
		Edicts.Edict.QUEUE:
			var long := 7.0 + level * 4.0
			for k in floori(long / settings.queue_step):
				_show(stage, EdictThing.queue_piece(settings, settings.queue_step, level > 1, level > 1, EdictThing.How.ALONE),
						Vector3(4.0 - k * settings.queue_step, 0.0, -2.4))
				for n in 2 if level > 1 else 1:
					_put(stage, SharedMeshes.capsule(0.35, 1.8), _flat(settings.queue_color(k * 2 + n)), Vector3(4.2 - (k + n * 0.5) * settings.queue_step, 0.9, -2.4))
			_show(stage, EdictThing.queue_sign(settings, EdictThing.How.ALONE), Vector3(1.4, 0.0, -3.0))
			if level == 3:
				from *= 1.35
	_camera.look_at_from_position(at + from, at)


func _show(stage: Node3D, thing: EdictThing, at: Vector3, turned := Vector3.ZERO) -> void:
	stage.add_child(thing)
	thing.position = at
	thing.rotation = turned
