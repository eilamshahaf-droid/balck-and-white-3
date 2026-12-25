class_name StreetChalk
extends MultiMeshInstance3D
## The chalk drawings all over the street of a free block (StreetLife), one of them the god's glove (`StageProfile.chalk_glove`), which is the
## largest: they are drawn one after another, the glove last. All in one MultiMesh.

const Sfx := preload("res://scripts/sfx.gd")
const SHEET := preload("res://assets/textures/street/chalk.webp")
const SHADER := preload("res://shaders/chalk.gdshader")
const CELLS := 15   # the first is the glove; behind them is the one that waves
const MIXES := 5   # so far apart on the sheet are two that lie beside each other
const LOOKS_EVERY := 1.0   # metres of road between two places that are tried

@export var life: StreetLife

var _s: StreetLifeSettings


func _ready() -> void:
	_s = life.settings
	life.began.connect(func(block: int, thing: StreetLife.Thing, at_once: bool) -> void:
		if thing == StreetLife.Thing.CHALK:
			_draw_on(block, at_once))


## One drawing at `at`, for the shader to be made before it is needed (WarmUp).
func warm_up(at: Vector3) -> Node3D:
	var one := MultiMeshInstance3D.new()
	_prepare(one, 1)
	_lay(one.multimesh, 0, Transform3D(Basis(), at), StageProfile.now().chalk_glove, 1.0)
	return one


func _prepare(on: MultiMeshInstance3D, count: int) -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	var chalk := ShaderMaterial.new()
	chalk.shader = SHADER
	chalk.set_shader_parameter(&"sheet", SHEET)
	on.multimesh = MultiMesh.new()
	on.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	on.multimesh.use_custom_data = true
	on.multimesh.mesh = sheet
	on.multimesh.instance_count = count
	on.material_override = chalk
	on.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _lay(many: MultiMesh, n: int, at: Transform3D, cell: int, drawn: float) -> void:
	many.set_instance_transform(n, at)
	many.set_instance_custom_data(n, Color(cell, drawn, 0.0))


func _draw_on(block: int, at_once: bool) -> void:
	var places := _places(block)
	_prepare(self, places.size())
	var spots: Array[Vector3] = []
	var middle := Vector3.ZERO
	var glove := floori(places.size() / 2.0)
	for n in places.size():
		var road := places[n].basis.get_scale().x
		var cell := StageProfile.now().chalk_glove if n == glove else 1 + (n if n < glove else n - 1) * MIXES % (CELLS - 1)
		var size := road * (_s.glove_size if n == glove else _s.chalk_size)
		_lay(multimesh, n, Transform3D(places[n].basis.orthonormalized().scaled(Vector3.ONE * size), places[n].origin),
				cell, 1.0 if at_once else 0.0)
		spots.append(places[n].origin + Vector3.UP * 0.2)
		middle += places[n].origin / places.size()
		if at_once:
			continue
		var tween := create_tween()
		var turn := places.size() - 1 if n == glove else n - int(n > glove)   # the glove comes last
		tween.tween_interval(_s.chalk_gap * turn)
		tween.tween_callback(Sfx.play.bind(get_tree(), places[n].origin, &"chalk_glove" if n == glove else &"chalk"))
		tween.tween_method(func(share: float) -> void: multimesh.set_instance_custom_data(n, Color(cell, share, 0.0)),
				0.0, 1.0, _s.chalk_seconds)
	life.set_sight(block, Sight.new(middle, spots, places[0].basis.z, _s.chalk_from, _s.chalk_pitches))


## Where the drawings of `block` lie: along the longest and widest stretch of road before its houses, by turns a little to
## one side and the other, as large as the road is wide. They are the right way up for somebody who looks from where the game began.
func _places(block: int) -> Array[Transform3D]:
	var plan := life.districts.city.plan
	var best := Vector2.ZERO   # from and to where
	var on := 0
	var most := 0.0
	for road in plan.roads.size():
		var from := -1.0
		var last := plan.length_of(road)
		for step in floori(last / LOOKS_EVERY) + 1:
			var along := step * LOOKS_EVERY
			var is_ours := _fronts(block, plan.on_way(road, along).origin, plan.roads[road].width / 2.0)
			if is_ours and from < 0.0:
				from = along
			if from >= 0.0 and (not is_ours or along + LOOKS_EVERY > last):
				if (along - from) * plan.roads[road].road > most:
					most = (along - from) * plan.roads[road].road
					best = Vector2(from, along)
					on = road
				from = -1.0
	var wide := minf(plan.roads[on].road, _s.chalk_widest)
	var step_on := wide * _s.chalk_size * _s.chalk_step
	var count := clampi(floori((best.y - best.x) / step_on), 1, _s.chalk_most)
	# Which way is down on all of them: the one of the four of the street that points home.
	var middle := plan.on_way(on, (best.x + best.y) / 2.0)
	var home := life.districts.start_building().global_position
	var to_home := (Vector2(home.x, home.z) - middle.origin).normalized()
	var down := middle.y
	for turned: Vector2 in [middle.x, -middle.x, -middle.y]:
		if turned.dot(to_home) > down.dot(to_home):
			down = turned
	var out: Array[Transform3D] = []
	for n in count:
		var way := plan.on_way(on, (best.x + best.y) / 2.0 + (n - (count - 1) / 2.0) * step_on)
		var side := (1.0 if n % 2 else -1.0) * _s.chalk_aside * plan.roads[on].road
		var at := way.origin + way.x * side
		var turn := way.y.angle() - middle.y.angle()   # the road bends
		var foot := down.rotated(turn)
		var tilt := deg_to_rad(_s.chalk_tilt) * sin(n * 2.4)
		out.append(Transform3D(Basis(Vector3.UP, atan2(foot.x, foot.y) + tilt).scaled(Vector3.ONE * wide), Vector3(at.x, _s.chalk_lift, at.y)))
	return out


## Does a house of `block` stand nearest to the road at `at`, which is `half` as wide.
func _fronts(block: int, at: Vector2, half: float) -> bool:
	var nearest := -1
	var least := INF
	var plan := life.districts.city.plan
	for index in plan.buildings.size():
		var b := plan.buildings[index]
		if b.unit < 0:
			continue
		var there := (at - b.centre).rotated(-b.angle).abs() - b.size / 2.0
		var gap := Vector2(maxf(there.x, 0.0), maxf(there.y, 0.0)).length()
		if gap < least:
			least = gap
			nearest = b.unit
	return nearest == block and least < half + 8.0
