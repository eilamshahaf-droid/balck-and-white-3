class_name PlotLawn
extends Node3D
## One special plot in the city (Plots): four parts of a lawn with a cream path round and between
## them, the post that says "Reserved" until its block is won, the pieces that stand on it, a
## piece or a whole kind that is only tried out, and the edge of the parts that are free. In its
## own frame the street is at -z; place 0 is at the back on the left, as seen from there.

const TRIED: Shader = preload("res://shaders/tried_piece.gdshader")

static var _solid: Material
static var _ghost: Material
static var _cream: StandardMaterial3D
static var _hot_paint: StandardMaterial3D

var k := -1
var plots: Plots
var s: PlotSettings

var _pieces: Array[MeshInstance3D] = []
var _edges: Array[MeshInstance3D] = []
var _hot := MeshInstance3D.new()
var _post := Node3D.new()
var _tried: PlotKind
var _tried_at := -1   # one place, or -1 for all of them


func _init(number: int, of: Plots) -> void:
	k = number
	plots = of
	s = of.settings


func _ready() -> void:
	_paint()
	var plot := plots.all[k]
	position = Vector3(plot.middle.x, 0.0, plot.middle.y)
	rotation.y = -plot.angle
	_lay(SharedMeshes.box(Vector3(plot.size.x, s.lift, plot.size.y)), s.grass)
	_lay(path_mesh(plot.size, s), s.path_color)
	_raise_post(plot.size)
	var part := part_size()
	for place in Plots.PLACES:
		var piece := MeshInstance3D.new()
		piece.position = part_middle(place)
		add_child(piece)
		_pieces.append(piece)
		var edge := MeshInstance3D.new()
		edge.mesh = _dashes(part - Vector2.ONE * s.edge_inset * 2.0)
		edge.material_override = _cream
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		edge.position = part_middle(place) + Vector3.UP * s.lift * 2.0
		add_child(edge)
		_edges.append(edge)
	_hot.mesh = SharedMeshes.box(Vector3(part.x, s.lift, part.y))
	_hot.material_override = _hot_paint
	_hot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hot.visible = false
	add_child(_hot)
	plots.changed.connect(func(n: int) -> void:
		if n == k:
			refresh())
	plots.built.connect(func(n: int, place: int) -> void:
		if n == k:
			_pop(place))
	refresh()


# --- Where things are ---

func part_size() -> Vector2:
	return (plots.all[k].size - Vector2.ONE * s.path_width * 3.0) / 2.0


## The middle of place `place`, in the frame of this lawn.
func part_middle(place: int) -> Vector3:
	return place_offset(place, (part_size() + Vector2.ONE * s.path_width) / 2.0)


## The same for parts whose middles are `off` from that of the lawn.
static func place_offset(place: int, off: Vector2) -> Vector3:
	return Vector3(off.x if place % 2 == 0 else -off.x, 0.0, off.y if place < 2 else -off.y)


## Is `at` (in the world) on this lawn.
func has_point(at: Vector3) -> bool:
	var p := to_local(at)
	var half := plots.all[k].size / 2.0
	return absf(p.x) <= half.x and absf(p.z) <= half.y


## The place `at` (in the world) lies on; on the path the one beside it.
func place_at(at: Vector3) -> int:
	var p := to_local(at)
	return (0 if p.x > 0.0 else 1) + (0 if p.z > 0.0 else 2)


## Its four corners in the world, or those of one `place`.
func corners(place := -1) -> Array[Vector3]:
	var half := (plots.all[k].size if place < 0 else part_size()) / 2.0
	var middle := Vector3.ZERO if place < 0 else part_middle(place)
	var out: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		out.append(to_global(middle + Vector3(corner.x * half.x, 0.0, corner.y * half.y)))
	return out


# --- What stands there ---

## Stand `kind` on it to look at: at `place` in one free part, or all of it. Null: nothing.
func try_on(kind: PlotKind, place := -1) -> void:
	if kind == _tried and place == _tried_at:
		return
	_tried = kind
	_tried_at = place
	refresh()


## Is a whole kind on it to look at.
func is_tried() -> bool:
	return _tried != null and _tried_at < 0


func refresh() -> void:
	var plot := plots.all[k]
	_post.visible = not plots.is_open(k) and plot.kind == null
	for place in Plots.PLACES:
		var stands := plot.pieces[place] != null
		var tried := not stands and _tried != null and _tried_at in [-1, place]
		_pieces[place].visible = stands or tried
		if stands or tried:
			_pieces[place].mesh = PlotModels.mesh((plot.kind if stands else _tried).id, place)
			_pieces[place].material_override = _solid if stands else _ghost
			_pieces[place].scale = Vector3.ONE
			_pieces[place].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if stands \
					else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if stands:
				ArtStyle.restyle(_pieces[place])
		_edges[place].visible = plot.kind != null and not stands and plots.is_open(k) and _tried_at != place
	_hot.visible = _tried != null and _tried_at >= 0
	if _hot.visible:
		_hot.position = part_middle(_tried_at) + Vector3.UP * s.lift


## A piece that has just been bought grows out of the lawn.
func _pop(place: int) -> void:
	_pieces[place].scale = Vector3(1.0, 0.05, 1.0)
	create_tween().tween_property(_pieces[place], ^"scale", Vector3.ONE, s.pop_seconds) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Building it ---

func _paint() -> void:
	if _solid:
		return
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	_solid = paint
	_ghost = ghost_paint(s.tried)
	_cream = StandardMaterial3D.new()
	_cream.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cream.albedo_color = s.edge_color
	_hot_paint = StandardMaterial3D.new()
	_hot_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hot_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hot_paint.albedo_color = s.hot_color


## What a piece is painted with that is only tried out: seen through, but not its own inside.
static func ghost_paint(solid: float) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = TRIED
	paint.set_shader_parameter(&"solid", solid)
	# After the art style's blur, which knows nothing of what is seen through and covers it.
	paint.render_priority = RenderingServer.MATERIAL_RENDER_PRIORITY_MAX
	return paint


## The path round a lawn of `all` metres and across it.
static func path_mesh(all: Vector2, look: PlotSettings) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := look.path_width
	for side: float in [-1.0, 0.0, 1.0]:
		st.append_from(SharedMeshes.box(Vector3(all.x, look.lift, wide)), 0,
				Transform3D(Basis(), Vector3(0.0, look.lift / 2.0, side * (all.y - wide) / 2.0)))
		st.append_from(SharedMeshes.box(Vector3(wide, look.lift, all.y)), 0,
				Transform3D(Basis(), Vector3(side * (all.x - wide) / 2.0, look.lift / 2.0 - 0.005, 0.0)))
	return st.commit()


func _lay(mesh: Mesh, color: Color) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	var flat := MeshInstance3D.new()
	flat.mesh = mesh
	flat.material_override = paint
	flat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flat)


## The board on two legs at the street that says whose it still is.
func _raise_post(all: Vector2) -> void:
	add_child(_post)
	_post.position = Vector3(0.0, 0.0, -all.y / 2.0 + s.path_width)
	for side: float in [-1.0, 1.0]:
		_stand(SharedMeshes.box(Vector3(0.16, s.post_high, 0.16)), s.wood,
				Vector3(side * s.post.x * 0.36, s.post_high / 2.0, 0.0))
	_stand(SharedMeshes.box(Vector3(s.post.x, s.post.y, 0.14)), s.post_paint,
			Vector3(0.0, s.post_high, 0.0))
	for side: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = s.reserved
		label.font = s.post_font
		label.font_size = 96
		label.outline_size = 0
		label.modulate = s.post_ink
		label.pixel_size = s.post.x * 0.82 / label.font.get_string_size(s.reserved, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 96).x
		label.position = Vector3(0.0, s.post_high, side * 0.09)
		label.rotation.y = 0.0 if side > 0.0 else PI
		_post.add_child(label)


func _stand(mesh: Mesh, color: Color, at: Vector3) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint
	part.position = at
	_post.add_child(part)


## A dashed line round a part of `size`.
func _dashes(size: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for along: int in 2:
		var long := size.x if along == 0 else size.y
		var count := roundi(long / (s.edge_dash.x + s.edge_dash.y))
		var step := long / count
		for side: float in [-0.5, 0.5]:
			for n in count + 1:
				# Whole corners: the first and the last dash begin and end there.
				var from := maxf(-long / 2.0, -long / 2.0 + step * n - s.edge_dash.x / 2.0)
				var to := minf(long / 2.0, -long / 2.0 + step * n + s.edge_dash.x / 2.0)
				var flat := Vector2((from + to) / 2.0, side * (size.y if along == 0 else size.x))
				var box := SharedMeshes.box(Vector3.ONE)
				var turn := Basis(Vector3.UP, 0.0 if along == 0 else PI / 2.0)
				var at := Vector3(flat.x, 0.0, flat.y) if along == 0 else Vector3(flat.y, 0.0, flat.x)
				st.append_from(box, 0, Transform3D(turn * Basis.from_scale(
						Vector3(to - from, s.lift, s.edge_width)), at))
	return st.commit()
