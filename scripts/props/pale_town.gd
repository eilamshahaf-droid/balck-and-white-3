class_name PaleTown
extends MeshInstance3D
## Makes the city pale but for the blocks the hand can choose from, with a yellow line round each
## (shaders/pale_town.gdshader). `show_only` draws the small map of those blocks it needs.

const S: FavourSettings = preload("res://data/favour.tres")
const U: UiSettings = preload("res://data/ui.tres")
const SHADER: Shader = preload("res://shaders/pale_town.gdshader")
const REACH := 8.0      # metres round a house the map knows about
const PRIORITY := Material.RENDER_PRIORITY_MAX - 1   # after the depth of field, before the lawns' glass piece

var _mat := ShaderMaterial.new()
var _share := 0.0
var _goal := 0.0


func _ready() -> void:
	var quad := QuadMesh.new()
	_mat.shader = SHADER
	_mat.render_priority = PRIORITY
	_mat.set_shader_parameter("compat", RenderingServer.get_rendering_device() == null)
	_mat.set_shader_parameter("pale", S.pale)
	_mat.set_shader_parameter("line", U.yellow)
	_mat.set_shader_parameter("edge_far", S.edge_far)
	_mat.set_shader_parameter("edge_wide", S.edge_wide)
	_mat.set_shader_parameter("edge_least", S.edge_least)
	_mat.set_shader_parameter("reach", REACH)
	quad.material = _mat
	mesh = quad
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0
	add_to_group(&"no_toon")
	visible = false
	set_process(false)


## Everything goes pale but these `houses`.
func show_only(houses: Array[Node3D]) -> void:
	_draw_map(houses)
	_goal = 1.0
	visible = true
	set_process(true)


func fade_out() -> void:
	_goal = 0.0


func _process(delta: float) -> void:
	_share = move_toward(_share, _goal, delta / S.pales)
	_mat.set_shader_parameter("share", _share)
	var camera := get_viewport().get_camera_3d()
	if camera:
		global_transform = camera.global_transform.translated_local(Vector3(0.0, 0.0, -1.0))
	if _share == 0.0 and _goal == 0.0:
		visible = false
		set_process(false)


## How far every dot of the land is from the nearest of `houses`.
func _draw_map(houses: Array[Node3D]) -> void:
	var land := Rect2()
	for house in houses:
		var round_it := _around(house)
		land = land.merge(round_it) if land.has_area() else round_it
	var dots := Vector2i((land.size / S.map_dot).ceil()) + Vector2i.ONE
	var far := PackedByteArray()
	far.resize(dots.x * dots.y)
	far.fill(255)
	for house in houses:
		var into := house.global_transform.affine_inverse()
		var half := BuildingBox.size_of(house) / 2.0
		var part := _around(house)
		var from := Vector2i(((part.position - land.position) / S.map_dot).floor())
		var to := Vector2i(((part.end - land.position) / S.map_dot).ceil()).min(dots)
		for y in range(from.y, to.y):
			for x in range(from.x, to.x):
				var spot := land.position + Vector2(x + 0.5, y + 0.5) * S.map_dot
				var there := into * Vector3(spot.x, house.global_position.y, spot.y)
				var off := Vector2(maxf(absf(there.x) - half.x, 0.0), maxf(absf(there.z) - half.z, 0.0)).length()
				var k := y * dots.x + x
				far[k] = mini(far[k], roundi(off / REACH * 255.0))
	var picture := Image.create_from_data(dots.x, dots.y, false, Image.FORMAT_R8, far)
	_mat.set_shader_parameter("lit", ImageTexture.create_from_image(picture))
	var size := Vector2(dots) * S.map_dot
	_mat.set_shader_parameter("land", Vector4(land.position.x, land.position.y, size.x, size.y))


## `house` from above, with the land the map says something about.
func _around(house: Node3D) -> Rect2:
	var size := BuildingBox.size_of(house)
	var half := Vector2(size.x, size.z).length() / 2.0 + REACH
	return Rect2(Vector2(house.global_position.x, house.global_position.z) - Vector2.ONE * half, Vector2.ONE * half * 2.0)
