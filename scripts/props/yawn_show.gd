class_name YawnShow
extends Node3D
## What the god's yawn (Yawns) looks like in the city: where it would go, the ball of cotton wool that
## falls, opens as wide as a house and yawns, the ring that runs out, and then night over that one place, with a
## paper moon and four stars on threads. The moon is the clock: it gets thinner until it is pulled up.

const S: ShrineSettings = preload("res://data/shrine.tres")
const SHADER: Shader = preload("res://shaders/night.gdshader")
const YAWN := "res://assets/models/plots/yawn.glb"
const YAWN_WIDE := "res://assets/models/plots/yawn_wide.glb"
const NIGHT := "res://assets/models/plots/shrine_night.glb"
const MOON_WIDE := 6.5                               # metres from its middle to its edge, and a little more
const PRIORITY := Material.RENDER_PRIORITY_MAX - 1   # over the depth of field, under what hangs there

@export var yawns: Yawns
@export var camera: Camera3D

var _paper := MeshInstance3D.new()   # over the whole screen
var _mat := ShaderMaterial.new()
var _ball := Node3D.new()
var _shut: Node3D
var _wide: Node3D
var _sky := Node3D.new()             # turns to the camera
var _moons: Array[MeshInstance3D] = []
var _stars: Array[MeshInstance3D] = []
var _aim := 0.0
var _night := 0.0
var _hangs_at := 0.0                 # how high the moon hangs over this night
var _down := 0.0                     # how far moon and stars have come, 0 to 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"no_toon")
	var quad := QuadMesh.new()
	_mat.shader = SHADER
	_mat.render_priority = PRIORITY
	_mat.set_shader_parameter("compat", RenderingServer.get_rendering_device() == null)
	for pair: Array in [["reach", S.reach], ["outside", S.aim_dark], ["inside", S.aim_light], ["dot_wide", S.dot_wide],
			["dot_gap", S.dot_gap], ["ring_wide", S.ring_wide], ["dark", S.night_color], ["patch_size", S.night_patch]]:
		_mat.set_shader_parameter(pair[0], pair[1])
	quad.material = _mat
	_paper.mesh = quad
	_paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paper.extra_cull_margin = 16384.0
	for part: Node3D in [_paper, _ball, _sky]:
		part.visible = false
		add_child(part)
	set_process(false)
	yawns.changed.connect(_wake)


## The pieces are made when the first yawn is near, and stay.
func _wake() -> void:
	if yawns.state != Yawns.State.NONE or yawns.is_offered:
		_build()
		set_process(true)


## Once behind the loading card, so that nothing stops for it later (WarmUp).
func warm_up(where: Vector3) -> void:
	_build()
	global_position = where
	_ball.visible = true
	_sky.visible = true
	_paper.visible = true
	_down = 1.0
	_hang()
	await get_tree().create_timer(0.5).timeout
	_down = 0.0
	set_process(true)


func _build() -> void:
	if _shut:
		return
	_shut = _take(YAWN, BaseMaterial3D.SHADING_MODE_PER_PIXEL)
	_wide = _take(YAWN_WIDE, BaseMaterial3D.SHADING_MODE_PER_PIXEL)
	_ball.add_child(_shut)
	_ball.add_child(_wide)
	var pieces := _take(NIGHT, BaseMaterial3D.SHADING_MODE_UNSHADED)
	for k in 5:
		var moon := pieces.find_child("moon_%d" % k, true, false) as MeshInstance3D
		moon.scale = Vector3.ONE * S.moon_size
		moon.owner = null
		moon.reparent(_sky, false)
		_add_thread(moon, 5.7)
		_moons.append(moon)
	var star := pieces.find_child("star", true, false) as MeshInstance3D
	for k in S.star_count():
		var one: MeshInstance3D = star.duplicate()
		one.scale = Vector3.ONE * S.star_size
		_sky.add_child(one)
		_add_thread(one, 1.6)
		_stars.append(one)
	pieces.free()


## The models of `path`, drawn after the night so that it doesn't darken them.
func _take(path: String, shading: BaseMaterial3D.ShadingMode) -> Node3D:
	var root: Node3D = (load(path) as PackedScene).instantiate()
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var mat: StandardMaterial3D = mesh.mesh.surface_get_material(0).duplicate()
		mat.shading_mode = shading
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		mat.render_priority = Material.RENDER_PRIORITY_MAX
		mat.disable_fog = true
		mesh.material_override = mat
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.add_to_group(&"no_toon")
	return root


## From `top` over the middle of `piece` to somewhere over the city.
func _add_thread(piece: MeshInstance3D, top: float) -> void:
	var line := MeshInstance3D.new()
	line.mesh = SharedMeshes.box(Vector3.ONE)
	line.scale = Vector3(0.12, S.hangs_from, 0.12)
	line.position.y = top + S.hangs_from / 2.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = S.thread
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority = Material.RENDER_PRIORITY_MAX
	line.material_override = mat
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.add_to_group(&"no_toon")
	piece.add_child(line)


func _process(delta: float) -> void:
	var state := yawns.state
	if yawns.is_running():
		var aims := 1.0 if state == Yawns.State.HELD else S.offers if _is_offered() else 0.0
		_aim = move_toward(_aim, aims, delta / S.hushes)
		var is_night := state == Yawns.State.NIGHT
		if is_night and _down == 0.0:
			_hangs_at = _in_the_picture()
		_night = move_toward(_night, 1.0 if is_night else 0.0, delta / (S.night_comes if is_night else S.night_goes))
		_down = move_toward(_down, 1.0 if is_night else 0.0, delta / (S.comes_down if is_night else S.pulled_up))
	if state != Yawns.State.NONE or _is_offered():
		global_position = yawns.at
	_show_paper()
	_show_ball()
	_hang()
	if state == Yawns.State.NONE and not yawns.is_offered and _aim == 0.0 and _night == 0.0 and _down == 0.0:
		_paper.visible = false
		set_process(false)


## Would it reach anybody, with the hand on its tag.
func _is_offered() -> bool:
	return yawns.is_offered and yawns.state == Yawns.State.NONE and not yawns.reached().is_empty()


func _show_paper() -> void:
	_paper.visible = true
	_paper.global_transform = camera.global_transform.translated_local(Vector3(0.0, 0.0, -1.0))
	_mat.set_shader_parameter("at", Vector3(global_position.x, 0.0, global_position.z))
	_mat.set_shader_parameter("aim", _aim)
	_mat.set_shader_parameter("night", _night)
	var runs := (yawns.clock - S.opens_mouth) / (S.night_at - S.opens_mouth)
	var is_out := yawns.state != Yawns.State.NONE and yawns.state != Yawns.State.HELD and runs >= 0.0 and runs < 1.1
	_mat.set_shader_parameter("ring", S.reach * runs if is_out else -1.0)


## It falls, opens its mouth and is gone again.
func _show_ball() -> void:
	var clock := yawns.clock
	var gone := S.night_at + S.ball_goes
	_ball.visible = yawns.state in [Yawns.State.FALLING, Yawns.State.NIGHT] and clock < gone
	if not _ball.visible:
		return
	var opens := clock >= S.opens_mouth
	_shut.visible = not opens
	_wide.visible = opens
	var wide := S.ball_small
	if opens:
		var grown := clampf((clock - S.opens_mouth) / S.ball_grows, 0.0, 1.0)
		wide = Tween.interpolate_value(S.ball_small, S.ball_wide - S.ball_small, grown, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT)
		wide *= clampf((gone - clock) / S.ball_goes, 0.001, 1.0)
	_ball.position.y = S.falls_from * (1.0 - pow(minf(clock / S.opens_mouth, 1.0), 2.0))
	_ball.global_basis = _to_camera(0.6).scaled(Vector3.ONE * wide)


## Moon and stars on their threads, the moon as thin as the minute is old.
func _hang() -> void:
	_sky.visible = _down > 0.0
	if not _sky.visible:
		ArtStyle.keep_sharp(Vector2.ZERO, 0.0)
		return
	_sky.global_basis = _to_camera(0.0)
	var shape := S.moon((yawns.clock - S.night_at) / S.sleeps if yawns.state == Yawns.State.NIGHT else 1.0)
	for k in _moons.size():
		_moons[k].visible = k == shape
		_moons[k].position.y = _height(_hangs_at, 0.0)
	var middle := _moons[0].global_position
	if camera.is_position_behind(middle):
		ArtStyle.keep_sharp(Vector2.ZERO, 0.0)
	else:   # the blur of the model town lies over its face otherwise
		var at := camera.unproject_position(middle)
		ArtStyle.keep_sharp(at, at.distance_to(camera.unproject_position(middle + camera.global_basis.x * MOON_WIDE * S.moon_size)))
	for k in _stars.size():
		var place := S.star(k)
		_stars[k].position = Vector3(place.x, _height(_hangs_at + place.y, 0.12 * (k + 1)), 0.0)


## As high as it goes with its whole face in the picture, from where the camera stands as night falls.
func _in_the_picture() -> float:
	var high := S.moon_at
	while high > S.moon_least:
		var top := Vector3(global_position.x, high + MOON_WIDE * S.moon_size, global_position.z)
		if not camera.is_position_behind(top) and camera.unproject_position(top).y >= S.moon_under:
			break
		high -= 1.0
	return high


## Where something is that hangs at `high`: it comes a little `later`, and swings past its place once.
func _height(high: float, later: float) -> float:
	var come := clampf(_down * (1.0 + 0.5) - later, 0.0, 1.0)
	return high - global_position.y + S.hangs_from * (1.0 - Tween.interpolate_value(0.0, 1.0, come, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT) as float)


## Turned to the camera, and up to it by `share`.
func _to_camera(share: float) -> Basis:
	var back := camera.global_basis.z
	return Basis(Vector3.UP, atan2(back.x, back.z)) * Basis(Vector3.RIGHT, -asin(clampf(back.y, -1.0, 1.0)) * share)
