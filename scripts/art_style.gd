extends Node
## The game's art style: a toy dollhouse town seen by a god.
## Runs as the autoload "ArtStyle". It gives every ordinary lit material in the
## world the soft cel shader (shaders/toon.gdshader), blurs the far background
## (shaders/depth_of_field.gdshader) and lays the tilt-shift and colour grade
## (shaders/screen_pass.gdshader) over the screen.
##
## Gameplay code keeps creating plain StandardMaterial3D and changing its colour;
## this node swaps in a matching toon material and keeps the colour in sync, so
## the look stays separate from the logic. Each mesh is styled once, when it
## enters the tree; code that later swaps a mesh's material_override calls
## restyle() so the new material is converted too. Unshaded, transparent, billboard and
## glowing materials (the hand's shadow and ring, fire, rain, phone screens) and
## the whole god's hand are left alone: they belong to the god layer.
## V toggles the style to compare with the plain look.

const S: ArtStyleSettings = preload("res://data/art_style.tres")
const TOON := preload("res://shaders/toon.gdshader")
const TOON_TINTED := preload("res://shaders/toon_tinted.gdshader")
const GHOST := preload("res://shaders/toon_ghost.gdshader")
const SCREEN := preload("res://shaders/screen_pass.gdshader")
const DOF := preload("res://shaders/depth_of_field.gdshader")
const DOF_PRIORITY := Material.RENDER_PRIORITY_MAX - 2
const SCREEN_LAYER := 1 << 19   # visual layer of what is drawn over the whole view; other cameras leave it out

var enabled := true
## Nothing behind is blurred while this is on: something near fills the screen.
var is_all_sharp := false

var _screen_mat := ShaderMaterial.new()
var _layer := CanvasLayer.new()
var _past := 0.0
var _dof := MeshInstance3D.new()   # screen-covering quad that blurs the far background
var _toon := {}       # StandardMaterial3D -> its toon ShaderMaterial
var _colors := {}     # StandardMaterial3D -> albedo last copied into the toon material
var _meshes := {}     # every MeshInstance3D and MultiMeshInstance3D we look after (used as a set)
var _pending: Array[GeometryInstance3D] = []   # meshes that entered the tree since the last frame
var _shot_path := ""
var _shot_frames := 120


func _ready() -> void:
	process_priority = 1000  # after gameplay scripts have made their meshes this frame
	# The opening pauses the tree at startup; the city behind it still needs its look.
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = S.enabled
	_screen_mat.shader = SCREEN
	_push_screen_params()
	_layer.layer = 0  # above the 3D world, below the HUD (layer 1)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = _screen_mat
	_layer.add_child(rect)
	add_child(_layer)
	_layer.visible = enabled
	_build_dof()

	get_tree().node_added.connect(_on_node_added)
	get_tree().node_removed.connect(_on_node_removed)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_path = arg.trim_prefix("--shot=")
		elif arg.begins_with("--shot-frames="):
			_shot_frames = int(arg.trim_prefix("--shot-frames="))
		elif arg == "--no-style":
			enabled = false
			_layer.visible = false
	_dof.visible = enabled and S.dof_blur > 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
		set_enabled(not enabled)


## Turn the style on or off (V, or the title screen's settings).
func set_enabled(on: bool) -> void:
	enabled = on
	_layer.visible = enabled
	_dof.visible = enabled and S.dof_blur > 0.0
	for m: GeometryInstance3D in _meshes:
		_apply(m)


## How much of the city's colour has run out, 0 to 1 (Pause).
func set_drain(share: float) -> void:
	_screen_mat.set_shader_parameter("drain", share)


func _process(_delta: float) -> void:
	# Styled a frame late, once the scripts that built them have set their materials.
	for m in _pending:
		if is_instance_valid(m) and m.is_inside_tree() and _belongs_to_world(m):
			_meshes[m] = true
			_apply(m)
	_pending.clear()

	# Gameplay changes colours on the plain material (belief tint, burnt
	# buildings); copy them over.
	for src in _toon:
		var c: Color = src.albedo_color
		if c != _colors[src]:
			_colors[src] = c
			_toon[src].set_shader_parameter("albedo", c)

	_update_tilt_shift()
	_follow_camera()

	if _shot_path != "":
		_shot_frames -= 1
		if _shot_frames <= 0:
			get_viewport().get_texture().get_image().save_png(_shot_path)
			get_tree().quit()


## Call after changing `mesh.material_override` at runtime (a burnt building,
## the belief debug tint), so the new plain material gets the style too.
func restyle(mesh: GeometryInstance3D) -> void:
	if _meshes.has(mesh):
		_apply(mesh)


## A see-through copy of a building's material, for the camera's fade.
func make_ghost(mat: Material) -> Material:
	if mat is ShaderMaterial and mat.has_meta("toon_source"):
		var g: ShaderMaterial = mat.duplicate()
		g.shader = GHOST
		return g
	var s: BaseMaterial3D = mat.duplicate()
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
	return s


func set_ghost_alpha(mat: Material, a: float) -> void:
	if mat is ShaderMaterial:
		mat.set_shader_parameter("alpha", a)
	elif mat is BaseMaterial3D:
		mat.albedo_color.a = a


func _on_node_added(node: Node) -> void:
	if node is MeshInstance3D or node is MultiMeshInstance3D:
		_pending.append(node as GeometryInstance3D)
	elif node is Label3D:
		# Text is transparent, so the depth of field would paint the blurred
		# background over it; drawn after it, a far sign stays readable.
		var label := node as Label3D
		label.render_priority = Material.RENDER_PRIORITY_MAX
		label.outline_render_priority = Material.RENDER_PRIORITY_MAX - 1
	elif node is DirectionalLight3D:
		_style_sun.call_deferred(node)


func _on_node_removed(node: Node) -> void:
	if node is GeometryInstance3D:
		_meshes.erase(node)
		if _meshes.is_empty():   # the scene is gone, and its materials with it
			_toon.clear()
			_colors.clear()


func _belongs_to_world(m: Node) -> bool:
	var n := m
	while n != null:
		if n.name == &"GodHand" or n.is_in_group(&"no_toon"):
			return false
		n = n.get_parent()
	return true


func _apply(m: GeometryInstance3D) -> void:
	var mat := m.material_override
	if enabled:
		if mat is StandardMaterial3D and _convertible(mat):
			m.material_override = _toon_for(mat)
	elif mat is ShaderMaterial and mat.has_meta("toon_source"):
		m.material_override = mat.get_meta("toon_source")


func _convertible(mat: StandardMaterial3D) -> bool:
	return mat.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED \
		and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
		and mat.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED \
		and not mat.emission_enabled


func _toon_for(src: StandardMaterial3D) -> ShaderMaterial:
	if _toon.has(src):
		return _toon[src]
	var t := ShaderMaterial.new()
	# a crowd's per-instance colours (vertex colour as albedo) multiply the toon albedo
	t.shader = TOON_TINTED if src.vertex_color_use_as_albedo else TOON
	t.set_meta("toon_source", src)
	_push_toon_params(t)
	t.set_shader_parameter("albedo", src.albedo_color)
	if src.albedo_texture:
		t.set_shader_parameter("albedo_tex", src.albedo_texture)
	_toon[src] = t
	_colors[src] = src.albedo_color
	return t


func _push_toon_params(t: ShaderMaterial) -> void:
	t.set_shader_parameter("band_low", S.band_low)
	t.set_shader_parameter("band_mid", S.band_mid)
	t.set_shader_parameter("band_high", S.band_high)
	t.set_shader_parameter("step1", S.step1)
	t.set_shader_parameter("step2", S.step2)
	t.set_shader_parameter("softness", S.softness)
	t.set_shader_parameter("shadow_tint", S.shadow_tint)
	t.set_shader_parameter("ambient_amount", S.ambient_amount)
	t.set_shader_parameter("shadow_level", S.shadow_level)
	t.set_shader_parameter("shadow_softness", S.shadow_softness)
	t.set_shader_parameter("key_tint", S.key_tint)
	t.set_shader_parameter("rim_strength", S.rim_strength)
	t.set_shader_parameter("saturation", S.saturation)


func _push_screen_params() -> void:
	_screen_mat.set_shader_parameter("tilt_center", S.tilt_center)
	_screen_mat.set_shader_parameter("tilt_width", S.tilt_width)
	_screen_mat.set_shader_parameter("vibrance", S.vibrance)
	_screen_mat.set_shader_parameter("contrast", S.contrast)
	_screen_mat.set_shader_parameter("wash_color", S.wash_color)
	_screen_mat.set_shader_parameter("wash", S.wash)
	_screen_mat.set_shader_parameter("drained_saturation", S.drained_saturation)
	_screen_mat.set_shader_parameter("drained_light", S.drained_light)


## Keep what is `wide` pixels round `at` on the screen sharp; 0 for nothing.
func keep_sharp(at: Vector2, wide: float) -> void:
	var share := at / get_viewport().get_visible_rect().size
	_screen_mat.set_shader_parameter("sharp_spot", Vector3(share.x, share.y, wide * get_viewport().get_screen_transform().get_scale().x))


## Something is glass before what the god looks at, `metres` away: nothing nearer is what the picture is about. 0: nothing is.
func look_past(metres: float) -> void:
	if metres != _past:
		_past = metres
		(_dof.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("least", metres)


## The higher the god looks from, the more the city looks like a miniature.
func _update_tilt_shift() -> void:
	var cam := get_viewport().get_camera_3d()
	var h := cam.global_position.y if cam else 0.0
	var k := smoothstep(S.tilt_height_min, S.tilt_height_max, h)
	_screen_mat.set_shader_parameter("tilt_blur", S.tilt_blur * k)


## Only the tone mapping: sky, ambient, fog and sun belong to the city's
## day/night cycle and are left to it.
func _build_dof() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var mat := ShaderMaterial.new()
	mat.shader = DOF
	mat.render_priority = DOF_PRIORITY  # after fire, rain and glows, before labels
	mat.set_shader_parameter("blur", S.dof_blur)
	mat.set_shader_parameter("start", S.dof_start)
	mat.set_shader_parameter("end", S.dof_end)
	mat.set_shader_parameter("focus_y", S.tilt_center)
	mat.set_shader_parameter("compat", RenderingServer.get_rendering_device() == null)
	quad.material = mat
	_dof.mesh = quad
	_dof.name = &"DepthOfField"
	_dof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dof.extra_cull_margin = 16384.0
	_dof.layers = SCREEN_LAYER
	_dof.add_to_group(&"no_toon")
	add_child(_dof)


## The depth-of-field quad rides in front of whichever camera is drawing. It stays our
## own child (not the camera's), so a scene change that frees the camera leaves it be.
func _follow_camera() -> void:
	var cam := get_viewport().get_camera_3d()
	_dof.visible = cam != null and enabled and S.dof_blur > 0.0 and not is_all_sharp
	if cam:
		_dof.global_transform = cam.global_transform.translated_local(Vector3(0.0, 0.0, -1.0))


## The god looks down on a sunny toy town: a fixed sun angle and crisp, long
## shadows. Energy and colour stay with the city's day/night cycle.
func _style_sun(sun: DirectionalLight3D) -> void:
	if not S.sun_override or not is_instance_valid(sun) or sun.is_in_group(&"no_toon"):
		return
	sun.rotation = Vector3(deg_to_rad(S.sun_pitch), deg_to_rad(S.sun_yaw), 0.0)
	sun.shadow_enabled = true
	sun.shadow_blur = S.shadow_blur
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = S.shadow_distance
